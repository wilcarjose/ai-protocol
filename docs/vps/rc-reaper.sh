#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# rc-reaper.sh — cierra las sesiones de Remote Control que ya terminaron
# (docs/modos.md §VPS, docs/plan-1h.md fase 1).
#
# ◆ QUÉ HACE
#   Cada `claude remote-control` lanza un proceso por sesión abierta desde
#   claude.ai y ese proceso no termina al dejar de usarse. Recorre los hijos de
#   cada servidor y encuentra el transcript de cada uno por el directorio
#   /tmp/claude-<uid>/<proyecto>/<id>/tasks que tiene abierto
#   (~/.claude/projects/<proyecto>/<id>.jsonl).
#   - Con marca de /end-session (~/.claude/session-close/<id>, cuyo primer
#     renglón es el pid de la sesión): la cierra cuando su transcript lleva
#     5 minutos sin escribirse (el turno terminó).
#   - Sin marca: a las 72 h de inactividad; a las 24 h si MemAvailable baja de
#     1 GB (las más viejas primero).
#   - Nunca: una sesión con procesos hijos, una sin transcript (la que el
#     servidor crea al arrancar) ni una con actividad más reciente que el umbral.
#   SIGTERM y, si a los 10 s sigue viva, SIGKILL. Una línea por sesión: proyecto,
#   id, motivo, horas y MB.
#
# ◆ USO
#   sh rc-reaper.sh [--dry-run]       (rc-reaper.timer lo lanza cada 10 minutos)
#
# ◆ AJUSTES (variables de entorno, para las pruebas)
#   RC_PARENTS (pids de los servidores), RC_TMP, RC_HOME, RC_MARK_SECS,
#   RC_IDLE_HOURS, RC_LOWMEM_HOURS, RC_MEMKB (MemAvailable de mentira).
#
# ◆ CONTRATO
#   Sale 0 salvo mal uso (2). Con --dry-run sólo lista. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

DRY=0
case "${1:-}" in
    '') ;;
    --dry-run) DRY=1 ;;
    *) echo 'uso: sh rc-reaper.sh [--dry-run]' >&2; exit 2 ;;
esac

TMP=${RC_TMP:-/tmp/claude-$(id -u)}
HOME_DIR=${RC_HOME:-$HOME/.claude}
MARK_SECS=${RC_MARK_SECS:-300}
IDLE_H=${RC_IDLE_HOURS:-72}
LOW_H=${RC_LOWMEM_HOURS:-24}
MEMKB=${RC_MEMKB:-$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo 2> /dev/null)}
NOW=$(date +%s)

limit_h=$IDLE_H
if [ "${MEMKB:-9999999}" -lt 1048576 ] 2> /dev/null; then limit_h=$LOW_H; fi

parents=${RC_PARENTS:-$(pgrep -u "$(id -u)" -f '^claude remote-control' | tr '\n' ' ')}
list=$(mktemp) || exit 0
trap 'rm -f "$list"' EXIT

# Una línea por candidata: segundos-de-inactividad pid proyecto id motivo MB
for parent in $parents; do
    for pid in $(pgrep -P "$parent"); do
        tasks=''
        for fd in "/proc/$pid"/fd/*; do
            t=$(readlink "$fd" 2> /dev/null) || continue
            case $t in "$TMP"/*/tasks) tasks=$t; break ;; esac
        done
        [ -n "$tasks" ] || continue
        dir=${tasks%/tasks}
        id=${dir##*/}
        proj=${dir%/*}; proj=${proj##*/}
        tr_file=$HOME_DIR/projects/$proj/$id.jsonl
        [ -f "$tr_file" ] || continue
        idle=$((NOW - $(stat -c %Y "$tr_file")))
        [ -z "$(pgrep -P "$pid")" ] || continue
        mark=$HOME_DIR/session-close/$id
        reason=''
        if [ -f "$mark" ] && [ "$(sed -n 1p "$mark")" = "$pid" ]; then
            [ "$idle" -ge "$MARK_SECS" ] && reason=marca
        elif [ "$idle" -ge $((limit_h * 3600)) ]; then
            reason=inactividad
        fi
        [ -n "$reason" ] || continue
        # La memoria residente, de /proc: el ps de busybox (Alpine) no tiene -p.
        mb=$(awk '/^VmRSS:/ { print int($2 / 1024) }' "/proc/$pid/status" 2> /dev/null)
        [ -n "$mb" ] || mb=0
        printf '%s %s %s %s %s %s\n' "$idle" "$pid" "$proj" "$id" "$reason" "$mb" >> "$list"
    done
done

sort -rn "$list" | while read -r idle pid proj id reason mb; do
    printf 'rc-reaper: %s %s %s, %s h inactiva, %s MB%s\n' "$proj" "$id" "$reason" "$((idle / 3600))" "$mb" \
        "$([ "$DRY" = 1 ] && echo ' (dry-run)')"
    [ "$DRY" = 0 ] || continue
    kill -TERM "$pid" 2> /dev/null
    n=0
    while kill -0 "$pid" 2> /dev/null && [ "$n" -lt 10 ]; do sleep 1; n=$((n + 1)); done
    kill -0 "$pid" 2> /dev/null && kill -KILL "$pid" 2> /dev/null
    rm -f "$HOME_DIR/session-close/$id"
done

# Marcas de sesiones que ya no existen, de más de una semana.
[ "$DRY" = 1 ] || find "$HOME_DIR/session-close" -type f -mtime +7 -delete 2> /dev/null
exit 0
