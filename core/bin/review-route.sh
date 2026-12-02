#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# review-route.sh — qué del diff de una fase pide la segunda pasada de /review en Opus.
#
# ◆ QUÉ HACE
#   /review corre el revisor en Sonnet. Sólo si su informe trae un bloqueante en una ruta sensible, o vuelve parcial,
#   se repite en Opus sobre esas rutas (.claude/skills/review/SKILL.md paso 4). Este script dice cuáles son esas rutas,
#   sin juicio: imprime, una por línea, lo que el diff <base>..HEAD toca de dos clases.
#     1. Una ruta que casa con un glob de la sección `## Rutas` de .ai/project/SENSITIVE-ZONES.md (opcional): las
#        viñetas «- `app/Services/Auth/**`», con la ruta líder y las encadenadas con «, », « y », « o » o « e »;
#        `*` y `**` valen cualquier cosa, también «/». Lo que está en un comentario HTML no cuenta.
#     2. «migración destructiva: <archivo>»: una migración (carpeta migrations/) que AÑADE en su `up()` un drop…(,
#        rename…( o ->change(). Lo que está desde `function down(` no cuenta: casi toda migración aditiva lleva
#        un `Schema::dropIfExists` allí.
#   Sin la sección y sin migraciones destructivas no imprime nada: todo se revisa en Sonnet.
#
# ◆ USO
#   sh bin/review-route.sh <base>     <base>: el hash (o rama) donde la fase sale de su rama base
#
# ◆ CONTRATO
#   Sale siempre 0 (sin <base>, sin git o sin la sección imprime nada). Sólo lee. POSIX sh + awk, sin comm.
# ─────────────────────────────────────────────────────────────────────────────
export LC_ALL=C
cd "$(dirname "$0")/.." 2> /dev/null || exit 0
BASE=${1:-}
[ -n "$BASE" ] || exit 0
git rev-parse --verify --quiet "$BASE^{commit}" > /dev/null 2>&1 || exit 0

TMPD=$(mktemp -d 2> /dev/null) || exit 0
trap 'rm -rf "$TMPD"' EXIT
git diff --name-only "$BASE..HEAD" > "$TMPD/files" 2> /dev/null || exit 0
[ -s "$TMPD/files" ] || exit 0

# 1. Los globs de «## Rutas».
ZONES=.ai/project/SENSITIVE-ZONES.md
if [ -f "$ZONES" ]; then
    awk '
        function glob2re(g,   r, i, c) {
            r = "^"
            for (i = 1; i <= length(g); i++) {
                c = substr(g, i, 1)
                if (c == "*") { r = r ".*"; if (substr(g, i + 1, 1) == "*") i++ }
                else if (index(".+?()|{}^$[]\\", c) > 0) r = r "\\" c
                else r = r c
            }
            return r "$"
        }
        FILENAME == ARGV[1] {
            line = $0
            if (cm) { e = index(line, "-->"); if (e == 0) next; line = substr(line, e + 3); cm = 0 }
            while ((s = index(line, "<!--")) > 0) {
                rest = substr(line, s + 4); e = index(rest, "-->")
                if (e > 0) line = substr(line, 1, s - 1) substr(rest, e + 3)
                else { line = substr(line, 1, s - 1); cm = 1; break }
            }
            if (line ~ /^## /) { sec = (line ~ /^## Rutas[ \t]*$/); next }
            if (!sec || line !~ /^[ \t]*[-*][ \t]+`/) next
            sub(/^[ \t]*[-*][ \t]+/, "", line)
            while (substr(line, 1, 1) == "`") {
                line = substr(line, 2); b = index(line, "`"); if (b == 0) break
                tok = substr(line, 1, b - 1); line = substr(line, b + 1)
                if (tok !~ /[ \t]/ && tok != "") re[++n] = glob2re(tok)
                if (match(line, /^(,[ \t]+|[ \t]+[yoe][ \t]+)`/)) line = substr(line, RLENGTH); else break
            }
            next
        }
        n > 0 { for (i = 1; i <= n; i++) if ($0 ~ re[i]) { print; break } }
    ' "$ZONES" "$TMPD/files"
fi

# 2. Las migraciones que añaden algo destructivo en up().
while IFS= read -r f; do
    case $f in */migrations/*|migrations/*) ;; *) continue ;; esac
    git cat-file -e "HEAD:$f" 2> /dev/null || continue
    down=$(git show "HEAD:$f" 2> /dev/null | grep -n 'function down(' | head -n 1 | cut -d: -f1)
    [ -n "$down" ] || down=999999999
    hit=$(git diff -U0 "$BASE..HEAD" -- "$f" 2> /dev/null | awk -v down="$down" '
        /^@@/ { split($3, a, ","); ln = substr(a[1], 2) + 0; next }
        /^\+\+\+/ { next }
        /^\+/ { if (ln < down && $0 ~ /drop[A-Za-z]*\(|rename[A-Za-z]*\(|->change\(\)/) { print "x"; exit } ln++ }')
    [ -z "$hit" ] || printf 'migración destructiva: %s\n' "$f"
done < "$TMPD/files"
exit 0
