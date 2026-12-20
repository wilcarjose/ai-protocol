#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# session-tokens.sh — los tokens que gastó la sesión actual, y qué los gastó.
#
# ◆ QUÉ HACE
#   Lee el transcript de la sesión (~/.claude/projects/<proyecto>/<session-id>.jsonl)
#   y los de sus subagentes (<session-id>/subagents/agent-*.jsonl), suma
#   message.usage por mensaje único (el transcript repite cada mensaje del
#   asistente: se deduplica por message.id) e imprime: el total con su desglose
#   (input, output, cache_creation, cache_read), la lectura de caché
#   (cache_read / (input + cache_creation + cache_read)), el contexto máximo de
#   un turno, los turnos, el desglose por modelo y por origen (sesión principal
#   y cada subagente), las llamadas por herramienta y los 5 turnos más caros con
#   la herramienta que los provocó. Es la pista de dónde optimizar.
#   Sólo cuenta la sesión actual (docs/plan-1g.md): una fase, que se planifica y
#   se ejecuta en sesiones distintas, no se suma.
#
# ◆ USO
#   sh bin/session-tokens.sh [--summary] [--out <ruta>] [transcript.jsonl]
#   sh bin/session-tokens.sh --epic <NN-slug> [--summary] [--out <ruta>]
#     --summary     sólo el resumen de dos líneas (el del chat y el del PR)
#     --out <ruta>  escribe el informe en .ai/epics/<NN-slug>/evidence/<archivo>.txt
#                   (otra ruta sale 2 sin escribir) e imprime el resumen: no hay
#                   que releer el archivo. El informe va en un bloque «=== sesión
#                   <id> · <fecha> ===»: repetirlo en la misma sesión lo
#                   sustituye y otra sesión (una fase reanudada) añade el suyo.
#     --epic <slug> todas las sesiones de la épica: las del log de desempeño
#                   (.git/phase-runtime/perf-epic_<slug>.tsv, columna «sesión»), cada una con sus subagentes. Primero un
#                   bloque «=== épica <slug> · N sesiones ===» con el total sumado, por modelo, por tipo de origen (sesión,
#                   phase-runner, reviewer, otros) y las horas de cada sesión; después el bloque de cada una. Con --out
#                   escribe todo el informe (lo sustituye). Sin log (o vacío) usa la sesión actual y lo avisa.
#   Sin transcript, el de la sesión de CLAUDE_CODE_SESSION_ID (así no se
#   confunde con otra sesión abierta en otro worktree): en el directorio del
#   proyecto, que se puede fijar con CLAUDE_PROJECT_DIR_TRANSCRIPTS, o si no en
#   cualquier <CLAUDE_CONFIG_DIR o ~/.claude>/projects/*/. Sin esa variable, el
#   .jsonl más reciente del directorio del proyecto. Sin ninguno, dice dónde
#   buscó.
#   Lo usan el cierre de una fase (<FF>-tokens.txt), /plan-epic
#   (plan-epic-tokens.txt), /plan-phase (<FF>-plan-tokens.txt) y /review-epic
#   (review-epic-tokens.txt).
#
# ◆ CONTRATO
#   Sale 0 siempre que no sea un error de uso (2): sin transcript imprime «sin
#   transcript» (y lo escribe en --out) y no rompe el cierre. Sólo escribe el
#   archivo de --out. Sin dependencias (sh + python3).
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

usage() { echo 'uso: sh bin/session-tokens.sh [--summary] [--epic <NN-slug>] [--out .ai/epics/<NN-slug>/evidence/<archivo>.txt] [transcript.jsonl]' >&2; exit 2; }
ROOT=$(cd "$(dirname "$0")/.." && pwd)
MODE=full; OUT=''; t=''; EPIC=''
while [ $# -gt 0 ]; do
    case $1 in
        --summary) MODE=summary ;;
        --out) [ $# -ge 2 ] || usage; OUT=$2; shift ;;
        --epic) [ $# -ge 2 ] || usage; EPIC=$2; shift ;;
        -*) usage ;;
        *) [ -z "$t" ] || usage; t=$1 ;;
    esac
    shift
done
case $EPIC in
    '') ;;
    [0-9][0-9]-*) case $EPIC in *[!A-Za-z0-9._-]*) usage ;; esac; [ -z "$t" ] || usage ;;
    *) usage ;;
