#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# budget-tracker.sh — hook PostToolUse (y PreInvocation --emit en Antigravity).
#
# Cuenta las llamadas a herramientas de la sesión principal en una rama phase/<épica>/<fase> o epic/<slug> de /run-epic
# (el contador es de la sesión: archivo budget-<sesión>) y avisa (sin bloquear) al 75 % del tope y al tope: 150 llamadas,
# 80 si la fase es «> **Modo:** ligero». También avisa si el contexto pasa del umbral calibrado por harness: 185000 tokens
# en Claude Code (BUDGET_MAX_CONTEXT) o 160000 en Antigravity (AGY_BUDGET_MAX_CONTEXT), mirado cada 5 llamadas.
# El estado vive en .git/phase-runtime/ de cada worktree: no ensucia git status.
# Con --emit (PreInvocation en Antigravity): fast-path sin git/forks que inyecta un aviso pendiente una sola vez.
# Fail-open: cualquier error sale 0 sin bloquear.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

if [ "${1:-}" = --emit ]; then
    # Fast extraction sin awk para PreInvocation (corre antes de cada llamada al modelo)
    _fast_str() {
        case $HOOK_IN in
            *"\"$1\""*)
                _fs=${HOOK_IN#*\""$1"\"}
                _fs=${_fs#*:}
                _fs=${_fs#*\"}
                _fs=${_fs%%\"*}
                case $_fs in *\\*) return 1 ;; esac
                printf '%s' "$_fs"
                return 0 ;;
        esac
        return 1
    }
    CWD=$(_fast_str cwd) || CWD=$(hook_cwd)
    fast_repo_info "${CWD:-}" || { printf '{}\n'; exit 0; }
    SID=$(_fast_str conversationId) || SID=$(hook_sid)
    [ -n "$SID" ] || { printf '{}\n'; exit 0; }
    case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac
    MF=$R_RT/agy-msg-$SID
    [ -f "$MF" ] || { printf '{}\n'; exit 0; }
    MSG=$(cat "$MF" 2> /dev/null || true)
    rm -f "$MF" 2> /dev/null
    [ -n "$MSG" ] || { printf '{}\n'; exit 0; }
    inject_msg "$MSG"
fi

if [ "$HOOK_HARNESS" = agy ]; then
    case $(hook_tool) in update_focus|update_steps|manage_task|manage_subagents) printf '{}\n'; exit 0 ;; esac
fi

# Los subagentes tienen su propio maxTurns y su propio contexto: no cuentan. Salvo el ejecutor de run-epic (phase-runner,
# con o sin espacio de nombres), de quien sólo se cierra el t0 de sus scripts y commits (perf_close_t0), sin contar ni medir.
RUNNER=0
if [ "$HOOK_HARNESS" != agy ] && [ -n "$(json_str agent_id)" ]; then
    case $(json_str agent_type) in phase-runner|*:phase-runner|*/phase-runner) RUNNER=1 ;; *) exit 0 ;; esac
fi
CWD=$(hook_cwd)
fast_repo_info "${CWD:-}" || repo_info "${CWD:-.}" || { [ "$HOOK_HARNESS" = agy ] && printf '{}\n'; exit 0; }

SID=$(hook_sid)
[ -n "$SID" ] || SID=nosesion
case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac
if [ "$HOOK_HARNESS" = agy ]; then
    TP=$(hook_tp)
    agy_session_role "$TP" "$SID"
    agy_save_transcript "$TP" "$SID"
    case $AGY_ROLE in
        sub:phase-runner) RUNNER=1 ;;
        sub:*) printf '{}\n'; exit 0 ;;
    esac
fi

# Sólo las ramas de trabajo cuentan presupuesto de herramientas/contexto, pero el aviso preventivo de cuota de cuenta
# (5h / 7d, alimentado por statusLine vía bin/resume-state.sh quota-update) aplica en cualquier rama, incluida planificación.
QMSG=''
QF=''
if [ -f "$R_RT/quota-state" ]; then
    QF="$R_RT/quota-state"
elif [ -f "${CLAUDE_QUOTA_STATE:-${HOME:-/tmp}/.claude/ai-protocol-quota}" ]; then
    QF="${CLAUDE_QUOTA_STATE:-${HOME:-/tmp}/.claude/ai-protocol-quota}"
