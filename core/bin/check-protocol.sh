#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# check-protocol.sh — en una rama de fase, el protocolo sólo cambia en commits
# de ámbito protocol.
#
# ◆ QUÉ COMPRUEBA
#   En una rama phase/<NN-slug>/<FF>, cada commit de <base>..HEAD (sin los
#   merges) que toca un archivo del protocolo lleva ámbito protocol en su
#   primera línea: «chore(protocol): …» (.ai/WORKFLOW.md §Archivos del
#   protocolo). Archivos del protocolo son los que .ai/protocol.lock marca
#   «kit» y el propio lock; lo que marca «project» (la memoria, .ai/project/ y
#   la configuración que el proyecto ajusta) es del proyecto y no se mira.
#   Fuera de una rama de fase, o fuera de un repositorio git, no aplica.
#
# ◆ LOS ÁMBITOS DE COMMIT
#   En cualquier rama, el ámbito de cada commit de <base>..HEAD (sin los merges) tiene que ser un transversal de
#   .ai/RULES.md §Ámbitos de commit, phase-<NN>-<FF> o uno de .ai/project/COMMIT-SCOPES.md. Un ámbito de una
#   feature nueva que no se registró antes de usarlo falla. Los commits sin ámbito no se miran.
#
# ◆ EL E2E EN LA CI
#   Además, y en cualquier rama, avisa (sin fallar) si un workflow de
#   .github/workflows/ que lanza `playwright test` corre en `pull_request` sin
#   el filtro de la etiqueta `e2e` (`labels.*.name`): ese e2e gasta 5-12 min en
#   cada push de cada PR de fase (.ai/rules/tests.md §Tests, en el stack que trae Playwright).
#
# ◆ LA RAMA Y SU BASE
#   La rama es GITHUB_HEAD_REF en la CI de un PR; si no, la actual. La base,
#   por orden: PROTOCOL_BASE; origin/$GITHUB_BASE_REF en la CI de un PR;
#   origin/epic/<NN-slug> o epic/<NN-slug> si existe; origin/main o main. La
#   del remoto va primero porque es la base del PR: en un worktree, la rama
#   local del checkout principal suele ir por detrás. Se compara desde su
#   merge-base con HEAD.
#
# ◆ CÓMO PROVOCAR EL FALLO
#   En una rama phase/01-demo/01, commitea un cambio de CLAUDE.md con el
#   mensaje «docs(x): …»: falla. Con «chore(protocol): …», pasa.
#
# ◆ PORTABILIDAD
#   POSIX sh, como el resto de scripts del kit: corre en busybox (Alpine), con
#   git instalado.
#
# ◆ USO
#   sh bin/check-protocol.sh       (bin/verify.sh lo corre en su gate «protocolo»)
#
# ◆ CONTRATO
#   Sale 0 si no aplica o si todo commit que toca el protocolo es de ámbito
#   protocol y todo ámbito está registrado, y != 0 si no, o si no puede saberlo (sin git, sin lock o sin base).
#   Sólo lee el repo.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

cd "$(dirname "$0")/.." || exit 1
LOCK=.ai/protocol.lock

for wf in .github/workflows/*.yml .github/workflows/*.yaml; do
    [ -f "$wf" ] || continue
    grep -q 'playwright test' "$wf" || continue
    grep -qE '^[[:space:]]*pull_request:?([[:space:]]|$)' "$wf" || continue
    grep -q 'labels\.\*\.name' "$wf" && continue
    echo "protocolo: aviso: $wf lanza «playwright test» en pull_request sin el filtro de la etiqueta e2e; corre en cada push de cada PR (.ai/rules/tests.md §Tests)"
done

command -v git > /dev/null 2>&1 || { echo 'protocolo: falta git, y sin él no puedo ver los commits de la rama'; exit 1; }
if ! err=$(git rev-parse --git-dir 2>&1 > /dev/null); then
    [ -e .git ] || { echo 'protocolo: no aplica fuera de un repositorio git'; exit 0; }
    printf 'protocolo: git no puede leer el repositorio:\n%s\n' "$err"
    exit 1
fi

branch=${GITHUB_HEAD_REF:-}
[ -n "$branch" ] || branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || branch=''
phase=no
erun=no
case "$branch" in phase/*/*) phase=si ;; esac
# Una rama epic/<slug> de /run-epic (la épica declara «> **Ejecución:** run-epic») es una rama de trabajo: se vigila
# como una fase y su base es main (no hay rama base de épica: la rama es ella misma).
case "$branch" in
    epic/?*)
        if [ -f ".ai/epics/${branch#epic/}/epic-plan.md" ] \
           && grep -q '^> \*\*Ejecución:\*\* run-epic' ".ai/epics/${branch#epic/}/epic-plan.md"; then phase=si; erun=si; fi ;;
esac
if [ "$phase" = si ] && [ ! -f "$LOCK" ]; then
    echo "protocolo: falta $LOCK; sin él no sé qué archivos son del kit (lo escribe install.sh)"; exit 1