esac
# --out sólo escribe en el evidence/ de una épica que existe: el «allow» de esta orden no da permiso para más.
if [ -n "$OUT" ]; then
    case $OUT in
        *..*|.ai/epics/*/evidence/*/*) usage ;;
        .ai/epics/*/evidence/*.txt) ;;
        *) usage ;;
    esac
    e=${OUT#.ai/epics/}; e=${e%%/*}
    case $e in [0-9][0-9]-*) ;; *) usage ;; esac
    [ -d "$ROOT/.ai/epics/$e" ] || { printf '✗ session-tokens: no existe .ai/epics/%s\n' "$e" >&2; exit 2; }
    mkdir -p "$ROOT/.ai/epics/$e/evidence" || exit 2
fi

why='no se encontró el de la sesión'
base=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
d=${CLAUDE_PROJECT_DIR_TRANSCRIPTS:-$base/projects/$(printf '%s' "$ROOT" | sed 's|[/.]|-|g')}
if [ -z "$t" ]; then
    # Claude Code guarda los transcripts en <CLAUDE_CONFIG_DIR o ~/.claude>/projects/<proyecto>/, con la ruta del
    # proyecto como nombre, cada «/» y «.» como «-».
    sid=${CLAUDE_CODE_SESSION_ID:-}
    if [ -n "$sid" ] && [ -f "$d/$sid.jsonl" ]; then
        t=$d/$sid.jsonl
    elif [ -n "$sid" ]; then
        # El id de la sesión es único: si la carpeta del proyecto no lo tiene (otra ruta, un worktree, otro nombre de
        # carpeta), se busca en todas.
        # shellcheck disable=SC2012  # el primero; los nombres son UUID
        t=$(ls "$base"/projects/*/"$sid".jsonl 2>/dev/null | head -n 1)
    else
        # Sin CLAUDE_CODE_SESSION_ID: comparar el último transcript de Claude Code con agy-last-transcript por fecha.
        # shellcheck disable=SC2012  # el más reciente; los nombres son UUID
        ct=$(ls -t "$d"/*.jsonl 2>/dev/null | head -n 1)
        at=''
        gd=$(git -C "$ROOT" rev-parse --git-path phase-runtime 2> /dev/null || true)
        case $gd in ''|/*) ;; *) gd=$ROOT/$gd ;; esac
        if [ -n "$gd" ] && [ -f "$gd/agy-last-transcript" ]; then
            read -r at < "$gd/agy-last-transcript" 2> /dev/null || at=''
            [ -n "$at" ] && [ -f "$at" ] || at=''
        fi
        if [ -n "$ct" ] && [ -n "$at" ]; then
            # shellcheck disable=SC2012  # comparación portable de mtime sin depender de test -nt
            if [ "$(ls -dt "$at" "$ct" 2>/dev/null | head -n 1)" = "$at" ]; then t=$at; else t=$ct; fi
        else
            t=${at:-$ct}
        fi
    fi
    if [ -z "$sid" ]; then why="$why (sin CLAUDE_CODE_SESSION_ID ni transcript de Antigravity en .git/phase-runtime; ni un .jsonl en $d)"
    else why="$why (ni $d ni $base/projects/*/ tienen $sid.jsonl)"; fi
fi
# none <motivo>: sin total, lo dice (y lo deja en --out, una vez) y sale 0.
none() {
    m="sin transcript: $1; no hay total de tokens."
    echo "$m"
    [ -z "$OUT" ] || grep -qxF "$m" "$ROOT/$OUT" 2> /dev/null || printf '%s\n' "$m" >> "$ROOT/$OUT"
    exit 0
}
if ! command -v python3 > /dev/null 2>&1; then
    { [ -n "$EPIC" ] || { [ -n "$t" ] && [ -f "$t" ]; }; } || none "$why"
    none 'falta python3'
fi
# --epic: las sesiones salen del log; sin log, la actual (si tampoco hay transcript, lo dice el script de Python).
[ -n "$EPIC" ] || { [ -n "$t" ] && [ -f "$t" ] || none "$why"; }

exec python3 -I - "$t" "$MODE" "${OUT:+$ROOT/$OUT}" "$EPIC" "$ROOT" "$base" "$d" <<'PY'
import datetime, glob, json, os, re, subprocess, sys

main, mode, out, epic, root, cfgbase, projdir = sys.argv[1:8]
KEYS = ('input_tokens', 'output_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens')
NAMES = ('input', 'output', 'cache_creation', 'cache_read')
TYPES = ('sesión', 'phase-runner', 'reviewer', 'otros')
AGY_TRANSCRIPTS = ('transcript.jsonl', 'transcript_full.jsonl')