fi
if [ -n "$QF" ]; then
    QTS=0; Q5=-1; QR5=0; Q7=-1; QR7=0
    read -r QTS Q5 QR5 Q7 QR7 < "$QF" 2> /dev/null || true
    case $QTS in ''|*[!0-9]*) QTS=0 ;; esac
    case $Q5 in ''|*[!0-9-]*) Q5=-1 ;; esac
    case $Q7 in ''|*[!0-9-]*) Q7=-1 ;; esac
    NOW=$(date +%s 2> /dev/null || printf '0')
    if [ "$NOW" -gt 0 ] && [ "$QTS" -gt 0 ] && [ $((NOW - QTS)) -le 600 ]; then
        T5=$(cfg_num QUOTA_PAUSE_5H 90)
        T7=$(cfg_num QUOTA_PAUSE_7D 95)
        QHIT=0; QRESET=''
        if [ "$Q5" -ge "$T5" ] 2> /dev/null; then
            QHIT=1
            [ "${QR5:-0}" -gt "$NOW" ] 2> /dev/null && QRESET="en ~$(((QR5 - NOW + 59) / 60))m"
        fi
        if [ "$Q7" -ge "$T7" ] 2> /dev/null; then
            QHIT=1
            if [ -z "$QRESET" ] && [ "${QR7:-0}" -gt "$NOW" ] 2> /dev/null; then
                QRESET="en ~$(((QR7 - NOW + 59) / 60))m"
            fi
        fi
        if [ "$QHIT" -eq 1 ]; then
            QWF="$R_RT/quota-warn-$SID"
            QLAST=0
            [ ! -f "$QWF" ] || read -r QLAST < "$QWF" 2> /dev/null || QLAST=0
            case $QLAST in ''|*[!0-9]*) QLAST=0 ;; esac
            if [ "$QLAST" -eq 0 ] || [ $((NOW - QLAST)) -ge 300 ]; then
                mkdir -p "$R_RT" 2> /dev/null || true
                printf '%s\n' "$NOW" > "$QWF" 2> /dev/null || true
                QDESC=''
                [ "$Q5" -ge 0 ] 2> /dev/null && QDESC="5h: ${Q5}%"
                [ "$Q7" -ge 0 ] 2> /dev/null && QDESC="${QDESC:+$QDESC / }7d: ${Q7}%"
                QMSG="Cuota de sesión casi agotada (${QDESC}${QRESET:+ · reset $QRESET}): termina la unidad atómica en curso, guarda el estado con sh bin/resume-state.sh save (y git push si estás en rama de trabajo) y detente para retomar en sesión nueva con /continue."
            fi
        fi
    fi
fi

