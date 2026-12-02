#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# budget-tracker.sh — hook PostToolUse de todas las herramientas (.claude/settings.json).
#
# Cuenta las llamadas a herramientas de la sesión principal en una rama phase/<épica>/<fase> y avisa a Claude (sin
# bloquear) al 75 % del tope y al tope: 150 llamadas, 80 si la fase es «> **Modo:** ligero». También avisa si el contexto
# pasa de 185000 tokens, poco antes de la autocompactación (la última «usage» del transcript, mirada cada 5 llamadas).
# Es lo que .claude/skills/phase/SKILL.md §Tope de la fase pide. El estado vive en .git/phase-runtime/ de cada worktree:
# no ensucia git status.
# Los topes se afinan por proyecto, sin tocar el kit: BUDGET_MAX_TOOLS (150), BUDGET_MAX_TOOLS_LIGHT (80) y
# BUDGET_MAX_CONTEXT (185000), del entorno (gana) o de .ai/project/verify.conf («VAR=n» o «VAR=${VAR:-n}»).
# Fail-open: cualquier error sale 0 sin imprimir nada.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh
. "$HERE/lib.sh" 2> /dev/null || exit 0

# Los subagentes tienen su propio maxTurns y su propio contexto: no cuentan.
[ -z "$(json_str agent_id)" ] || exit 0
CWD=$(json_str cwd)
repo_info "${CWD:-.}" || exit 0
in_phase || exit 0

# cfg_num VAR DEFECTO: el valor numérico de VAR en el entorno (gana) o en .ai/project/verify.conf; si no, DEFECTO.
cfg_num() {
    _v=$(eval "printf '%s' \"\${$1:-}\"")
    case $_v in ''|*[!0-9]*)
        _v=''
        [ ! -f "$R_TOP/.ai/project/verify.conf" ] || _v=$(awk -v k="$1" '
            index($0, k "=") == 1 { v = substr($0, length(k) + 2); sub(/^\$\{[A-Za-z_]+:-/, "", v); sub(/[}# \t].*$/, "", v); if (v ~ /^[0-9]+$/) r = v }
            END { print r }' "$R_TOP/.ai/project/verify.conf" 2> /dev/null) ;;
    esac
    case $_v in ''|*[!0-9]*|0) _v=$2 ;; esac
    printf '%s' "$_v"
}

SID=$(json_str session_id)
[ -n "$SID" ] || SID=${CLAUDE_CODE_SESSION_ID:-}
[ -n "$SID" ] || SID=nosesion
case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac

ST=$R_RT/budget-$SID
B=''; N=0; TOPE=0; CTXN=0; EX=0
[ ! -f "$ST" ] || read -r B N TOPE CTXN EX < "$ST" 2> /dev/null || true
case $N$TOPE$CTXN$EX in ''|*[!0-9]*) B='' ;; esac
[ "$TOPE" -gt 0 ] 2> /dev/null || B=''
if [ "$B" != "$R_BR" ]; then
    # Una rama nueva (o un archivo nuevo): contador a cero, tope según el modo de la fase, y fuera lo de más de 7 días.
    N=0; CTXN=0; EX=0; TOPE=$(cfg_num BUDGET_MAX_TOOLS 150)
    mkdir -p "$R_RT" 2> /dev/null || exit 0
    find "$R_RT" -name 'budget-*' -mtime +7 -exec rm -f {} + 2> /dev/null
    phase_file
    if [ -n "$R_PH" ] && grep -q '^> \*\*Modo:\*\* *ligero' "$R_PH" 2> /dev/null; then TOPE=$(cfg_num BUDGET_MAX_TOOLS_LIGHT 80); fi
fi
N=$((N + 1))
T75=$((TOPE * 3 / 4))

MSG=''
if [ "$N" -eq "$T75" ]; then
    MSG="Llevas $N/$TOPE llamadas en la fase: prioriza cerrar las filas en curso."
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
        CTXMAX=$(cfg_num BUDGET_MAX_CONTEXT 185000)
        if [ "$TOK" -gt "$CTXMAX" ] && { [ "$CTXN" -eq 0 ] || [ $((N - CTXN)) -ge 10 ]; }; then
            CTXN=$N; CAP=1
            CTXMSG="El contexto ya pasa de $((CTXMAX / 1000))k tokens (~$((TOK / 1000))k). "
        fi
    fi
fi

if [ "$CAP" -eq 1 ]; then
    # Superaciones por rama: la primera vez de esta sesión que se llega al tope (de llamadas o de contexto) suma 1.
    XF=$R_RT/exceeded-$(printf '%s' "$R_BR" | tr '/' '_')
    XN=0
    [ ! -f "$XF" ] || read -r XN < "$XF" 2> /dev/null || true
    case $XN in ''|*[!0-9]*) XN=0 ;; esac
    if [ "$EX" -eq 0 ]; then XN=$((XN + 1)); EX=1; printf '%s\n' "$XN" > "$XF" 2> /dev/null; fi
    MSG="${CTXMSG}Tope de la fase (phase/SKILL.md §Tope): cierra BLOQUEADA ya, con filas hechas, qué falta y dónde quedó."
    [ "$XN" -lt 2 ] || MSG="$MSG Segunda vez: la fase es demasiado grande, se divide (/plan-phase)."
fi

mkdir -p "$R_RT" 2> /dev/null
printf '%s %s %s %s %s\n' "$R_BR" "$N" "$TOPE" "$CTXN" "$EX" > "$ST" 2> /dev/null || exit 0
[ -z "$MSG" ] || printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$MSG"
exit 0
