#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# signoff.sh — el check «kit» del PR, firmado con la CI del kit corrida aquí.
#
# ◆ QUÉ HACE
#   Lo mismo que core/bin/signoff.sh hace en un proyecto, con la CI del kit:
#   1. Comprueba que se puede: el árbol limpio, también lo no versionado, y
#      HEAD en origin tal cual (git fetch; HEAD es su upstream).
#   2. sh .github/verify.sh: shellcheck, actionlint, tests/structure.sh,
#      tests/run.sh y, si la rama toca scripts, la pasada en Alpine.
#   3. Publica el resultado en ese commit como el status «kit» (gh api
#      …/statuses/<sha>), el nombre del job de .github/workflows/kit.yml, que
#      ya no corre en cada PR: repetía lo que la sesión acababa de pasar.
#   4. Si no puede publicarlo, o si verify.sh no pudo verificar porque falta
#      una herramienta (Docker, para la pasada en Alpine), lanza kit.yml en la
#      CI sobre la rama (gh workflow run kit.yml --ref <rama>), que deja el
#      mismo check. Si tampoco puede, imprime esa orden.
#
#   Los e2e de cada stack (.github/workflows/e2e-<stack>.yml) siguen en el PR:
#   un proyecto de verdad en un runner limpio, que aquí necesitaría red y el
#   toolchain de cada stack.
#
# ◆ USO
#   sh .github/signoff.sh          después de git push -u origin <rama>
#
# ◆ CONTRATO
#   Sale 0 si verify.sh pasa y el check queda publicado, o lanzado en la CI; 1
#   si no se puede empezar o verify.sh falla (y lo publica como failure si
#   puede); 3 si no hay forma de publicarlo ni de lanzar la CI. No cambia
#   ningún archivo ni empuja nada.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

die() { printf '✗ signoff: %s\n' "$1" >&2; exit 1; }

[ $# -eq 0 ] || { echo 'uso: sh .github/signoff.sh' >&2; exit 2; }
cd "$(dirname "$0")/.." || exit 1

# ── 1. Se puede firmar ──────────────────────────────────────────────────────
[ -z "$(git status --porcelain)" ] || die 'el árbol no está limpio: verify vería otra cosa que el commit; commitea o guarda los cambios'
branch=$(git rev-parse --abbrev-ref HEAD)
[ "$branch" != HEAD ] || die 'HEAD no está en una rama'
git rev-parse -q --verify '@{u}' > /dev/null 2>&1 \
    || die "«$branch» no tiene rama en origin: git push -u origin $branch"
git fetch -q origin || die 'no pude traer origin (git fetch)'
sha=$(git rev-parse HEAD)
[ "$sha" = "$(git rev-parse '@{u}')" ] \
    || die "HEAD no es lo que hay en origin: empuja «$branch» antes de firmar"

# ── 2. La CI del kit, aquí ──────────────────────────────────────────────────
start=$(date +%s)
sh .github/verify.sh
rc=$?
secs=$(($(date +%s) - start))
host=$(hostname 2> /dev/null || uname -n)
desc=".github/verify.sh local · $host · $((secs / 60))m$((secs % 60))s"

repo=''
if command -v gh > /dev/null 2>&1; then
    repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2> /dev/null)
fi

# ── 3. El status, en el commit ──────────────────────────────────────────────
if [ "$rc" -ne 2 ]; then
    if [ "$rc" -eq 0 ]; then state=success; else state=failure; fi
    if [ -n "$repo" ] && gh api -X POST "repos/$repo/statuses/$sha" -f state="$state" -f context=kit \
            -f description="$desc" > /dev/null 2>&1; then
        printf '✓ signoff: «kit» %s en %s (%s)\n' "$state" "$(git rev-parse --short HEAD)" "$desc"
        [ "$rc" -eq 0 ] || exit 1
        exit 0
    fi
    [ "$rc" -eq 0 ] || die "verify.sh falla y no pude publicarlo en $sha: arréglalo antes de entregar"
fi

# ── 4. La CI, en su lugar ───────────────────────────────────────────────────
if [ -n "$repo" ] && gh workflow run kit.yml --ref "$branch" > /dev/null 2>&1; then
    printf '⚠ signoff: kit.yml corre en la CI sobre «%s» y, al acabar, publica el status «kit» en su commit.\n  Hasta entonces el PR sigue BLOCKED: no está firmado todavía.\n' "$branch"
    exit 0
fi
printf '⚠ signoff: no pude publicar el check ni lanzar la CI. Desde una máquina con gh:\n' >&2
printf '    gh workflow run kit.yml --ref %s\n' "$branch" >&2
exit 3