def vec(u):
    return [int(u.get(k) or 0) for k in KEYS]


def add(acc, v):
    for i, x in enumerate(v):
        acc[i] += x


def num(n):
    return format(n, ',')


def fmt(v):
    return '%s  (%s)' % (num(sum(v)), ', '.join('%s %s' % (n, num(x)) for n, x in zip(NAMES, v)))


def agent_kind(path):
    """Tipo de origen de un subagente: su .meta.json, o la primera línea de su transcript; si no, «otros»."""
    t = ''
    try:
        with open(path[:-6] + '.meta.json', encoding='utf-8') as fh:
            m = json.load(fh)
        t = m.get('agentType') or m.get('agent_type') or ''
    except (OSError, ValueError, AttributeError):
        pass
    if not t:
        try:
            with open(path, encoding='utf-8', errors='replace') as fh:
                m = json.loads(fh.readline())
            t = m.get('agentType') or m.get('agent_type') or ''
        except (OSError, ValueError, AttributeError):
            pass
    t = str(t).split(':')[-1].split('/')[-1]
    return t if t in TYPES else 'otros'


def agy_brain_root(path):
    """Para .../<cid>/.system_generated/logs/transcript[_full].jsonl devuelve la carpeta brain/ padre, o ''."""
    norm = os.path.normpath(path)
    parts = norm.split(os.sep)
    if len(parts) >= 4 and parts[-1] in AGY_TRANSCRIPTS and parts[-2] == 'logs' and parts[-3] == '.system_generated':
        return os.sep.join(parts[:-4]) or os.sep
    return ''


def agy_subagents(main):
    """Descubre subagentes de Antigravity (invoke_subagent) referenciados en transcript.jsonl."""
    broot = agy_brain_root(main)
    if not broot:
        return []
    main_cid = sid_of(main)
    found = []
    seen = {main_cid}
    pending_types = []
    try:
        fh = open(main, encoding='utf-8', errors='replace')
    except OSError:
        return []
    with fh:
        for line in fh:
            try:
                j = json.loads(line)
            except ValueError:
                continue
            if not isinstance(j, dict):
                continue
            if j.get('type') == 'PLANNER_RESPONSE':
                for tc in j.get('tool_calls') or []:
                    if isinstance(tc, dict) and tc.get('name') == 'invoke_subagent':
                        args = tc.get('args') or {}
                        tn = str(args.get('TypeName') or args.get('type_name') or '').strip('"').split(':')[-1].split('/')[-1]
                        pending_types.append(tn)
            elif j.get('type') == 'GENERIC':
                if not pending_types:
                    continue
                content = j.get('content')
                text = content if isinstance(content, str) else json.dumps(content or '')
                # Ignorar lecturas de archivos o salidas de consola que sólo mencionen UUIDs de otras sesiones
                # (p. ej. al leer evidence/epic-tokens.txt o grep sobre logs).
                if 'Created the following subagent:' in text:
                    m = re.search(r'"conversationId"\s*:\s*"([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})"', text)
                    cands = [m.group(1)] if m else []
                elif re.search(r'(?m)^conversationId:\s*[0-9a-f-]{36}\s*$', text):
                    cands = re.findall(r'(?m)^conversationId:\s*([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\s*$', text)
                elif 'Showing lines ' in text or 'Partial read' in text or 'Command exited' in text:
                    continue
                elif 'conversationId' in text:
                    cands = re.findall(r'"conversationId"\s*:\s*"([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})"', text)
                else:
                    continue
                for cid in cands:
                    if cid in seen:
                        continue
                    tp = os.path.join(broot, cid, '.system_generated', 'logs', 'transcript.jsonl')
                    if not os.path.isfile(tp):
                        tp = os.path.join(broot, cid, '.system_generated', 'logs', 'transcript_full.jsonl')
                    if os.path.isfile(tp):
                        seen.add(cid)
                        tn = pending_types.pop(0) if pending_types else ''
                        kind = tn if tn in TYPES else 'otros'
                        found.append(('agent-' + cid[:8], tp, kind))
    return found


