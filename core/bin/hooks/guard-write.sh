#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# guard-write.sh — hook PreToolUse de Edit, Write, MultiEdit y NotebookEdit (.claude/settings.json).
#
# Bloquea (exit 2, con el motivo por stderr para Claude):
#   1. un secreto, en cualquier repo y con ruta absoluta (.env, .env.*, *.pem, *.key, id_rsa*, ~/.ssh/…), salvo
#      .env.example y el .env de testing (sin secretos);
#   2. en una rama phase/<épica>/<fase> o epic/<slug> de /run-epic, un archivo «kit» de .ai/protocol.lock (y el lock mismo);
#   3. en una rama de fase (en run-epic, la fase activa de STATE.md), lo que su «### No tocar» lista entre comillas invertidas.
# Todo lo demás (y cualquier error de entorno) sale 0. Ver lib.sh.
# ─────────────────────────────────────────────────────────────────────────────
# shellcheck disable=SC2034  # LOCKF, PHF y TARGET los lee prot_awk (lib.sh)
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

P=$(json_str file_path)
[ -n "$P" ] || P=$(json_str notebook_path)
[ -n "$P" ] || exit 0

if is_secret "$P"; then
    deny_msg "\`$P\` es un secreto: no lo edites; si hace falta una variable nueva, añádela a \`.env.example\` y dilo en el RESULTADO"
fi

# La ruta absoluta (si es relativa, desde el cwd del payload) y el primer directorio que exista.
CWD=$(json_str cwd)
case $P in /*) ABS=$P ;; *) ABS=${CWD:-.}/$P ;; esac
D=${ABS%/*}
[ -n "$D" ] || D=/
while [ ! -d "$D" ] && [ "$D" != / ] && [ "$D" != . ]; do D=${D%/*}; [ -n "$D" ] || D=/; done
[ -d "$D" ] || exit 0

repo_info "$D" || exit 0
in_work || exit 0
# La ruta normalizada: el directorio que existe resuelto con cd -P (así se van los «..») más lo que falta, relativa
# a la raíz del repo. Fuera del repo, sólo valía la regla de secretos.
REST=${ABS#"$D"}
D=$(cd -P "$D" 2> /dev/null && pwd) || exit 0
FULL=$D$REST
case $FULL in "$R_TOP"/*) ;; *) exit 0 ;; esac
TARGET=${FULL#"$R_TOP"/}

LOCKF=$R_TOP/.ai/protocol.lock
[ -f "$LOCKF" ] || exit 0
phase_file
PHF=$R_PH
HIT=$(prot_awk path) || exit 0
[ -n "$HIT" ] && prot_deny "$HIT"
exit 0
