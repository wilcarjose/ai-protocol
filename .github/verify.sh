#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify.sh — la CI del kit: lo que tiene que pasar antes de fusionar un PR.
#
# ◆ QUÉ HACE, EN ORDEN
#   1. shellcheck -s sh sobre los scripts y actionlint sobre los workflows del
#      kit y los que instala cada stack (actionlint usa shellcheck para los
#      «run:»).
#   2. sh tests/structure.sh y sh tests/run.sh.
#   3. sh tests/run.sh otra vez en Alpine (busybox, con git), en Docker: los
#      scripts prometen POSIX sh y la imagen habitual de PHP (php:*-alpine) no
#      trae bash. Sólo si la rama toca un script frente a origin/main, o con
#      --alpine: un cambio de documentos o de skills no cambia cómo corren, y
#      la pasada cuesta unos 3 minutos.
#   Es la única descripción de los pasos: la firma local (.github/signoff.sh)
#   y .github/workflows/kit.yml lo llaman a él.
#
# ◆ USO
#   sh .github/verify.sh            la pasada en Alpine, si la rama toca scripts
#   sh .github/verify.sh --alpine   siempre, también en Alpine
#
# ◆ HERRAMIENTAS
#   Las versiones de kit.yml: la 0.11.0 de shellcheck y la 1.7.12 de actionlint
#   (pip install shellcheck-py==0.11.0.1 actionlint-py==1.7.12.25), git, y
#   Docker para la pasada en Alpine.
#
# ◆ CONTRATO
#   Sale 0 si todo pasa; 1 si algo falla; 2 si falta una herramienta: no se
#   pudo verificar, que no es lo mismo que fallar.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C
cd "$(dirname "$0")/.." || exit 1

ALPINE=auto
case "${1:-}" in
    '') ;;
    --alpine) ALPINE=yes ;;
    *) echo 'uso: sh .github/verify.sh [--alpine]' >&2; exit 2 ;;
esac

# Los scripts cuyo cambio pide la pasada en Alpine.
SCRIPTS='^(install\.sh|core/bin/|stacks/[^/]+/bin/|tests/|docs/vps/[^/]+\.sh$|\.github/[^/]+\.sh$)'

for t in shellcheck actionlint git; do
    command -v "$t" > /dev/null 2>&1 || { printf '✗ verify: falta %s (cabecera de .github/verify.sh)\n' "$t" >&2; exit 2; }
done
if [ "$ALPINE" = auto ]; then
    ALPINE=no
    base=$(git merge-base origin/main HEAD 2> /dev/null) \
        && git diff --name-only "$base" HEAD | grep -qE "$SCRIPTS" && ALPINE=yes
fi
if [ "$ALPINE" = yes ] && ! docker info > /dev/null 2>&1; then
    echo '✗ verify: la rama toca scripts y la pasada en Alpine necesita Docker' >&2
    exit 2
fi

FAIL=0
# step <nombre> <orden…>: un paso; si falla, lo dice y sigue con los demás.
step() {
    name=$1; shift
    printf '\n◆ %s\n' "$name"
    "$@" || { printf '✗ %s\n' "$name"; FAIL=1; }
}

# -f gcc: una línea por aviso, sin citar el código. El formato por omisión lo cita, y el shellcheck de la CI se corta en
# la primera línea con «✓» («cannot encode character») y calla los avisos que siguen.
step shellcheck shellcheck -s sh -f gcc install.sh core/bin/*.sh core/bin/hooks/*.sh stacks/*/bin/*.sh tests/*.sh docs/vps/*.sh .github/*.sh
step actionlint actionlint .github/workflows/*.yml stacks/*/.github/workflows/*.yml
step estructura sh tests/structure.sh
step tests sh tests/run.sh
if [ "$ALPINE" = yes ]; then
    step 'tests en Alpine (busybox)' docker run --rm -v "$PWD":/k:ro -w /k alpine:3 \
        sh -c 'apk add --no-cache --quiet git && sh tests/run.sh'
else
    printf '\n▸ tests en Alpine: omitidos, la rama no toca scripts (con --alpine, siempre)\n'
fi

printf '\n'
if [ "$FAIL" -eq 0 ]; then echo '✅ VERDE'; else echo '❌ ROJO'; fi
exit "$FAIL"
