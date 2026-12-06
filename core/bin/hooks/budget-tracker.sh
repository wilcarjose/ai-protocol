#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# budget-tracker.sh — hook PostToolUse de todas las herramientas (.claude/settings.json).
#
# Cuenta las llamadas a herramientas de la sesión principal en una rama phase/<épica>/<fase> o epic/<slug> de /run-epic
# (el contador es de la sesión: archivo budget-<sesión>) y avisa a Claude (sin
# bloquear) al 75 % del tope y al tope: 150 llamadas, 80 si la fase es «> **Modo:** ligero». También avisa si el contexto
# pasa de 185000 tokens, poco antes de la autocompactación (la última «usage» del transcript, mirada cada 5 llamadas).
# Es lo que .claude/skills/phase/SKILL.md §Tope de la fase pide. El estado vive en .git/phase-runtime/ de cada worktree:
# no ensucia git status.
# Los topes se afinan por proyecto, sin tocar el kit: BUDGET_MAX_TOOLS (150), BUDGET_MAX_TOOLS_LIGHT (80) y
# BUDGET_MAX_CONTEXT (185000), del entorno (gana) o de .ai/project/verify.conf («VAR=n» o «VAR=${VAR:-n}»).
# Además alimenta el log de desempeño (bin/perf-log.sh; PERF_LOG=0 lo apaga): eventos script/commit (cierra el t0 que
# dejó guard-bash), ctx (cada 5 llamadas), ask y budget, en $R_RT/perf-<rama>.tsv; sin git ni awk extra.
# Fail-open: cualquier error sale 0 sin imprimir nada.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

# Los subagentes tienen su propio maxTurns y su propio contexto: no cuentan. Salvo el ejecutor de run-epic (phase-runner,
# con o sin espacio de nombres), de quien sólo se cierra el t0 de sus scripts y commits (perf_close_t0), sin contar ni medir.
RUNNER=0
if [ -n "$(json_str agent_id)" ]; then
    case $(json_str agent_type) in phase-runner|*:phase-runner|*/phase-runner) RUNNER=1 ;; *) exit 0 ;; esac
fi
CWD=$(json_str cwd)
repo_info "${CWD:-.}" || exit 0
# Sólo las ramas de trabajo: main y las demás salen sin pagar ni el session_id.
case $R_BR in phase/*/*|epic/?*) ;; *) exit 0 ;; esac

# perf_close_t0: cierra el t0 que dejó guard-bash (script o commit) con su evento; usa SID.
perf_close_t0() {
    tool_use_id
    if [ -n "$TID" ] && [ -f "$R_RT/t0-$TID" ]; then
        _k=''; _n=''
        IFS='	' read -r _k _n < "$R_RT/t0-$TID" 2> /dev/null || true
        if [ "$_k" = script ]; then _t0=$(stat -c %Y "$R_RT/t0-$TID" 2> /dev/null) || _t0=''; fi
        rm -f "$R_RT/t0-$TID" 2> /dev/null
        case $HOOK_IN in *'"hook_event_name":"PostToolUseFailure"'*|*'"hook_event_name": "PostToolUseFailure"'*) RC=1 ;; *) RC=0 ;; esac
        if [ "$_k" = commit ]; then perf_emit commit "$SID" "$_n" - "$RC"
        elif [ "$_k" = script ]; then
            NOW=$(date +%s 2> /dev/null) || NOW=''
            case $_t0 in ''|*[!0-9]*) _d='?' ;; *) _d=$((NOW - _t0)) ;; esac
            [ -z "$NOW" ] || perf_emit script "$SID" "$_n" "$_d" "$RC"
        fi
    fi
}

SID=$(json_str session_id)
[ -n "$SID" ] || SID=${CLAUDE_CODE_SESSION_ID:-}
[ -n "$SID" ] || SID=nosesion
case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac

if [ "$RUNNER" = 1 ]; then
    in_work && perf_on && perf_close_t0
    exit 0
fi

ST=$R_RT/budget-$SID
B=''; N=0; TOPE=0; CTXN=0; EX=0; LTOK=''; PF=''
[ ! -f "$ST" ] || read -r B N TOPE CTXN EX LTOK PF < "$ST" 2> /dev/null || true
case $N$TOPE$CTXN$EX in ''|*[!0-9]*) B='' ;; esac
[ "$TOPE" -gt 0 ] 2> /dev/null || B=''
if [ "$B" != "$R_BR" ]; then
    # Una rama nueva (o un archivo nuevo): sólo cuenta si es de fase o una épica run-epic; contador a cero, tope según el
    # modo de la fase, y fuera lo viejo (budget de 7 días, t0 huérfanos de 1 día, perf de 14).
    in_work || exit 0
    N=0; CTXN=0; EX=0; LTOK=0; PF=''; TOPE=$(cfg_num BUDGET_MAX_TOOLS 150)
    mkdir -p "$R_RT" 2> /dev/null || exit 0
    find "$R_RT" \( -name 'budget-*' -mtime +7 -o -name 't0-*' -mtime +1 -o -name 'perf-*.tsv' -mtime +14 \) -exec rm -f {} + 2> /dev/null
    if in_phase; then
        phase_file
        if [ -n "$R_PH" ] && grep -q '^> \*\*Modo:\*\* *ligero' "$R_PH" 2> /dev/null; then TOPE=$(cfg_num BUDGET_MAX_TOOLS_LIGHT 80); fi
    fi
fi
case $LTOK in ''|*[!0-9]*) LTOK=0 ;; esac
case $PF in 0|1) ;; *) if perf_on; then PF=1; else PF=0; fi ;; esac
N=$((N + 1))
T75=$((TOPE * 3 / 4))

MSG=''; EVB=''
if [ "$N" -eq "$T75" ]; then
    if in_phase; then MSG="Llevas $N/$TOPE llamadas en la fase: prioriza cerrar las filas en curso."
    else MSG="Llevas $N/$TOPE llamadas en la sesión de /run-epic: cierra la fase en curso, haz el checkpoint (bin/perf-log.sh gate) y sigue; no abras otra sesión."; fi
    EVB=75
fi
CAP=0
if [ "$N" -ge "$TOPE" ] && [ $(((N - TOPE) % 10)) -eq 0 ]; then CAP=1; fi

# El contexto, cada 5 llamadas: suma de input, cache_read y cache_creation de la última «usage» de los últimos 128 KB.
CTXMSG=''
if [ $((N % 5)) -eq 0 ]; then
    TP=$(json_str transcript_path)
    if [ -n "$TP" ] && [ -f "$TP" ]; then
        TOK=$(tail -c 131072 "$TP" 2> /dev/null | awk '
            function num(l, k,   r) { if (match(l, "\"" k "\": *[0-9]+")) { r = substr(l, RSTART, RLENGTH); sub(/^.*: */, "", r); return r + 0 } return 0 }
            index($0, "\"usage\"") > 0 && index($0, "\"input_tokens\"") > 0 { t = num($0, "input_tokens") + num($0, "cache_read_input_tokens") + num($0, "cache_creation_input_tokens") }
            END { print t + 0 }')
        case $TOK in ''|*[!0-9]*) TOK=0 ;; esac
        LTOK=$TOK
        [ "$PF" != 1 ] || perf_emit ctx "$SID" "$TOK" "$N"
        CTXMAX=$(cfg_num BUDGET_MAX_CONTEXT 185000)
        if [ "$TOK" -gt "$CTXMAX" ] && { [ "$CTXN" -eq 0 ] || [ $((N - CTXN)) -ge 10 ]; }; then
            CTXN=$N; CAP=1
            CTXMSG="El contexto ya pasa de $((CTXMAX / 1000))k tokens (~$((TOK / 1000))k). "
        fi
    fi
