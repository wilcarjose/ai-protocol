#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# end-session.sh — marca esta sesión de Claude Code como terminada.
#
# ◆ QUÉ HACE
#   Escribe ~/.claude/session-close/<CLAUDE_CODE_SESSION_ID> con el pid de la
#   sesión (CLAUDE_PID), la fecha y el motivo. No mata nada: el proceso lo
#   cierra docs/vps/rc-reaper.sh (en el VPS) cuando el turno en curso ha
#   terminado, para no perder la última respuesta. Sin las dos variables, que
#   Claude Code da a cada orden de Bash de la sesión, no hace nada y lo dice.
#
# ◆ USO
#   sh bin/end-session.sh [<motivo>]      (por omisión, «fase terminada»)
#
# ◆ CONTRATO
#   Sale 0 si escribió la marca o si no hay sesión que marcar; nunca falla una
#   skill por esto. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -u
reason=${*:-fase terminada}
if [ -z "${CLAUDE_CODE_SESSION_ID:-}" ] || [ -z "${CLAUDE_PID:-}" ]; then
    gd=$(git rev-parse --git-path phase-runtime 2> /dev/null || true)
    if [ -n "${ANTIGRAVITY_CLI_ALIAS:-}${AGY_ACCOUNT:-}" ] || { [ -n "$gd" ] && [ -f "$gd/agy-last-transcript" ]; }; then
        exit 0
    fi
    echo 'end-session: sin CLAUDE_CODE_SESSION_ID ni CLAUDE_PID (fuera de Claude Code): no marco nada.'
    exit 0
fi
case $CLAUDE_CODE_SESSION_ID in *[!A-Za-z0-9_-]*) echo 'end-session: id de sesión raro: no marco nada.'; exit 0 ;; esac
dir=${HOME:-/tmp}/.claude/session-close
mkdir -p "$dir" || { echo "end-session: no pude crear $dir"; exit 0; }
printf '%s\n%s\n%s\n' "$CLAUDE_PID" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$reason" > "$dir/$CLAUDE_CODE_SESSION_ID" \
    || { echo 'end-session: no pude escribir la marca'; exit 0; }
echo "✓ end-session: sesión marcada ($reason). Se cerrará sola en unos minutos; la siguiente es una sesión nueva."
exit 0