def build(main):
    """Analiza una sesión (Claude Code o Antigravity): su transcript y los de sus subagentes."""
    base = main[:-6] if main.endswith('.jsonl') else main
    if agy_brain_root(main):
        files = [('sesión', main, 'sesión')] + agy_subagents(main)
    else:
        files = [('sesión', main, 'sesión')] + [
            (os.path.basename(p)[:-6], p, agent_kind(p)) for p in sorted(glob.glob(os.path.join(base, 'subagents', 'agent-*.jsonl')))
        ]
    kind = {o: k for o, _, k in files}
    msgs = {}    # id -> (origen, modelo, usage, herramientas)
    calls = {}   # cada tool_use una vez (por su id, o por su mensaje y su contenido) -> herramienta
    stamps = []
    for origin, path, _ in files:
        try:
            fh = open(path, encoding='utf-8', errors='replace')
        except OSError:
            continue
        with fh:
            for idx, line in enumerate(fh):
                try:
                    j = json.loads(line)
                except ValueError:
                    continue
                if not isinstance(j, dict):
                    continue
                if origin == 'sesión':
                    ts = j.get('timestamp') or j.get('created_at')
                    if isinstance(ts, str):
                        stamps.append(ts)
                # Formato Antigravity (PLANNER_RESPONSE)
                if j.get('type') == 'PLANNER_RESPONSE' and ('input_tokens' in j or 'output_tokens' in j):
                    u = {
                        'input_tokens': int(j.get('input_tokens') or 0),
                        'output_tokens': int(j.get('output_tokens') or 0),
                        'cache_creation_input_tokens': 0,
                        'cache_read_input_tokens': int(j.get('cache_read_tokens') or 0),
                    }
                    tcs = [c for c in j.get('tool_calls') or [] if isinstance(c, dict)]
                    tools = []
                    for ti, c in enumerate(tcs):
                        tname = c.get('name') or '?'
                        tools.append(tname)
                        calls[('agy', origin, j.get('step_index', idx), ti)] = tname
                    # step_index puede repetirse en Antigravity (p. ej. tras reintentos o pausas): incluir
                    # created_at y los tokens para no perder turnos distintos y seguir deduplicando líneas idénticas.
                    mid = 'agy:%s:%s:%s:%d:%d:%d' % (
                        origin,
                        j.get('step_index', idx),
                        j.get('created_at') or '',
                        u['input_tokens'],
                        u['output_tokens'],
                        u['cache_read_input_tokens'],
                    )
                    msgs[mid] = (origin, j.get('model') or '?', u, tools)
                    continue
                # Formato Claude Code (message.usage)
                m = j.get('message')
                if not isinstance(m, dict) or m.get('role') != 'assistant' or not m.get('id'):
                    continue
                u = m.get('usage')
                if not isinstance(u, dict):
                    continue
                uses = [c for c in m.get('content') or [] if isinstance(c, dict) and c.get('type') == 'tool_use']
                for c in uses:
                    calls[c.get('id') or (m['id'], json.dumps(c, sort_keys=True))] = c.get('name', '?')
                tools = [c.get('name', '?') for c in uses]
                prev = msgs.get(m['id'])
                # Un mismo mensaje se repite por bloque de contenido: la última copia trae el usage final.
                msgs[m['id']] = (origin, m.get('model') or '?', u, tools + (prev[3] if prev else []))
    r = {'files': files, 'msgs': msgs, 'total': [0] * 4, 'model': {}, 'origin': {}, 'kind': {}, 'tool': {}, 'turns': [],
         'span': (min(stamps), max(stamps)) if stamps else ('?', '?')}
    for mid, (origin, model, u, tools) in msgs.items():
        v = vec(u)
        add(r['total'], v)
        add(r['model'].setdefault(model, [0] * 4), v)
        add(r['origin'].setdefault(origin, [0] * 4), v)
        add(r['kind'].setdefault(kind[origin], [0] * 4), v)
        r['turns'].append((sum(v), origin, model, sorted(set(tools)), v))
    for name in calls.values():
        r['tool'][name] = r['tool'].get(name, 0) + 1
    return r


