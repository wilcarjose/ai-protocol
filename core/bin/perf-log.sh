#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# perf-log.sh — el log de desempeño de una rama de trabajo (phase/<épica>/<fase> o epic/<slug> de /run-epic).
#
# ◆ QUÉ ES
#   Los hooks (bin/hooks/guard-bash.sh, budget-tracker.sh, phase-brief.sh, subagent-stop.sh) anotan eventos en
#   .git/phase-runtime/perf-<rama con / → _>.tsv (fuera del árbol: git status sigue limpio). Una línea TSV por evento:
#       epoch  evento  sesión  f1  f2  f3
#       script   nombre de bin/*.sh + args · duración en s · rc (0, o 1 si falló)
#       commit   tipo(ámbito) · - · rc
#       ctx      tokens de contexto · llamadas de la sesión
#       compact  llamadas · -
#       ask      un AskUserQuestion
#       budget   llamadas/tope · 75 | tope
#       relay    fase · motivo (lo escribe «gate»)
#       agent    agent_type · modelo · «duración s/tokens de salida/contexto máx» (los viejos, sólo «dur/out»)
#   PERF_LOG=0 (entorno o .ai/project/verify.conf) lo apaga. Los hooks no hacen git ni awk extra por llamada.
#
# ◆ USO
#   sh bin/perf-log.sh gate <slug>
#       ¿toca un checkpoint (push)? Nunca es un corte: se sigue. Lee los contadores del budget-tracker (la sesión más reciente): imprime «RELEVO …» si
#       el contexto pasa de EPIC_RELAY_CONTEXT (140000) o las llamadas de EPIC_RELAY_TOOLS (120), si no «SEGUIR …». Sale 0.
#   sh bin/perf-log.sh report [--tramo|--final] <slug>
#       el reporte (stdout): sólo la épica (commits desde el merge-base con origin/main, o main): fases (entre
#       «chore(epic-NN): start|resume» y el commit exacto «chore(phase-NN-FF): close»; «close fix» no cuenta), con la
#       columna «ejecutor» (duración/salida/ctx máx del phase-runner de la fase), scripts, agentes y eventos. --tramo = desde el último start/resume; --final (por defecto) = todo.
#   Los topes: EPIC_RELAY_CONTEXT y EPIC_RELAY_TOOLS, del entorno (gana) o de .ai/project/verify.conf.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 1
# shellcheck source=hooks/lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/hooks/lib.sh" < /dev/null 2> /dev/null || { echo 'perf-log: falta bin/hooks/lib.sh' >&2; exit 1; }

cmd=${1:-}; [ $# -eq 0 ] || shift
mode=--final
if [ "$cmd" = report ]; then
    case ${1:-} in --tramo|--final) mode=$1; shift ;; esac
fi
slug=${1:-}
case $cmd in gate|report) ;; *) echo 'uso: sh bin/perf-log.sh gate <slug> | report [--tramo|--final] <slug>' >&2; exit 2 ;; esac
case $slug in ''|*[!A-Za-z0-9._-]*) echo 'perf-log: falta el slug de la épica (NN-nombre)' >&2; exit 2 ;; esac
repo_info . || { echo 'perf-log: no es un repo git con commits' >&2; exit 1; }
PB=$(printf '%s' "$R_BR" | tr -c 'A-Za-z0-9._-' _)
TSV=$R_RT/perf-$PB.tsv

