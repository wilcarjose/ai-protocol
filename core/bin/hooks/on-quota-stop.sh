#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# on-quota-stop.sh — hook Stop dual-harness (Google Antigravity y Claude Code).
#
# Red de seguridad determinista (0 tokens) cuando la sesión principal se corta
# por límite de cuota (429 / RESOURCE_EXHAUSTED / rate limit / 5h / semanal) o
# tope duro de ejecución: guarda un snapshot en .git/phase-runtime/resume.md
# llamando a bin/resume-state.sh (sin pisar uno más reciente escrito por la IA).
#
# Fail-open: nunca bloquea el cierre ni devuelve «continue»; siempre sale 0.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

stop_exit() {
    [ "$HOOK_HARNESS" != agy ] || printf '{}\n'
    exit 0
}

# Subagentes en Claude Code: ignorar (no pisan el resume.md de la sesión principal).
if [ "$HOOK_HARNESS" != agy ] && [ -n "$(json_str agent_id)" ]; then
    stop_exit
fi

CWD=$(hook_cwd)
fast_repo_info "${CWD:-}" || repo_info "${CWD:-.}" || stop_exit

SID=$(hook_sid)
[ -n "$SID" ] || SID=nosesion
case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac

TP=$(hook_tp)
if [ "$HOOK_HARNESS" = agy ]; then
    agy_session_role "$TP" "$SID"
    agy_save_transcript "$TP" "$SID"
    case $AGY_ROLE in sub:*) stop_exit ;; esac
fi

# Leer caché de cuota de Claude Code si existe y es reciente (≤ 15 min).
Q5=0; Q7=0; QR5=0; QR7=0; QFRESH=0
NOW=$(date +%s 2> /dev/null || printf '0')
QF=''
if [ -f "$R_RT/quota-state" ]; then
    QF="$R_RT/quota-state"
elif [ -f "${CLAUDE_QUOTA_STATE:-${HOME:-/tmp}/.claude/ai-protocol-quota}" ]; then
    QF="${CLAUDE_QUOTA_STATE:-${HOME:-/tmp}/.claude/ai-protocol-quota}"
fi
if [ -n "$QF" ] && [ -f "$QF" ]; then
    read -r QTS Q5 QR5 Q7 QR7 < "$QF" 2> /dev/null || true
    case $QTS$Q5$Q7 in ''|*[!0-9-]*) QTS=0; Q5=-1; Q7=-1 ;; esac
    if [ "$NOW" -gt 0 ] && [ "$QTS" -gt 0 ] && [ $((NOW - QTS)) -le 900 ]; then
        QFRESH=1
    fi
fi

# Detectar si el cierre se debe a cuota / rate-limit / tope duro.
REASON=''
ERR=$(json_str error)
[ -n "$ERR" ] || ERR=$(json_str stop_reason)
[ -n "$ERR" ] || ERR=$(json_str reason)
ERR_LC=$(printf '%s' "$ERR" | tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz')

is_quota_err() {
    case $1 in
        *429*|*resource_exhausted*|*quota*|*'rate limit'*|*rate_limit*|*'usage limit'*|*'too many requests'*|*overloaded*|*'limit reached'*|*five_hour*|*seven_day*|*'5-hour'*|*'5 hour'*|*weekly*)
            return 0 ;;
    esac
    return 1
}

if [ "$HOOK_HARNESS" = agy ]; then
    TR=$(json_str terminationReason)
    if is_quota_err "$ERR_LC"; then
        REASON=429_main
    elif [ "$TR" = MAX_TOKEN_BUDGET_EXCEEDED ]; then
        REASON=max_token_budget
    elif [ "$TR" = MAX_INVOCATIONS ]; then
        REASON=max_invocations
    fi
else
    if is_quota_err "$ERR_LC"; then
        REASON=quota_error
    elif [ "$QFRESH" = 1 ]; then
        T5=$(cfg_num QUOTA_PAUSE_5H 90)
        T7=$(cfg_num QUOTA_PAUSE_7D 95)
        if [ "$Q5" -ge "$T5" ] 2> /dev/null; then
            REASON=quota_5h
        elif [ "$Q7" -ge "$T7" ] 2> /dev/null; then
            REASON=quota_7d
        fi
    fi
fi

[ -n "$REASON" ] || stop_exit

