#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify-seal.sh — el sello del último verify en verde (.git/verify-green).
#
# ◆ QUÉ HACE
#   bin/verify.sh completo, al salir en verde, sella el árbol de CÓDIGO (el hash
#   de lo que hay en disco, versionado y no versionado, sin lo ignorado ni las
#   rutas de documentos), la parte estructural de .ai/project/verify.conf y las
#   métricas que obtuvo (MIN_TESTS=2345, MAX_PHPSTAN_IGNORES=12…). Después,
#   bin/verify.sh y bin/signoff.sh comparan lo de ahora con el sello: si sólo
#   cambiaron documentos, o la baseline se movió dentro de lo que el verde
#   sellado ya cumple, los tests y el build ya pasaron sobre ese mismo código y
#   no se repiten.
#
# ◆ USO
#   sh bin/verify-seal.sh write [VAR=n…]  sella lo de ahora, con las métricas
#                                  (sólo MIN_*=n y MAX_*=n; lo demás se ignora)
#   sh bin/verify-seal.sh scope    «docs <sha>» y sale 0 si el sello vale; «full»
#                                  y sale 1 si no (sin sello, de otro formato,
#                                  otro código, otra configuración, un umbral
#                                  que el verde sellado no cumple, sin git)
#   sh bin/verify-seal.sh metrics  las métricas del sello («VAR=n …»)
#   sh bin/verify-seal.sh tree     el hash del árbol de código
#
# ◆ LO QUE CUENTA
#   Documentos, sólo aquí: .ai/, docs/, evidence/, .claude/ y los *.md de la
#   raíz. Cuenta como código docs/contract/ (el contrato y las rutas de
#   referencia), porque un gate lo lee. .ai/project/verify.conf tiene su propio
#   hash: entero salvo las líneas de umbral literal de las métricas selladas
#   («MIN_TESTS=2345»). Un umbral vale si el verde sellado lo cumple: un MIN_*
#   no por encima de lo obtenido y un MAX_* no por debajo. Cualquier otra
#   línea que cambie (el servicio, el contrato, PEST_PARALLEL…) invalida.
#
# ◆ FORMATO
#   Una línea: «v2 <árbol> <sha corto> <hash de verify.conf> [VAR=n…]». Un sello
#   de otro formato (el de antes de core 2.52.0) no vale: el siguiente verify
#   corre todo una vez.
#
# ◆ CONTRATO
#   Ante la duda, «full». Nunca falla a quien lo llama: sin git o sin poder
#   escribir el sello, `write` no hace nada. No cambia ningún archivo versionado.
# ─────────────────────────────────────────────────────────────────────────────
export LC_ALL=C
cd "$(dirname "$0")/.." 2> /dev/null || exit 1
CONF=.ai/project/verify.conf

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
            if (p ~ /^docs\/contract\//) { print; next }
            if (p ~ /^(\.ai|docs|evidence|\.claude)\// || (p !~ /\// && p ~ /\.md$/)) next
            print
        }' | git hash-object --stdin 2> /dev/null
}

# conf_hash <VAR…>: el hash de verify.conf sin las líneas de umbral literal («VAR=123», con un comentario detrás o
# sin él) de esas variables. Lo demás entra entero.
conf_hash() {
    { [ ! -f "$CONF" ] || cat "$CONF"; } | awk -v vars=" $* " '
        {
            l = $0; sub(/^[ \t]*/, "", l); i = index(l, "=")
            if (i > 1 && index(vars, " " substr(l, 1, i - 1) " ") && substr(l, i + 1) ~ /^[0-9]+[ \t]*(#.*)?$/) next
            print
        }' | git hash-object --stdin 2> /dev/null
}

# conf_value <VAR>: el valor de la última asignación literal de VAR en verify.conf; falla si no hay ninguna o si
# alguna no es literal («MIN_TESTS=${X:-5}»).
conf_value() {
    [ -f "$CONF" ] || return 1
    awk -v v="$1" '
        { l = $0; sub(/^[ \t]*/, "", l) }
        index(l, v "=") == 1 {
            r = substr(l, length(v) + 2)
            if (r ~ /^[0-9]+[ \t]*(#.*)?$/) { sub(/[^0-9].*$/, "", r); val = r } else bad = 1
        }
        END { if (bad || val == "") exit 1; print val }' "$CONF"
}

seal=$(git rev-parse --git-path verify-green 2> /dev/null) || seal=''

case "${1:-}" in
    tree) code_tree || exit 1 ;;
    write)
        [ -n "$seal" ] || exit 0
        shift
        pairs=''; vars=''
        for p in "$@"; do
            v=${p%%=*}; n=${p#*=}
            case $v in MIN_?*|MAX_?*) ;; *) continue ;; esac
            case $v$n in *[!A-Z0-9_]*) continue ;; esac
            case $n in ''|*[!0-9]*) continue ;; esac
            pairs="$pairs $v=$n"; vars="$vars $v"
        done
        now=$(code_tree) || exit 0
        # shellcheck disable=SC2086  # una palabra por variable
        conf=$(conf_hash $vars)
        [ -n "$conf" ] || exit 0
        sha=$(git rev-parse --short HEAD 2> /dev/null) || sha=-
        printf 'v2 %s %s %s%s\n' "$now" "${sha:--}" "$conf" "$pairs" > "$seal" 2> /dev/null || true
        ;;
    metrics)
        if [ -n "$seal" ] && [ -f "$seal" ] && read -r ver was sha conf pairs < "$seal" && [ "$ver" = v2 ]; then
            printf '%s\n' "$pairs"
            exit 0
        fi
        exit 1
        ;;
    scope)
        ok=''
        if [ -n "$seal" ] && [ -f "$seal" ] && read -r ver was sha conf pairs < "$seal" && [ "$ver" = v2 ]; then
            now=$(code_tree)
            [ -n "$now" ] && [ "$now" = "$was" ] && ok=1
            vars=''
            for p in $pairs; do vars="$vars ${p%%=*}"; done
            # shellcheck disable=SC2086  # una palabra por variable
            [ -z "$ok" ] || [ "$(conf_hash $vars)" = "$conf" ] || ok=''
            for p in $pairs; do
                [ -n "$ok" ] || break
                v=${p%%=*}; n=${p#*=}
                case $n in ''|*[!0-9]*) ok=''; break ;; esac
                cur=$(conf_value "$v") || { ok=''; break; }
                case $v in
                    MIN_*) [ "$cur" -le "$n" ] || ok='' ;;
                    MAX_*) [ "$cur" -ge "$n" ] || ok='' ;;
                    *) ok='' ;;
                esac
            done
        fi
        if [ -n "$ok" ]; then
            echo "docs $sha"
            exit 0
        fi
        echo full
        exit 1
        ;;
    *) echo 'uso: sh bin/verify-seal.sh write [VAR=n…]|scope|metrics|tree' >&2; exit 2 ;;
esac