fi

has_commit() { git rev-parse --verify --quiet "$1^{commit}" > /dev/null 2>&1; }
base=${PROTOCOL_BASE:-}
[ -n "$base" ] || [ -z "${GITHUB_BASE_REF:-}" ] || base=origin/$GITHUB_BASE_REF
if [ -z "$base" ]; then
    epic=
    [ "$phase" = si ] && [ "$erun" = no ] && epic=epic/$(printf '%s' "$branch" | cut -d / -f 2)
    for c in ${epic:+"origin/$epic" "$epic"} origin/main main; do
        if has_commit "$c"; then base=$c; break; fi
    done
fi
if [ -z "$base" ] || ! has_commit "$base"; then
    [ "$phase" = si ] || { echo "protocolo: no aplica sin rama base (${branch:-HEAD suelta})"; exit 0; }
    echo "protocolo: no encuentro la rama base (${base:-ni epic/…, ni main}); dila con PROTOCOL_BASE=<rama>"
    exit 1
fi
from=$(git merge-base "$base" HEAD) || { [ "$phase" = si ] || exit 0; echo "protocolo: $branch no tiene historia en común con $base"; exit 1; }

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT
git log --no-merges --format='%H %s' "$from..HEAD" > "$TMPD/commits"
n=$(grep -c . "$TMPD/commits")
rc=0

# ── El protocolo sólo cambia en commits (protocol), en una rama de fase ──
if [ "$phase" = si ]; then
    { awk '$1 == "file" && $2 == "kit" { print $4 }' "$LOCK"; echo "$LOCK"; } > "$TMPD/protected"
    : > "$TMPD/bad"
    while read -r sha subject; do
        printf '%s\n' "$subject" | grep -qE '^[a-z]+\(protocol\)!?: ' && continue
        git diff-tree --root --no-commit-id --name-only -r "$sha" | grep -xF -f "$TMPD/protected" | while read -r f; do
            printf '  %s «%s» toca %s\n' "$(printf '%s' "$sha" | cut -c 1-7)" "$subject" "$f"
        done >> "$TMPD/bad"
    done < "$TMPD/commits"
    if [ -s "$TMPD/bad" ]; then
        echo "protocolo: $branch cambia archivos del protocolo fuera de un commit (protocol), contra $base:"
        cat "$TMPD/bad"
        echo 'Una fase no los toca (.ai/WORKFLOW.md §Archivos del protocolo): STOP & ASK, y la propuesta a .ai/PROTOCOL.md.'
        rc=1
    else
        echo "protocolo: $n commit(s) de $branch contra $base, ninguno toca el protocolo fuera de un commit (protocol)"
    fi
fi

# ── Todo ámbito de commit está registrado, en cualquier rama ──
# Válidos: los transversales de .ai/RULES.md §Ámbitos de commit, phase-<NN>-<FF> y los de .ai/project/COMMIT-SCOPES.md
# (sus líneas con {{RELLENAR son el ejemplo de la plantilla y no cuentan).
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
if [ -f .ai/RULES.md ]; then
    awk '/^## .*Ámbitos de commit/ { f = 1; next } f && /^## / { exit } f && /^- Del dominio/ { exit } f' .ai/RULES.md \
        | grep -o '`[a-z0-9-]*`' | tr -d '`' > "$TMPD/scopes"
fi
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
if [ -s "$TMPD/scopes" ]; then
    [ ! -f .ai/project/COMMIT-SCOPES.md ] || grep -v '{{RELLENAR' .ai/project/COMMIT-SCOPES.md | grep -o '`[a-z0-9-]*`' | tr -d '`' >> "$TMPD/scopes"
    : > "$TMPD/unknown"
    while read -r sha subject; do
        sc=$(printf '%s\n' "$subject" | sed -n 's/^[a-z]*(\([^)]*\))!\{0,1\}: .*/\1/p')
        [ -n "$sc" ] || continue
        for one in $(printf '%s' "$sc" | tr ',' ' '); do
            printf '%s\n' "$one" | grep -qE '^phase-[0-9]+-[0-9]+[a-z]?$|^epic-[0-9]+$' && continue
            grep -qxF -- "$one" "$TMPD/scopes" || printf '  %s «%s»: «%s» no está registrado\n' "$(printf '%s' "$sha" | cut -c 1-7)" "$subject" "$one"
        done
    done < "$TMPD/commits" >> "$TMPD/unknown"
    if [ -s "$TMPD/unknown" ]; then
        echo "protocolo: ${branch:-HEAD} usa ámbitos de commit sin registrar, contra $base:"
        cat "$TMPD/unknown"
        echo 'Un ámbito del dominio se añade a .ai/project/COMMIT-SCOPES.md antes de usarlo (.ai/RULES.md §Ámbitos de commit).'
        rc=1
    else
        echo "protocolo: los ámbitos de los $n commit(s) de ${branch:-HEAD} están registrados"
    fi
fi
exit "$rc"
