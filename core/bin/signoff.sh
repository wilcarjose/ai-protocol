#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# signoff.sh — el check «verify» del PR, firmado con el verify local.
#
# ◆ QUÉ HACE
#   1. Comprueba que se puede: el árbol limpio, también lo no versionado
#      (bin/verify.sh lee lo que hay en disco, no lo commiteado), y HEAD en
#      origin tal cual (git fetch; HEAD es su upstream): firma el commit que
#      verá el PR.
#   2. `bash bin/verify.sh` completo; con --fast, `bash bin/verify.sh --fast`
#      (sólo los gates baratos, sin auditoría, tests, E2E ni build). --fast es
#      para lo que no toca el código del proyecto, como el upgrade del
#      protocolo (bin/protocol-upgrade.sh); el cierre de una fase firma sin él.
#   3. Publica el resultado en ese commit como el status «verify» (gh api
#      …/statuses/<sha>): success o failure, con el host y la duración. Es el
#      check que exige el ruleset de main y el nombre del job de
#      .github/workflows/verify.yml, que ya no corre en cada PR: repetía lo que
#      ya había pasado aquí, y cada push de un PR gastaba minutos de la CI.
#   4. Si gh no puede publicarlo (sin gh, sin permiso o el proxy de la nube),
#      lanza esa verificación en la CI (gh workflow run verify.yml --ref
#      <rama>), que al acabar publica el mismo status en ese commit (hasta
#      entonces el PR sigue BLOCKED). Si tampoco puede,
#      imprime esa orden, para lanzarla desde otra máquina.
#
#      Si desde el último verde completo sólo cambiaron documentos, o la
#      baseline de .ai/project/verify.conf dentro de lo que ese verde cumple
#      (bin/verify-seal.sh), bin/verify.sh corre sólo sus gates y el status
#      dice «reutiliza el verde de <sha>».
#
#   Lo corre la entrega de una fase (.claude/skills/phase/cierre.md §Entrega)
#   después del push, y bin/protocol-upgrade.sh (con --fast). Un status no se publica a
#   mano: sólo éste, que antes corre el verify.
#
# ◆ USO
#   sh bin/signoff.sh
#   sh bin/signoff.sh --fast     sólo el verify barato; lo dice en el status
#
# ◆ HERRAMIENTAS
#   git, y gh autenticado con permiso de escribir los statuses del repo.
#
# ◆ CONTRATO
#   Sale 0 si verify pasa y el check queda publicado, o lanzado en la CI; 1 si
#   no se puede empezar o verify falla (y lo publica como failure si puede); 3
#   si verify pasa pero no hay forma de publicarlo. No cambia ningún archivo
#   ni empuja nada.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

die() { printf '✗ signoff: %s\n' "$1" >&2; exit 1; }

FAST=''
case "${1:-}" in
    '') ;;
    --fast) [ $# -eq 1 ] || { echo 'uso: sh bin/signoff.sh [--fast]' >&2; exit 2; }; FAST=--fast ;;
    *) echo 'uso: sh bin/signoff.sh [--fast]' >&2; exit 2 ;;
esac
command -v git > /dev/null 2>&1 || die 'falta git'
ROOT=$(git rev-parse --show-toplevel 2> /dev/null) || die 'no estás en un repo git'
cd "$ROOT" || exit 1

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

# ── 2. El verify ────────────────────────────────────────────────────────────
# El árbol está limpio: si sólo cambiaron documentos (o la baseline, dentro de lo sellado) desde el último verde completo
# (bin/verify-seal.sh), el verify que sigue corre sólo los gates de documentos y el status lo dice.
reuse=$(sh bin/verify-seal.sh scope 2> /dev/null) || reuse=''
start=$(date +%s)
# shellcheck disable=SC2086  # FAST es vacío o --fast
bash bin/verify.sh $FAST
rc=$?
secs=$(($(date +%s) - start))
if [ "$rc" -eq 0 ]; then state=success; else state=failure; fi
host=$(hostname 2> /dev/null || uname -n)
desc="bin/verify.sh${FAST:+ $FAST} local · $host · $((secs / 60))m$((secs % 60))s"
[ -z "$reuse" ] || desc="$desc · reutiliza el verde de ${reuse#docs }"

# ── 3. El status, en el commit ──────────────────────────────────────────────
repo=''
if command -v gh > /dev/null 2>&1; then
    repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2> /dev/null)
fi
if [ -n "$repo" ] && gh api -X POST "repos/$repo/statuses/$sha" -f state="$state" -f context=verify \
        -f description="$desc" > /dev/null 2>&1; then
    printf '✓ signoff: «verify» %s en %s (%s)\n' "$state" "$(git rev-parse --short HEAD)" "$desc"
    [ "$rc" -eq 0 ] || exit 1
    exit 0
fi

# ── 4. Sin status: la CI ────────────────────────────────────────────────────
[ "$rc" -eq 0 ] || die "verify falla y no pude publicarlo en $sha: arréglalo antes de entregar"
if [ -n "$repo" ] && gh workflow run verify.yml --ref "$branch" > /dev/null 2>&1; then
    printf '⚠ signoff: no pude publicar el status; verify.yml corre en la CI sobre «%s» y, al acabar, publica el status «verify» en su commit.\n  Hasta entonces el PR sigue BLOCKED: no está firmado todavía.\n' "$branch"
    exit 0
fi
printf '⚠ signoff: verify en verde, pero no pude publicarlo ni lanzar la CI. Desde una máquina con gh:\n' >&2
printf '    gh workflow run verify.yml --ref %s\n' "$branch" >&2
exit 3