# Sólo las ramas de trabajo: main y las demás salen tras emitir un aviso de cuota si lo hubo.
case $R_BR in
    phase/*/*|epic/?*) ;;
    *)
        if [ "$HOOK_HARNESS" = agy ]; then
            [ -z "$QMSG" ] || { mkdir -p "$R_RT" 2> /dev/null; printf '%s\n' "$QMSG" > "$R_RT/agy-msg-$SID" 2> /dev/null || true; }
            printf '{}\n'
        elif [ -n "$QMSG" ]; then
            printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$(json_escape "$QMSG")"
        fi
        exit 0 ;;
esac

# perf_close_t0: cierra el t0 que dejó guard-bash (script o commit) con su evento; usa SID.
perf_close_t0() {
    tool_use_id
    if [ -n "$TID" ] && [ -f "$R_RT/t0-$TID" ]; then
        _k=''; _n=''
        IFS='	' read -r _k _n < "$R_RT/t0-$TID" 2> /dev/null || true
        if [ "$_k" = script ]; then _t0=$(stat -c %Y "$R_RT/t0-$TID" 2> /dev/null) || _t0=''; fi
        rm -f "$R_RT/t0-$TID" 2> /dev/null
        RC=0
        if [ "$HOOK_HARNESS" = agy ]; then
            if [ -n "$(json_str error)" ]; then
                RC=1
            else
                case $HOOK_IN in
                    *'"exitCode":0'*|*'"exitCode": 0'*|*'"exit_code":0'*|*'"exit_code": 0'*) ;;
                    *'"exitCode":'[1-9]*|*'"exitCode": '[1-9]*|*'"exit_code":'[1-9]*|*'"exit_code": '[1-9]*) RC=1 ;;
                    *'"status":"ERROR"'*|*'"status": "ERROR"'*|*'"status":"FAILED"'*|*'"status": "FAILED"'*) RC=1 ;;
                esac
            fi
        else
            case $HOOK_IN in *'"hook_event_name":"PostToolUseFailure"'*|*'"hook_event_name": "PostToolUseFailure"'*) RC=1 ;; esac
        fi
        if [ "$_k" = commit ]; then perf_emit commit "$SID" "$_n" - "$RC"
        elif [ "$_k" = script ]; then
            NOW=$(date +%s 2> /dev/null) || NOW=''
            case $_t0 in ''|*[!0-9]*) _d='?' ;; *) _d=$((NOW - _t0)) ;; esac
            [ -z "$NOW" ] || perf_emit script "$SID" "$_n" "$_d" "$RC"
        fi
    fi
}

if [ "$RUNNER" = 1 ]; then
    in_work && perf_on && perf_close_t0
    [ "$HOOK_HARNESS" = agy ] && printf '{}\n'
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
    in_work || { [ "$HOOK_HARNESS" = agy ] && printf '{}\n'; exit 0; }
    N=0; CTXN=0; EX=0; LTOK=0; PF=''; TOPE=$(cfg_num BUDGET_MAX_TOOLS 150)
    mkdir -p "$R_RT" 2> /dev/null || { [ "$HOOK_HARNESS" = agy ] && printf '{}\n'; exit 0; }
    find "$R_RT" \( -name 'budget-*' -mtime +7 -o -name 't0-*' -mtime +1 -o -name 'agy-msg-*' -mtime +1 -o -name 'agy-transcript-*' -mtime +7 -o -name 'agy-role-*' -mtime +7 -o -name 'quota-warn-*' -mtime +7 -o -name 'perf-*.tsv' -mtime +14 \) -exec rm -f {} + 2> /dev/null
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

# El contexto, cada 5 llamadas: suma de tokens de entrada/caché del último turno en los últimos 128 KB (Claude o Antigravity).
CTXMSG=''
if [ $((N % 5)) -eq 0 ]; then
    TP=$(hook_tp)
    if [ -n "$TP" ] && [ -f "$TP" ]; then
        TOK=$(tail -c 131072 "$TP" 2> /dev/null | awk '
            function num(l, k,   r) { if (match(l, "\"" k "\": *[0-9]+")) { r = substr(l, RSTART, RLENGTH); sub(/^.*: */, "", r); return r + 0 } return 0 }
            index($0, "\"usage\"") > 0 && index($0, "\"input_tokens\"") > 0 { t = num($0, "input_tokens") + num($0, "cache_read_input_tokens") + num($0, "cache_creation_input_tokens") }
            index($0, "\"PLANNER_RESPONSE\"") > 0 && index($0, "\"input_tokens\"") > 0 { t = num($0, "input_tokens") + num($0, "cache_read_tokens") }
            END { print t + 0 }')
        case $TOK in ''|*[!0-9]*) TOK=0 ;; esac
        LTOK=$TOK
        [ "$PF" != 1 ] || perf_emit ctx "$SID" "$TOK" "$N"
        if [ "$HOOK_HARNESS" = agy ]; then CTXMAX=$(cfg_num AGY_BUDGET_MAX_CONTEXT 160000)
        else CTXMAX=$(cfg_num BUDGET_MAX_CONTEXT 185000); fi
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
    case $(hook_tool) in AskUserQuestion|ask_question) perf_emit ask "$SID" ;; esac
    if [ -n "$MSG" ]; then
        if [ -n "$EVB" ]; then perf_emit budget "$SID" "$N/$TOPE" 75; else perf_emit budget "$SID" "$N/$TOPE" tope; fi
    fi
fi

if [ -n "$QMSG" ]; then
    MSG="${MSG:+$MSG }$QMSG"
fi
[ -d "$R_RT" ] || mkdir -p "$R_RT" 2> /dev/null
printf '%s %s %s %s %s %s %s\n' "$R_BR" "$N" "$TOPE" "$CTXN" "$EX" "$LTOK" "$PF" > "$ST" 2> /dev/null || { [ "$HOOK_HARNESS" = agy ] && printf '{}\n'; exit 0; }
if [ "$HOOK_HARNESS" = agy ]; then
    [ -z "$MSG" ] || printf '%s\n' "$MSG" > "$R_RT/agy-msg-$SID" 2> /dev/null || true
    printf '{}\n'
else
    [ -z "$MSG" ] || printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$(json_escape "$MSG")"
fi
exit 0
