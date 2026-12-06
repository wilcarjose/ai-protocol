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
#     --summary     sólo el resumen de dos líneas (el del chat y el del PR)
#     --out <ruta>  escribe el informe en .ai/epics/<NN-slug>/evidence/<archivo>.txt
#                   (otra ruta sale 2 sin escribir) e imprime el resumen: no hay
#                   que releer el archivo. El informe va en un bloque «=== sesión
#                   <id> · <fecha> ===»: repetirlo en la misma sesión lo
#                   sustituye y otra sesión (una fase reanudada) añade el suyo.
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

usage() { echo 'uso: sh bin/session-tokens.sh [--summary] [--out .ai/epics/<NN-slug>/evidence/<archivo>.txt] [transcript.jsonl]' >&2; exit 2; }
ROOT=$(cd "$(dirname "$0")/.." && pwd)
MODE=full; OUT=''; t=''
while [ $# -gt 0 ]; do
    case $1 in
        --summary) MODE=summary ;;
        --out) [ $# -ge 2 ] || usage; OUT=$2; shift ;;
        -*) usage ;;
        *) [ -z "$t" ] || usage; t=$1 ;;
    esac
    shift
done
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
if [ -z "$t" ]; then
    # Claude Code guarda los transcripts en <CLAUDE_CONFIG_DIR o ~/.claude>/projects/<proyecto>/, con la ruta del
    # proyecto como nombre, cada «/» y «.» como «-».
    base=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
    d=${CLAUDE_PROJECT_DIR_TRANSCRIPTS:-$base/projects/$(printf '%s' "$ROOT" | sed 's|[/.]|-|g')}
    sid=${CLAUDE_CODE_SESSION_ID:-}
    if [ -n "$sid" ] && [ -f "$d/$sid.jsonl" ]; then
        t=$d/$sid.jsonl
    else
        # El id de la sesión es único: si la carpeta del proyecto no lo tiene (otra ruta, un worktree, otro nombre de
        # carpeta), se busca en todas.
        # shellcheck disable=SC2012  # el primero; los nombres son UUID
        [ -z "$sid" ] || t=$(ls "$base"/projects/*/"$sid".jsonl 2>/dev/null | head -n 1)
        # shellcheck disable=SC2012  # el más reciente; los nombres son UUID
        [ -n "$t" ] || [ -n "$sid" ] || t=$(ls -t "$d"/*.jsonl 2>/dev/null | head -n 1)
    fi
    if [ -z "$sid" ]; then why="$why (sin CLAUDE_CODE_SESSION_ID: ¿la sesión no es de Claude Code?; ni un .jsonl en $d)"
    else why="$why (ni $d ni $base/projects/*/ tienen $sid.jsonl)"; fi
fi
# none <motivo>: sin total, lo dice (y lo deja en --out, una vez) y sale 0.
none() {
    m="sin transcript: $1; no hay total de tokens."
    echo "$m"
    [ -z "$OUT" ] || grep -qxF "$m" "$ROOT/$OUT" 2> /dev/null || printf '%s\n' "$m" >> "$ROOT/$OUT"
    exit 0
}
[ -n "$t" ] && [ -f "$t" ] || none "$why"
command -v python3 > /dev/null 2>&1 || none 'falta python3'

exec python3 -I - "$t" "$MODE" "${OUT:+$ROOT/$OUT}" <<'PY'
import datetime, glob, json, os, re, sys

main, mode, out = sys.argv[1], sys.argv[2], sys.argv[3]
base = main[:-6] if main.endswith('.jsonl') else main
files = [('sesión', main)] + [
    (os.path.basename(p)[:-6], p) for p in sorted(glob.glob(os.path.join(base, 'subagents', 'agent-*.jsonl')))
]
KEYS = ('input_tokens', 'output_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens')
NAMES = ('input', 'output', 'cache_creation', 'cache_read')

msgs = {}    # id -> (origen, modelo, usage, herramientas)
calls = {}   # cada tool_use una vez (por su id, o por su mensaje y su contenido) -> herramienta
for origin, path in files:
    try:
        fh = open(path, encoding='utf-8', errors='replace')
    except OSError:
        continue
    with fh:
        for line in fh:
            try:
                m = json.loads(line).get('message')
            except ValueError:
                continue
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

def vec(u):
    return [int(u.get(k) or 0) for k in KEYS]

def add(acc, v):
    for i, x in enumerate(v):
        acc[i] += x

def num(n):
    return format(n, ',')

total = [0] * 4
by_model, by_origin, by_tool = {}, {}, {}
turns = []
for mid, (origin, model, u, tools) in msgs.items():
    v = vec(u)
    add(total, v)
    add(by_model.setdefault(model, [0] * 4), v)
    add(by_origin.setdefault(origin, [0] * 4), v)
    turns.append((sum(v), origin, model, sorted(set(tools)), v))
for name in calls.values():
    by_tool[name] = by_tool.get(name, 0) + 1

read = total[0] + total[2] + total[3]
ratio = '%.1f %%' % (100.0 * total[3] / read) if read else '—'
peak = max([t[4][0] + t[4][2] + t[4][3] for t in turns] or [0])
main_turns = sum(1 for t in turns if t[1] == 'sesión')
tools_sorted = sorted(by_tool.items(), key=lambda kv: (-kv[1], kv[0]))
worst = sorted(turns, key=lambda t: -t[0])

def fmt(v):
    return '%s  (%s)' % (num(sum(v)), ', '.join('%s %s' % (n, num(x)) for n, x in zip(NAMES, v)))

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
rep += ['  %-28s %s' % (k, fmt(v)) for k, v in sorted(by_model.items(), key=lambda kv: -sum(kv[1]))]
rep += ['', 'Por origen:']
rep += ['  %-28s %s' % (k, fmt(v)) for k, v in sorted(by_origin.items(), key=lambda kv: -sum(kv[1]))]
rep += ['', 'Llamadas por herramienta:', '  ' + (' · '.join('%s %d' % kv for kv in tools_sorted) or 'ninguna')]
rep += ['', 'Los 5 turnos más caros:']
for tot, origin, model, tools, v in worst[:5]:
    rep.append('  %s  %s · %s · %s' % (num(tot), origin, model, ', '.join(tools) or 'sin herramienta'))
    rep.append('      ' + fmt(v))

if not out:
    print('\n'.join(summary if mode == 'summary' else rep))
    sys.exit(0)

# --out: un bloque por sesión; el de esta sesión se sustituye, el de otra se queda.
sid = os.path.basename(base)
head = '=== sesión %s · %s ===' % (sid, datetime.date.today().isoformat())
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
mine = [head] + rep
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
print('\n'.join(summary))
print('  → %s' % os.path.relpath(out))
PY