def report(r):
    total, turns, files, msgs = r['total'], r['turns'], r['files'], r['msgs']
    read = total[0] + total[2] + total[3]
    ratio = '%.1f %%' % (100.0 * total[3] / read) if read else '—'
    peak = max([t[4][0] + t[4][2] + t[4][3] for t in turns] or [0])
    main_turns = sum(1 for t in turns if t[1] == 'sesión')
    tools_sorted = sorted(r['tool'].items(), key=lambda kv: (-kv[1], kv[0]))
    worst = sorted(turns, key=lambda t: -t[0])
    summary = ['Tokens de la sesión: %s · lectura de caché %s · contexto máximo por turno %s' % (num(sum(total)), ratio, num(peak))]
    line = '  herramientas: %s' % (' · '.join('%s %d' % kv for kv in tools_sorted[:4]) or 'ninguna')
    if worst:
        tot, origin, model, tools, v = worst[0]
        line += ' · turno más caro: %s (%s · %s · %s)' % (num(tot), origin, model, ', '.join(tools) or 'sin herramienta')
    summary.append(line)
    rep = ['Tokens de la sesión: %s' % num(sum(total)),
           '  mensajes únicos: %d · orígenes: %d (sesión + %d subagentes)' % (len(msgs), len(files), len(files) - 1),
           '  ' + fmt(total),
           '  lectura de caché: %s · contexto máximo por turno: %s · turnos: %d de la sesión, %d de subagentes'
           % (ratio, num(peak), main_turns, len(turns) - main_turns),
           '', 'Por modelo:']
    rep += ['  %-28s %s' % (k, fmt(v)) for k, v in sorted(r['model'].items(), key=lambda kv: -sum(kv[1]))]
    rep += ['', 'Por origen:']
    rep += ['  %-28s %s' % (k, fmt(v)) for k, v in sorted(r['origin'].items(), key=lambda kv: -sum(kv[1]))]
    rep += ['', 'Llamadas por herramienta:', '  ' + (' · '.join('%s %d' % kv for kv in tools_sorted) or 'ninguna')]
    rep += ['', 'Los 5 turnos más caros:']
    for tot, origin, model, tools, v in worst[:5]:
        rep.append('  %s  %s · %s · %s' % (num(tot), origin, model, ', '.join(tools) or 'sin herramienta'))
        rep.append('      ' + fmt(v))
    return summary, rep, ratio


def write_session_block(out, mine, sid):
    """--out: un bloque por sesión; el de esta sesión se sustituye y el de otra se queda."""
    try:
        old = open(out, encoding='utf-8').read().splitlines()
    except OSError:
        old = []
    blocks, cur = [], []
    for l in old:
        if l.startswith('=== sesión ') and cur:
            blocks.append(cur)
            cur = []
        cur.append(l)
    if cur:
        blocks.append(cur)
    new, done = [], False
    for b in blocks:
        if b[0].startswith('=== sesión %s ' % sid):
            if not done:
                new.append(mine)
                done = True
            continue
        while b and not b[-1].strip():
            b = b[:-1]
        if b:
            new.append(b)
    if not done:
        new.append(mine)
    with open(out, 'w', encoding='utf-8') as fh:
        fh.write('\n\n'.join('\n'.join(b) for b in new) + '\n')


def find_transcript(sid):
    p = os.path.join(projdir, sid + '.jsonl')
    if os.path.isfile(p):
        return p
    g = sorted(glob.glob(os.path.join(cfgbase, 'projects', '*', sid + '.jsonl')))
    if g:
        return g[0]
    # Antigravity: guardado por los hooks o en ~/.gemini/antigravity*/brain/<sid>/.system_generated/logs/transcript.jsonl
    try:
        gd = subprocess.run(['git', '-C', root, 'rev-parse', '--git-path', 'phase-runtime'], capture_output=True, text=True, timeout=20).stdout.strip()
        if gd:
            if not os.path.isabs(gd):
                gd = os.path.join(root, gd)
            mf = os.path.join(gd, 'agy-transcript-' + sid)
            if os.path.isfile(mf):
                at = open(mf, encoding='utf-8').read().strip()
                if os.path.isfile(at):
                    return at
    except (OSError, subprocess.SubprocessError):
        pass
    home = os.path.expanduser('~')
    for app in ('antigravity', 'antigravity-cli', 'antigravity-ide'):
        for fname in AGY_TRANSCRIPTS:
            at = os.path.join(home, '.gemini', app, 'brain', sid, '.system_generated', 'logs', fname)
            if os.path.isfile(at):
                return at
    return ''


def epic_sids(slug):
    """Las sesiones únicas (columna 3) del log de desempeño de la épica, como perf_emit lo nombra."""
    try:
        gd = subprocess.run(['git', '-C', root, 'rev-parse', '--git-dir'], capture_output=True, text=True, timeout=20).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return []
    if not gd:
        return []
    if not os.path.isabs(gd):
        gd = os.path.join(root, gd)
    sids = []
    try:
        with open(os.path.join(gd, 'phase-runtime', 'perf-epic_%s.tsv' % slug), encoding='utf-8', errors='replace') as fh:
            for line in fh:
                f = line.rstrip('\n').split('\t')
                if len(f) > 2 and re.fullmatch(r'[A-Za-z0-9_-]+', f[2]) and f[2] != 'nosesion' and f[2] not in sids:
                    sids.append(f[2])
    except OSError:
        pass
    return sids