fi

if [ "$CAP" -eq 1 ] && in_phase; then
    # Superaciones por rama: la primera vez de esta sesión que se llega al tope (de llamadas o de contexto) suma 1.
    XF=$R_RT/exceeded-$(printf '%s' "$R_BR" | tr '/' '_')
    XN=0
    [ ! -f "$XF" ] || read -r XN < "$XF" 2> /dev/null || true
    case $XN in ''|*[!0-9]*) XN=0 ;; esac
    if [ "$EX" -eq 0 ]; then XN=$((XN + 1)); EX=1; printf '%s\n' "$XN" > "$XF" 2> /dev/null; fi
    MSG="${CTXMSG}Tope de la fase (phase/SKILL.md §Tope): cierra BLOQUEADA ya, con filas hechas, qué falta y dónde quedó (si sólo queda el cierre, con el verify completo en verde, termínalo)."
    [ "$XN" -lt 2 ] || MSG="$MSG Segunda vez: la fase es demasiado grande, se divide (/plan-phase)."
elif [ "$CAP" -eq 1 ]; then
    # run-epic: el tope no bloquea la fase: pide un checkpoint y seguir.
    EX=1
    MSG="${CTXMSG}Tope de la sesión de /run-epic: deja comiteado lo hecho, haz el checkpoint (bin/perf-log.sh gate) y sigue; no abras otra sesión."
fi

# Log de desempeño: cierra el t0 de guard-bash (script o commit), y registra ask y los avisos de tope.
if [ "$PF" = 1 ]; then
    perf_close_t0
    case $HOOK_IN in *'"tool_name":"AskUserQuestion"'*|*'"tool_name": "AskUserQuestion"'*) perf_emit ask "$SID" ;; esac
    if [ -n "$MSG" ]; then
        if [ -n "$EVB" ]; then perf_emit budget "$SID" "$N/$TOPE" 75; else perf_emit budget "$SID" "$N/$TOPE" tope; fi
    fi
fi

[ -d "$R_RT" ] || mkdir -p "$R_RT" 2> /dev/null
printf '%s %s %s %s %s %s %s\n' "$R_BR" "$N" "$TOPE" "$CTXN" "$EX" "$LTOK" "$PF" > "$ST" 2> /dev/null || exit 0
[ -z "$MSG" ] || printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$MSG"
exit 0