# No pisar un resume.md recién guardado por la propia IA (≤ 180 s) ni duplicar
# filas quota ante múltiples 429 encadenados en el mismo HEAD (≤ 60 s).
RF="$R_RT/resume.md"
if [ -f "$RF" ]; then
    SAVED_EP=$(sed -n 's/^- \*\*saved_epoch:\*\* //p' "$RF" | head -n 1)
    case $SAVED_EP in
        ''|*[!0-9]*) ;;
        *)
            if [ "$NOW" -gt 0 ]; then
                if grep -q '^- \*\*source:\*\* agent$' "$RF" 2> /dev/null \
                    && [ $((NOW - SAVED_EP)) -le 180 ]; then
                    stop_exit
                elif grep -q '^- \*\*source:\*\* hook-stop$' "$RF" 2> /dev/null \
                    && [ $((NOW - SAVED_EP)) -le 60 ]; then
                    CUR_HEAD=$(git -C "$R_TOP" rev-parse --short HEAD 2> /dev/null || printf '')
                    SAVED_HEAD=$(sed -n 's/^- \*\*head:\*\* //p' "$RF" | head -n 1)
                    if [ -n "$CUR_HEAD" ] && [ "$CUR_HEAD" = "$SAVED_HEAD" ]; then
                        stop_exit
                    fi
                fi
            fi ;;
    esac
fi

# Deducir workflow y argumentos desde lastUserInput si empieza por una skill del kit.
WF=''; ARGS=''
LUI=$(json_str lastUserInput)
if [ -n "$LUI" ]; then
    _l=$(printf '%s' "$LUI" | sed 's/^[ \t]*//')
    case $_l in
        /run-epic*)    WF=run-epic;    ARGS=$(printf '%s' "${_l#/run-epic}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /fix-epic*)    WF=fix-epic;    ARGS=$(printf '%s' "${_l#/fix-epic}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /plan-epic*)   WF=plan-epic;   ARGS=$(printf '%s' "${_l#/plan-epic}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /plan-phase*)  WF=plan-phase;  ARGS=$(printf '%s' "${_l#/plan-phase}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /phase*)       WF=phase;       ARGS=$(printf '%s' "${_l#/phase}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /review-epic*) WF=review-epic; ARGS=$(printf '%s' "${_l#/review-epic}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /review*)      WF=review;      ARGS=$(printf '%s' "${_l#/review}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
        /test-epic*)   WF=test-epic;   ARGS=$(printf '%s' "${_l#/test-epic}" | sed 's/^[ \t]*//; s/[ \t]*$//') ;;
    esac
    # Truncar args si la persona pegó un párrafo largo detrás de la skill.
    case $ARGS in
        *"$NL"*) ARGS=${ARGS%%"$NL"*} ;;
    esac
    case $ARGS in
        ????????????????????????????????????????????????????????????????????????????????*)
            ARGS=$(printf '%.80s' "$ARGS") ;;
    esac
fi

# Extraer pista de reset del error o de la caché de cuota.
RESET=''
if [ -n "$ERR" ]; then
    RESET=$(printf '%s' "$ERR" | awk '
        match($0, /~?[0-9]+h[ \t]*[0-9]+m/) { print substr($0, RSTART, RLENGTH); exit }
        match($0, /~?[0-9]+m/) { print substr($0, RSTART, RLENGTH); exit }
        match($0, /resets? (in|at) [^,.)\n]+/) { print substr($0, RSTART, RLENGTH); exit }
    ')
fi
if [ -z "$RESET" ] && [ "$QFRESH" = 1 ]; then
    if [ "$REASON" = quota_7d ] && [ "${QR7:-0}" -gt "$NOW" ] 2> /dev/null; then
        RESET="en ~$(((QR7 - NOW + 59) / 60))m (epoch $QR7)"
    elif [ "${QR5:-0}" -gt "$NOW" ] 2> /dev/null; then
        RESET="en ~$(((QR5 - NOW + 59) / 60))m (epoch $QR5)"
    fi
fi

# Truncar mensaje de error para el bloque de notas.
ERR_SHORT=$(printf '%s' "$ERR" | tr '\n\r' '  ')
case $ERR_SHORT in
    ????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????????*)
        ERR_SHORT=$(printf '%.160s…' "$ERR_SHORT") ;;
esac

STEP="Corte automático detectado por hook Stop ($REASON)."
NOTES="Error/estado: ${ERR_SHORT:-límite de cuota alcanzado}."
if [ "$QFRESH" = 1 ]; then
    NOTES="$NOTES Cuota medida: 5h=${Q5}% / 7d=${Q7}%."
fi
NEXT="Ejecutar /continue en una sesión nueva tras restablecerse la cuota; contrastar git status y la cola del transcript si había trabajo sin commitear."

SAVE_TP=${TP:-}
case $SAVE_TP in
    */transcript_full.jsonl)
        [ ! -s "${SAVE_TP%/*}/transcript.jsonl" ] || SAVE_TP=${SAVE_TP%/*}/transcript.jsonl ;;
esac

if [ -f "$R_TOP/bin/resume-state.sh" ]; then
    sh "$R_TOP/bin/resume-state.sh" save \
        --source hook-stop \
        --workflow "$WF" \
        --args "$ARGS" \
        --reason "$REASON" \
        --reset "${RESET:-—}" \
        --step "$STEP" \
        --notes "$NOTES" \
        --next "$NEXT" \
        --transcript "$SAVE_TP" > /dev/null 2>&1 || true
fi

if in_work && perf_on; then
    perf_emit quota "$SID" "$REASON" "${RESET:--}"
fi

stop_exit