def sid_of(path):
    norm = os.path.normpath(path)
    parts = norm.split(os.sep)
    if len(parts) >= 4 and parts[-1] in AGY_TRANSCRIPTS and parts[-2] == 'logs' and parts[-3] == '.system_generated':
        return parts[-4]
    return os.path.basename(path[:-6] if path.endswith('.jsonl') else path)


if not epic:
    r = build(main)
    summary, rep, _ = report(r)
    if not out:
        print('\n'.join(summary if mode == 'summary' else rep))
        sys.exit(0)
    head = '=== sesión %s · %s ===' % (sid_of(main), datetime.date.today().isoformat())
    write_session_block(out, [head] + rep, sid_of(main))
    print('\n'.join(summary))
    print('  → %s' % os.path.relpath(out))
    sys.exit(0)

# ── --epic: todas las sesiones de la épica ──
warn = ''
paths, missing = [], []
sids = epic_sids(epic)
for sid in sids:
    tp = find_transcript(sid)
    if tp:
        paths.append((sid, tp))
    else:
        missing.append(sid)
if not sids:
    warn = 'aviso: sin log de desempeño, sólo la sesión actual'
    if main and os.path.isfile(main):
        paths = [(sid_of(main), main)]
if not paths:
    m = 'sin transcript: %s; no hay total de tokens.' % (
        'ninguna sesión de la épica %s tiene transcript' % epic if sids else 'no hay log de desempeño ni sesión actual')
    print(m)
    if warn:
        print(warn)
    if out:
        with open(out, 'w', encoding='utf-8') as fh:
            fh.write(m + '\n' + (warn + '\n' if warn else ''))
    sys.exit(0)
child_sids = set()
for sid, tp in paths:
    if agy_brain_root(tp):
        for _, sub_tp, _ in agy_subagents(tp):
            child_sids.add(sid_of(sub_tp))
if child_sids:
    paths = [(sid, tp) for sid, tp in paths if sid not in child_sids]
parts = [(sid, build(tp)) for sid, tp in paths]
total = [0] * 4
by_model, by_kind = {}, {}
for sid, r in parts:
    add(total, r['total'])
    for k, v in r['model'].items():
        add(by_model.setdefault(k, [0] * 4), v)
    for k, v in r['kind'].items():
        add(by_kind.setdefault(k, [0] * 4), v)
read = total[0] + total[2] + total[3]
ratio = '%.1f %%' % (100.0 * total[3] / read) if read else '—'
head = ['=== épica %s · %d sesiones ===' % (epic, len(parts)), 'Tokens de la épica: %s' % num(sum(total)), '  ' + fmt(total),
        '  lectura de caché: %s' % ratio, '', 'Por modelo:']
head += ['  %-28s %s' % (k, fmt(v)) for k, v in sorted(by_model.items(), key=lambda kv: -sum(kv[1]))]
head += ['', 'Por tipo de origen:']
head += ['  %-28s %s' % (k, fmt(by_kind[k])) for k in TYPES if k in by_kind]
head += ['', 'Sesiones:']
for sid, r in parts:
    head.append('  %s · %s → %s · %s' % (sid, r['span'][0], r['span'][1], num(sum(r['total']))))
for sid in missing:
    head.append('  %s · sin transcript' % sid)
if warn:
    head += ['', warn]
summary = ['Tokens de la épica: %s · %d sesiones · lectura de caché %s' % (num(sum(total)), len(parts), ratio)]
if warn:
    summary.append(warn)
blocks = [head]
for sid, r in parts:
    blocks.append(['=== sesión %s · %s ===' % (sid, datetime.date.today().isoformat())] + report(r)[1])
if not out:
    print('\n'.join(summary) if mode == 'summary' else '\n\n'.join('\n'.join(b) for b in blocks))
    sys.exit(0)
with open(out, 'w', encoding='utf-8') as fh:
    fh.write('\n\n'.join('\n'.join(b) for b in blocks) + '\n')
print('\n'.join(summary))
print('  → %s' % os.path.relpath(out))
PY
