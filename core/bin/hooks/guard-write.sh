#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# guard-write.sh — hook PreToolUse de edición/escritura (y lectura con --read en Antigravity).
#
# Bloquea (Claude: exit 2 + stderr; Antigravity: exit 0 + {"decision":"deny"}):
#   1. un secreto, en cualquier repo y con ruta absoluta (.env, .env.*, *.pem, *.key, id_rsa*, ~/.ssh/…), salvo
#      .env.example y el .env de testing (sin secretos); con --read sólo aplica esta regla (cubre Read deny en Antigravity);
#   2. en Antigravity, editar .claude/settings.json, .agents/hooks.json o (en expo) android/ e ios/;
#   3. en una rama phase/<épica>/<fase> o epic/<slug> de /run-epic, un archivo «kit» de .ai/protocol.lock (y el lock mismo);
#   4. en una rama de fase (en run-epic, la fase activa de STATE.md), lo que su «### No tocar» lista entre comillas invertidas.
# Todo lo demás (y cualquier error de entorno) sale 0. Ver lib.sh.
# ─────────────────────────────────────────────────────────────────────────────
# shellcheck disable=SC2034  # LOCKF, PHF y TARGET los lee prot_awk (lib.sh)
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

READ_ONLY=0
[ "${1:-}" = --read ] && READ_ONLY=1

P=$(hook_path)
[ -n "$P" ] || exit 0

if is_secret "$P"; then
    if [ "$READ_ONLY" = 1 ]; then
        deny_msg "\`$P\` es un secreto: no lo leas; si hace falta una variable nueva, añádela a \`.env.example\`"
    fi
    deny_msg "\`$P\` es un secreto: no lo edites; si hace falta una variable nueva, añádela a \`.env.example\` y dilo en el RESULTADO"
fi
[ "$READ_ONLY" = 0 ] || exit 0

# La ruta absoluta (si es relativa, desde el cwd del payload) y el primer directorio que exista.
CWD=$(hook_cwd)
case $P in /*) ABS=$P ;; *) ABS=${CWD:-.}/$P ;; esac
D=${ABS%/*}
[ -n "$D" ] || D=/
while [ ! -d "$D" ] && [ "$D" != / ] && [ "$D" != . ]; do D=${D%/*}; [ -n "$D" ] || D=/; done
[ -d "$D" ] || exit 0

repo_info "$D" || exit 0
# La ruta normalizada: el directorio que existe resuelto con cd -P (así se van los «..») más lo que falta, relativa
# a la raíz del repo. Fuera del repo, sólo valía la regla de secretos.
REST=${ABS#"$D"}
D=$(cd -P "$D" 2> /dev/null && pwd) || exit 0
FULL=$D$REST
case $FULL in "$R_TOP"/*) ;; *) exit 0 ;; esac
TARGET=${FULL#"$R_TOP"/}

if [ "$HOOK_HARNESS" = agy ]; then
    case $TARGET in
        .claude/settings.json|.agents/hooks.json)
            deny_msg "\`$TARGET\` define los permisos y hooks del kit: no lo modifiques; STOP & ASK" ;;
    esac
    lock_stack
    if [ "$R_STACK" = expo ]; then
        case $TARGET in
            android/*|ios/*)
                deny_msg "\`$TARGET\` es código nativo generado (stack expo): no lo edites a mano" ;;
        esac
    fi
fi

in_work || exit 0

LOCKF=$R_TOP/.ai/protocol.lock
[ -f "$LOCKF" ] || exit 0
phase_file
PHF=$R_PH
HIT=$(prot_awk path) || exit 0
[ -n "$HIT" ] && prot_deny "$HIT"
exit 0