if [ "$cmd" = gate ]; then
    BF=''
    if [ -f "$R_RT/agy-last-main-sid" ]; then
        read -r MSID < "$R_RT/agy-last-main-sid" 2> /dev/null || MSID=''
        [ -n "$MSID" ] && [ -f "$R_RT/budget-$MSID" ] && BF="$R_RT/budget-$MSID"
    fi
    # shellcheck disable=SC2012  # nombres controlados (budget-<sesión>)
    [ -n "$BF" ] || BF=$(ls -t "$R_RT"/budget-* 2> /dev/null | head -n 1)
    N=0; TOK=0
    [ -z "$BF" ] || read -r _ N _ _ _ TOK _ < "$BF" 2> /dev/null || true
    case $N in ''|*[!0-9]*) N=0 ;; esac
    case $TOK in ''|*[!0-9]*) TOK=0 ;; esac
    BSID=${BF##*budget-}
    if [ -n "$BF" ] && { [ -f "$R_RT/agy-transcript-$BSID" ] || [ -f "$R_RT/agy-last-main-sid" ]; }; then MC=$(cfg_num AGY_EPIC_RELAY_CONTEXT 350000)
    else MC=$(cfg_num EPIC_RELAY_CONTEXT 140000); fi
    MT=$(cfg_num EPIC_RELAY_TOOLS 120)
    why=''
    [ "$TOK" -lt "$MC" ] || why="contexto $TOK ≥ $MC"
    [ "$N" -lt "$MT" ] || why="${why:+$why; }llamadas $N ≥ $MT"
    if [ -n "$why" ]; then
        # shellcheck disable=SC2034  # NOW lo lee perf_emit (hooks/lib.sh), que se carga con «source»
        NOW=$(date +%s); perf_on && perf_emit relay "${BF##*budget-}" "$slug" "$why"
        echo "RELEVO ($why): checkpoint (push) y sigue; no abras otra sesión"
    else echo "SEGUIR (contexto $TOK/$MC, llamadas $N/$MT)"; fi
    exit 0
fi

# ── report ──
NN=${slug%%-*}
# Ventana: sólo lo de esta épica, desde el merge-base con origin/main (o main); sin base —o estando en ella— el historial entero.
RANGE=''
for _b in origin/main main; do
    B=$(git -C "$R_TOP" merge-base HEAD "$_b" 2> /dev/null) || B=''
    [ -z "$B" ] || break
done
if [ -n "$B" ] && [ "$B" != "$(git -C "$R_TOP" rev-parse HEAD 2> /dev/null)" ]; then RANGE="$B..HEAD"; fi
# shellcheck disable=SC2086  # RANGE vacío o una sola palabra
GL=$(git -C "$R_TOP" log --reverse --format='%ct%x09%h%x09%s' $RANGE 2> /dev/null | awk -F '\t' -v nn="$NN" '
    $3 ~ ("^chore\\(epic-" nn "\\): (start|resume)") || $3 ~ ("^chore\\(phase-" nn "-[0-9A-Za-z]+\\): close$") || $3 ~ /^[a-z]+(\([^)]*\))?!?: / { print "G\t" $0 }')
AGY_AGENTS=''
if [ -f "$TSV" ] && ! grep -q '	agent	' "$TSV" 2> /dev/null && command -v python3 > /dev/null 2>&1; then
    _has_agy=0
    for _at in "$R_RT"/agy-transcript-*; do [ -f "$_at" ] && _has_agy=1 && break; done
    if [ "$_has_agy" = 1 ]; then
        AGY_AGENTS=$(python3 -I - "$R_RT" "$TSV" 2> /dev/null <<'PY' || true
import datetime, json, os, re, sys

rt, tsv = sys.argv[1], sys.argv[2]
uuid_re = re.compile(r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b')
TRANS = ('transcript.jsonl', 'transcript_full.jsonl')


def parse_ts(s):
    if not isinstance(s, str) or not s:
        return None
    m = re.match(r'^(\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:\d{2})(?:\.(\d+))?(Z|[+-]\d{2}:?\d{2})?$', s.strip())
    if not m:
        return None
    base, frac, tz = m.group(1), m.group(2) or '', m.group(3) or 'Z'
    if tz == 'Z':
        tz = '+00:00'
    elif len(tz) == 5:
        tz = tz[:3] + ':' + tz[3:]
    iso = base.replace(' ', 'T') + ('.' + (frac + '000000')[:6] if frac else '') + tz
    try:
        return datetime.datetime.fromisoformat(iso).timestamp()
    except ValueError:
        return None


def brain_root(p):
    parts = os.path.normpath(p).split(os.sep)
    if len(parts) >= 4 and parts[-1] in TRANS and parts[-2] == 'logs' and parts[-3] == '.system_generated':
        return os.sep.join(parts[:-4]) or os.sep
    return ''


def pick_transcript(broot, cid, fallback=''):
    for fn in TRANS:
        p = os.path.join(broot, cid, '.system_generated', 'logs', fn)
        if os.path.isfile(p):
            return p
    return fallback if os.path.isfile(fallback) else ''


sids = []
try:
    with open(tsv, encoding='utf-8', errors='replace') as fh:
        for line in fh:
            f = line.rstrip('\n').split('\t')
            if len(f) > 2 and f[2] and f[2] != 'nosesion' and f[2] not in sids:
                sids.append(f[2])
except OSError:
    sys.exit(0)

emitted = set()
for sid in sids:
    mf = os.path.join(rt, 'agy-transcript-' + sid)
    if not os.path.isfile(mf):
        continue
    try:
        raw_tp = open(mf, encoding='utf-8').read().strip()
    except OSError:
        continue
    broot = brain_root(raw_tp)
    if not broot:
        continue
    tp = pick_transcript(broot, sid, raw_tp)
    if not tp:
        continue
    seen = {sid}
    pending = []
    children = []
    try:
        with open(tp, encoding='utf-8', errors='replace') as fh:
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
                            pending.append(tn)
                elif j.get('type') == 'GENERIC':
                    raw = json.dumps(j)
                    if 'conversationId' not in raw and 'invoke_subagent' not in raw:
                        continue
                    for cid in uuid_re.findall(raw):
                        if cid in seen:
                            continue
                        sub_tp = pick_transcript(broot, cid)
                        if sub_tp:
                            seen.add(cid)
                            tn = pending.pop(0) if pending else 'other'
                            children.append((cid, sub_tp, tn or 'other'))
    except OSError:
        continue
    for cid, sub_tp, tn in children:
        if cid in emitted:
            continue
        emitted.add(cid)
        ts_list = []
        model = ''
        steps = {}
        try:
            with open(sub_tp, encoding='utf-8', errors='replace') as fh:
                for idx, line in enumerate(fh):
                    try:
                        j = json.loads(line)
                    except ValueError:
                        continue
                    if not isinstance(j, dict):
                        continue
                    tval = parse_ts(j.get('created_at') or j.get('timestamp'))
                    if tval is not None:
                        ts_list.append(tval)
                    if j.get('type') == 'PLANNER_RESPONSE':
                        if not model and j.get('model'):
                            model = str(j.get('model'))
                        if 'input_tokens' in j or 'output_tokens' in j:
                            sk = j.get('step_index', idx)
                            steps[sk] = (int(j.get('output_tokens') or 0), int(j.get('input_tokens') or 0) + int(j.get('cache_read_tokens') or 0))
        except OSError:
            continue
        if ts_list:
            t0, t1 = min(ts_list), max(ts_list)
            epoch_fin = int(t1)
            dur = max(0, int(t1 - t0))
        else:
            try:
                epoch_fin = int(os.path.getmtime(sub_tp))
            except OSError:
                epoch_fin = 0
            dur = 0
        out = sum(v[0] for v in steps.values())
        cmax = max((v[1] for v in steps.values()), default=0)
        print('E\t%d\tagent\t%s\t%s\t%s\t%d/%d/%d' % (epoch_fin, sid, tn, model or '?', dur, out, cmax))
PY
        )
    fi
fi
{ printf '%s\n' "$GL"; [ ! -f "$TSV" ] || sed 's/^/E\t/' "$TSV"; [ -z "$AGY_AGENTS" ] || printf '%s\n' "$AGY_AGENTS"; } | awk -F '\t' -v mode="$mode" -v nn="$NN" -v slug="$slug" -v br="$R_BR" '
    function dur(s) { return sprintf("%dm%02ds", s / 60, s % 60) }
    function runner(t) { return t == "phase-runner" || t ~ /[:\/]phase-runner$/ }
    $1 == "G" { ng++; gt[ng] = $2; gh[ng] = $3; gs[ng] = $4; next }
    $1 == "E" { ne++; et[ne] = $2; ev[ne] = $3; es[ne] = $4; e1[ne] = $5; e2[ne] = $6; e3[ne] = $7; next }
    END {
        t0 = 0
        closere = "^chore\\(phase-" nn "-[0-9A-Za-z]+\\): close$"
        if (mode == "--tramo") for (i = 1; i <= ng; i++) if (gs[i] ~ ("^chore\\(epic-" nn "\\): (start|resume)")) t0 = gt[i]
        printf "# Desempeño de %s (rama %s, %s)\n\n", slug, br, (mode == "--tramo" ? "tramo" : "final")
        print "## Fases"
        print "| fase | inicio→fin | reloj | commits | ejecutor (dur/salida/ctx máx) |"
        print "|---|---|---|---|---|"
        prev = 0; cnt = 0; any = 0
        for (i = 1; i <= ng; i++) {
            s = gs[i]
            if (s ~ ("^chore\\(epic-" nn "\\): (start|resume)")) { prev = gt[i]; prevh = gh[i]; cnt = 0; continue }
            if (s ~ closere) {
                if (gt[i] >= t0 && prev > 0) {
                    ph = s; sub(/^chore\(phase-/, "", ph); sub(/\).*$/, "", ph)
                    xd = 0; xo = 0; xc = 0; xn = 0
                    for (j = 1; j <= ne; j++) if (ev[j] == "agent" && runner(e1[j]) && !used[j] && et[j] > prev && et[j] <= gt[i] + 30) {
                        split(e3[j], p, "/")
                        if (p[1] ~ /^[0-9]+$/ && et[j] - p[1] > gt[i]) continue
                        used[j] = 1; xn++
                        if (p[1] ~ /^[0-9]+$/) xd += p[1]; if (p[2] ~ /^[0-9]+$/) xo += p[2]; if (p[3] ~ /^[0-9]+$/ && p[3] + 0 > xc) xc = p[3] + 0 }
                    printf "| %s | %s→%s | %s | %d | %s |\n", ph, prevh, gh[i], dur(gt[i] - prev), cnt + 1, (xn ? dur(xd) "/" xo "/" xc : "—")
                    any = 1
                }
                prev = gt[i]; prevh = gh[i]; cnt = 0; continue
            }
            cnt++
        }
        if (!any) print "| (ninguna fase cerrada en la ventana) | | | | |"
        print ""
        print "## Scripts"
        print "| script | n | total | máx | rc≠0 |"
        print "|---|---|---|---|---|"
        for (j = 1; j <= ne; j++) if (ev[j] == "script" && et[j] >= t0) { k = e1[j]; sn[k]++; if (e2[j] ~ /^[0-9]+$/) { st[k] += e2[j]; if (e2[j] + 0 > sm[k] + 0) sm[k] = e2[j] }; if (e3[j] != 0) sf[k]++ }
        for (k in sn) printf "| %s | %d | %s | %s | %d |\n", k, sn[k], dur(st[k]), dur(sm[k]), sf[k]
        print ""
        print "## Agentes"
        print "| agent_type | n | modelo | duración | tokens salida | ctx máx |"
        print "|---|---|---|---|---|---|"
        for (j = 1; j <= ne; j++) if (ev[j] == "agent" && et[j] >= t0) {
            k = e1[j] SUBSEP e2[j]; an[k]++; split(e3[j], p, "/")
            if (p[1] ~ /^[0-9]+$/) ad[k] += p[1]; if (p[2] ~ /^[0-9]+$/) at[k] += p[2]
            if (p[3] ~ /^[0-9]+$/) { if (p[3] + 0 > ac[k] + 0) ac[k] = p[3] + 0; acs[k] = 1 }
            if (runner(e1[j]) && p[3] ~ /^[0-9]+$/ && p[3] + 0 > mxr) mxr = p[3] + 0 }
        for (k in an) { split(k, kk, SUBSEP); printf "| %s | %d | %s | %s | %d | %s |\n", kk[1], an[k], kk[2], dur(ad[k]), at[k], (acs[k] ? ac[k] : "—") }
        print ""
        print "## Eventos"
        nc = nk = na = nb = nr = 0; mx = 0
        for (j = 1; j <= ne; j++) if (et[j] >= t0) {
            if (ev[j] == "commit") ncm++
            else if (ev[j] == "compact") nk++
            else if (ev[j] == "ask") na++
            else if (ev[j] == "budget") nb++
            else if (ev[j] == "relay") { nr++; rl = rl "\n- relevo: " e2[j] }
            else if (ev[j] == "ctx" && e1[j] + 0 > mx) mx = e1[j] + 0
        }
        printf "- commits registrados: %d · compactaciones: %d · preguntas (ask): %d · avisos de tope: %d · relevos: %d\n", ncm, nk, na, nb, nr
        printf "- contexto máximo medido (sesión principal): %d tokens · del mayor ejecutor: %s\n", mx, (mxr ? mxr " tokens" : "—")
        if (rl != "") print substr(rl, 2)
    }'
exit 0
