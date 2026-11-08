#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify-seal.sh — el sello del último verify en verde (.git/verify-green).
#
# ◆ QUÉ HACE
#   bin/verify.sh completo, al salir en verde, sella el árbol de CÓDIGO: el hash
#   de lo que hay en disco (versionado y no versionado, sin lo ignorado) sin las
#   rutas de documentos. Después, bin/verify.sh y bin/signoff.sh comparan el
#   árbol de ahora con el del sello: si sólo cambiaron documentos, los tests y el
#   build ya pasaron sobre ese mismo código y no se repiten.
#
# ◆ USO
#   sh bin/verify-seal.sh write    sella el árbol de código de ahora
#   sh bin/verify-seal.sh scope    «docs <sha>» y sale 0 si el sello es válido y
#                                  sólo cambiaron documentos; «full» y sale 1 si
#                                  no (sin sello, otro código, sin git: todo)
#   sh bin/verify-seal.sh tree     el hash del árbol de código
#
# ◆ LAS RUTAS DE DOCUMENTOS
#   Viven sólo aquí: .ai/, docs/, evidence/, .claude/ y los *.md de la raíz.
#   Cuentan como código, porque un gate los lee: .ai/project/verify.conf (la
#   baseline) y docs/contract/ (el contrato y las rutas de referencia).
#
# ◆ CONTRATO
#   Ante la duda, «full». Nunca falla a quien lo llama: sin git o sin poder
#   escribir el sello, `write` no hace nada. No cambia ningún archivo versionado.
# ─────────────────────────────────────────────────────────────────────────────
export LC_ALL=C
cd "$(dirname "$0")/.." 2> /dev/null || exit 1

# code_tree: el hash del árbol de código, o nada si no se puede calcular.
code_tree() {
    git rev-parse --git-dir > /dev/null 2>&1 || return 1
    idx=$(mktemp) || return 1
    cp "$(git rev-parse --git-path index)" "$idx" 2> /dev/null || rm -f "$idx"
    tree=$(GIT_INDEX_FILE=$idx git add -A . > /dev/null 2>&1 && GIT_INDEX_FILE=$idx git write-tree 2> /dev/null)
    rm -f "$idx"
    [ -n "$tree" ] || return 1
    git ls-tree -r "$tree" | awk -F'\t' '
        {
            p = $2
            if (p == ".ai/project/verify.conf" || p ~ /^docs\/contract\//) { print; next }
            if (p ~ /^(\.ai|docs|evidence|\.claude)\// || (p !~ /\// && p ~ /\.md$/)) next
            print
        }' | git hash-object --stdin 2> /dev/null
}

seal=$(git rev-parse --git-path verify-green 2> /dev/null) || seal=''

case "${1:-}" in
    tree) code_tree || exit 1 ;;
    write)
        [ -n "$seal" ] || exit 0
        now=$(code_tree) || exit 0
        printf '%s %s\n' "$now" "$(git rev-parse --short HEAD 2> /dev/null)" > "$seal" 2> /dev/null || true
        ;;
    scope)
        if [ -n "$seal" ] && [ -f "$seal" ]; then
            read -r was sha < "$seal"
            now=$(code_tree)
            if [ -n "$now" ] && [ "$now" = "$was" ]; then
                echo "docs $sha"
                exit 0
            fi
        fi
        echo full
        exit 1
        ;;
    *) echo 'uso: sh bin/verify-seal.sh write|scope|tree' >&2; exit 2 ;;
esac
