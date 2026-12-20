#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# phase-context.sh — el briefing en frío de una fase, en una sola orden.
#
# ◆ QUÉ HACE
#   Imprime lo que una sesión necesita de la memoria del proyecto para trabajar
#   en una fase, sin leer enteros .ai/DOMAIN.md ni .ai/BACKLOG.md
#   (CLAUDE.md §Orden de lectura):
#     1. la fase: su estado, el mapa de su épica y §Bloqueo activo de STATE.md;
#     2. lo que dejó la fase anterior (bin/handoff.sh);
#     3. .ai/project/README.md, sin §Planificación;
#     4. de DOMAIN.md: qué es el proyecto, el glosario, las reglas vigentes, las
#        decisiones pendientes (⛔ las que bloquean la épica), el texto entero
#        de las decisiones de la épica y un índice de títulos del resto, también
#        de las archivadas. La épica de una decisión sale como en
#        bin/archive-memory.sh: del título o de la primera línea del texto;
#     5. de BACKLOG.md: enteras las filas de la épica (su Destino, o un «NN/FF»
#        suyo en el Estado o el Hallazgo) y una línea por cada otra fila
#        abierta, planificada o diferida, sin el Hallazgo; y el siguiente # y
#        el siguiente D.
#   Sin fase activa (una instalación limpia, o entre épicas) imprime lo mismo
#   sin las partes de la fase.
#
# ◆ USO
#   sh bin/phase-context.sh [--compact] [--out <ruta>] [<NN-slug> [<FF>]]
#                                               la fase del puntero o la pedida
#                                               (--compact omite listas ajenas
#                                               para caber en <10KB; --out guarda
#                                               la salida en <ruta>)
#   sh bin/phase-context.sh --decision <texto>  el texto entero de las decisiones
#                                               cuyo título contiene <texto>, de
#                                               DOMAIN.md y de .ai/archive/
#
# ◆ CONTRATO
#   Sale 0; 1 si la épica no existe o --decision no encuentra nada; 2 si el uso
#   está mal. Sólo lee. POSIX sh + awk.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

usage() { echo 'uso: sh bin/phase-context.sh [--compact] [--out <ruta>] [<NN-slug> [<FF>]] | --decision <texto>' >&2; exit 2; }
ROOT=$(cd "$(dirname "$0")/.." && pwd)
AI=$ROOT/.ai
[ -f "$AI/STATE.md" ] && [ -f "$AI/DOMAIN.md" ] || { echo '✗ phase-context: no hay .ai/STATE.md ni .ai/DOMAIN.md' >&2; exit 1; }
ARC_DOM=$AI/archive/DOMAIN.md; [ -f "$ARC_DOM" ] || ARC_DOM=/dev/null
ARC_BK=$AI/archive/BACKLOG.md; [ -f "$ARC_BK" ] || ARC_BK=/dev/null
BK=$AI/BACKLOG.md; [ -f "$BK" ] || BK=/dev/null

# Comentarios HTML fuera, de una línea o de varias. Se pega delante de cada programa awk que los quita.
# shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
NOCOM='
    function nocom(   s, e, rest) {
        if (incom) { e = index($0, "-->"); if (e == 0) return 0; $0 = substr($0, e + 3); incom = 0 }
        while ((s = index($0, "<!--")) > 0) {
            rest = substr($0, s + 4); e = index(rest, "-->")
            if (e > 0) $0 = substr($0, 1, s - 1) substr(rest, e + 3)
            else { $0 = substr($0, 1, s - 1); incom = 1; break }
        }
        return 1
    }'

# ── --decision: el texto entero, por su título ──────────────────────────────
if [ "${1:-}" = --decision ]; then
    [ $# -eq 2 ] && [ -n "$2" ] || usage
    awk -v q="$2" '
        /^###? / { f = (substr($0, 1, 4) == "### " && index($0, q) > 0); if (f) { n++; print "" } }
        f { print }
        END { exit n ? 0 : 1 }' "$AI/DOMAIN.md" "$ARC_DOM" && exit 0
    printf '✗ phase-context: ninguna decisión de DOMAIN.md ni de .ai/archive/DOMAIN.md tiene «%s» en el título\n' "$2" >&2
    exit 1
fi

COMPACT=0
OUT=''
POS_E=''; POS_FF=''; NPOS=0
while [ $# -gt 0 ]; do
    case $1 in
        --compact) COMPACT=1; shift ;;
        --out) [ $# -ge 2 ] && [ -n "$2" ] || usage; OUT=$2; shift 2 ;;
        -*) usage ;;
        *)
            NPOS=$((NPOS + 1))
            case $NPOS in
                1) POS_E=$1 ;;
                2) POS_FF=$1 ;;
                *) usage ;;
            esac
            shift ;;
    esac
done
if [ -n "$OUT" ]; then
    case $OUT in /*) OUTP=$OUT ;; *) OUTP=$ROOT/$OUT ;; esac
    mkdir -p "$(dirname "$OUTP")" 2> /dev/null || { printf '✗ phase-context: no se pudo crear %s\n' "$(dirname "$OUTP")" >&2; exit 1; }
fi
if [ "$NPOS" -ge 1 ]; then
    E=$POS_E; FF=$POS_FF
    [ -d "$AI/epics/$E" ] || { printf '✗ phase-context: no existe .ai/epics/%s\n' "$E" >&2; exit 1; }
else
    # El puntero: «- **Épica activa:** NN-slug» y «- **Fase activa:** FF», o «—».
    # shellcheck disable=SC2046  # dos palabras: la épica y la fase, o «—»
    set -- $(awk '
        index($0, "- **Épica activa:** ") == 1 { e = substr($0, length("- **Épica activa:** ") + 1) }
        index($0, "- **Fase activa:** ") == 1  { f = substr($0, length("- **Fase activa:** ") + 1) }
        END { gsub(/[ `]/, "", e); gsub(/[ `]/, "", f); print (e == "" ? "—" : e), (f == "" ? "—" : f) }' "$AI/STATE.md")
    E=$1; FF=$2
    [ "$E" = '—' ] && E=''
    [ "$FF" = '—' ] && FF=''
    [ -z "$E" ] || [ -d "$AI/epics/$E" ] || E=''
fi
case "$FF" in ''|[0-9][0-9]|[0-9][0-9][a-z]) ;; *) usage ;; esac
[ -z "$OUT" ] || exec > "$OUTP"
NN=''; [ -z "$E" ] || NN=$(printf '%s' "$E" | cut -c1-2)
ALL=''
for e in "$AI"/epics/*/; do [ -d "$e" ] && { e=${e%/}; ALL="$ALL ${e##*/}"; }; done

# ── 1. La fase ──────────────────────────────────────────────────────────────
if [ -z "$E" ]; then
    # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
    printf '# Contexto en frío — sin fase activa\n\nNinguna fase activa en `.ai/STATE.md`: lo que sigue es la memoria del proyecto.\n'
else
    PH=$AI/epics/$E/phase-$FF.md
    printf '# Contexto en frío — %s%s\n\n## Fase\n\n' "$E" "${FF:+/$FF}"
    if [ -z "$FF" ]; then
        # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
        printf 'Épica `%s` (sin fase).\n' "$E"
    elif [ -f "$PH" ]; then
        awk -v p=".ai/epics/$E/phase-$FF.md" '
            index($0, "> **Estado:** ") == 1 { st = substr($0, length("> **Estado:** ") + 1) }
            index($0, "> **Épica:** ") == 1 { dep = $0; sub(/^.*\*\*Depende de:\*\* */, "", dep) }
            /^## / { exit }
            END { printf "`%s` · Estado: %s · Depende de: %s\n", p, st, (dep == "" ? "—" : dep) }' "$PH"
    else
        # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
        printf '`.ai/epics/%s/phase-%s.md` · (la fase aún no existe)\n' "$E" "$FF"
    fi
fi
# El mapa de la épica, §Bloqueo activo y la fase anterior a FF en el mapa (la última, si FF no está). Una línea
# «PREV <FF>» al final, que se separa de lo demás.
STATE_OUT=$(awk -v e="$E" -v ff="$FF" "$NOCOM"'
    { if (!nocom()) next }
    /^## / { sec = substr($0, 4); next }
    sec == "Mapa de fases" && e != "" && /^\| / {
        split($0, f, "|"); x = f[2]; p = f[3]; s = f[4]; gsub(/[ \t`]/, "", x); gsub(/^[ \t]+|[ \t]+$/, "", p); gsub(/^[ \t]+|[ \t]+$/, "", s)
        if (x != e) next
        map = map (map == "" ? "" : " · ") p " " s
        # Una épica CERRADA tiene una sola fila con todas sus fases: «01 02 02b».
        k = split(p, q, " "); for (i = 1; i <= k; i++) if (q[i] == ff) found = 1; else if (!found) prev = q[i]
    }
    sec == "Bloqueo activo" && NF { blk = blk $0 "\n" }
    END {
        if (e != "") printf "Mapa de la épica: %s\n", (map == "" ? "sin filas en .ai/STATE.md" : map)
        if (blk != "") printf "\n### Bloqueo activo (.ai/STATE.md)\n\n%s", blk
        print "PREV " prev
    }' "$AI/STATE.md")
PREV=$(printf '%s\n' "$STATE_OUT" | sed -n 's/^PREV //p')
printf '%s\n' "$STATE_OUT" | sed '/^PREV /d'

# ── 2. Lo que dejó la fase anterior ─────────────────────────────────────────
if [ -n "$E" ] && [ -n "$FF" ]; then
    printf '\n## Lo que dejó la fase anterior\n\n'
    if [ -z "$PREV" ]; then
        echo 'Es la primera fase de la épica.'
    elif ! sh "$ROOT/bin/handoff.sh" "$E" "$PREV" 2> /dev/null; then
        # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
        printf 'La fase %s no lo dejó escrito (sin cerrar): `.ai/epics/%s/phase-%s.md`.\n' "$PREV" "$E" "$PREV"
    fi
fi

# ── 3. El contexto operativo ────────────────────────────────────────────────
if [ -f "$AI/project/README.md" ]; then
    printf '\n## Contexto operativo (.ai/project/README.md, sin §Planificación)\n\n'
    awk "$NOCOM"'
        { if (!nocom()) next }
        /^# / { next }
        /^## / { skip = ($0 == "## Planificación"); if (!skip) { if (started) print ""; print "#" $0; started = 1; blank = 0 }; next }
        skip { next }
        !NF { if (started) blank = 1; next }
        { if (blank) print ""; blank = 0; if (started || NF) { print; started = 1 } }' "$AI/project/README.md"
fi

# ── 4. Las decisiones ───────────────────────────────────────────────────────
printf '\n## Decisiones (.ai/DOMAIN.md: lo decidido no se vuelve a preguntar)\n'
awk -v nn="$NN" -v e="$E" -v ff="$FF" -v alls="$ALL " -v compact="$COMPACT" "$NOCOM"'
    # La épica de una decisión, con la regla de bin/archive-memory.sh: «fase NN/FF» o «épica NN», `NN-slug` o
    # «(NN-slug/FF)» en el título, o «Épica `NN-slug`» / «La épica `NN-slug`» al empezar el texto. Un slug cuenta si
    # es el de una carpeta de .ai/epics/.
    function slug(s) { if (index(alls, " " s " ")) Ep[substr(s, 1, 2)] = 1 }
    function slugs(s,   r) {
        r = s; while (match(r, /`[0-9][0-9]-[a-z0-9-]+`/)) { slug(substr(r, RSTART + 1, RLENGTH - 2)); r = substr(r, RSTART + RLENGTH) }
        r = s; while (match(r, /\([0-9][0-9]-[a-z0-9-]+\//)) { slug(substr(r, RSTART + 1, RLENGTH - 2)); r = substr(r, RSTART + RLENGTH) }
    }
    function flush(   i, k, t, fl, mine) {
        if (n == 0) return
        split("", Ep)
        if (match(B[1], /(ase|pica) [0-9]+/)) { t = substr(B[1], RSTART, RLENGTH); sub(/^[a-z]+ /, "", t); Ep[sprintf("%02d", t + 0)] = 1 }
        slugs(B[1])
        fl = ""; for (i = 2; i <= n; i++) if (B[i] ~ /[^ \t]/) { fl = B[i]; break }
        sub(/^La /, "", fl)
        if (substr(fl, 1, 8) == "Épica `" || substr(fl, 1, 8) == "épica `") { t = substr(fl, 9); k = index(t, "`"); if (k > 1) slug(substr(t, 1, k - 1)) }
        mine = (nn != "" && (nn in Ep))
        if (mine) { for (i = 1; i <= n; i++) full = full B[i] "\n"; nfull++ }
        else idx = idx "- " substr(B[1], 5) "\n"
        n = 0
    }
    function tail(   i, s) { while (nb > 0 && L[nb] !~ /[^ \t]/) nb--; for (i = 1; i <= nb; i++) s = s L[i] "\n"; nb = 0; return s }
    { if (!nocom()) next }
    /^## / {
        flush(); if (keep) intro = intro tail()
        sec = substr($0, 4); keep = (sec == "Qué es el proyecto" || sec == "Glosario" || sec == "Reglas de negocio vigentes")
        if (keep) { L[++nb] = ""; L[++nb] = "#" $0; L[++nb] = "" }
        next
    }
    keep { if (NF || L[nb] != "") L[++nb] = $0; next }
    sec == "Decisiones tomadas" {
        if (/^### /) { flush(); n = 1; B[1] = $0; next }
        if (n > 0) B[++n] = $0
        next
    }
    sec == "Decisiones archivadas (índice)" && /^- / { arch = arch $0 "\n"; narch++; next }
    sec == "Decisiones pendientes" && /^\| *D[0-9]+ *\|/ {
        m = split($0, f, "|"); st = f[m - 2]; gsub(/[ \t]/, "", st)
        if (st != "pendiente") next
        b = f[5]; blocks = (nn != "" && (b ~ ("(^|[^0-9])" nn "([^0-9]|$)")))
        pend = pend (blocks ? "- ⛔ bloquea esta épica: " : "- ") $0 "\n"
        next
    }
    END {
        flush(); if (keep) intro = intro tail()
        printf "%s", intro
        printf "\n### Decisiones pendientes\n\n%s", (pend == "" ? "Ninguna pendiente.\n" : pend)
        if (nn != "") printf "\n### Decisiones de esta épica (enteras)\n\n%s", (nfull ? full : "Ninguna con su número o su slug.\n")
        printf "\n### Índice del resto (el texto: sh bin/phase-context.sh --decision \"<parte del título>\")\n\n"
        printf "%s", (idx == "" ? "Ninguna vigente.\n" : idx)
        if (narch) {
            if (compact == 1) printf "\nArchivadas (.ai/archive/DOMAIN.md): %d (omite --compact para el índice).\n", narch
            else printf "\nArchivadas (.ai/archive/DOMAIN.md), de épicas cerradas:\n\n%s", arch
        }
    }' "$AI/DOMAIN.md"

# ── 5. El backlog ───────────────────────────────────────────────────────────
printf '\n## Backlog (.ai/BACKLOG.md: enteras las filas de la épica; del resto, una línea)\n\n'
awk -v nn="$NN" -v e="$E" -v bk="$BK" -v compact="$COMPACT" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    # Corta en un espacio, nunca a mitad de un carácter UTF-8.
    function cut(s, w,   i) { if (length(s) <= w) return s; s = substr(s, 1, w); i = w; while (i > 0 && substr(s, i, 1) != " ") i--; return (i > 0 ? substr(s, 1, i - 1) : s) "…" }
    /^\| *D[0-9]+ *\|/ { d = $0; sub(/^\| *D/, "", d); d += 0; if (d > maxd) maxd = d; next }
    !/^\| *[0-9]+ *\|/ { next }
    {
        id = $0; sub(/^\| */, "", id); id += 0
        if (id > maxb) maxb = id
        if (FILENAME != bk) next
        r = $0; gsub(/\\\|/, "\001", r); m = split(r, f, "|")
        st = trim(f[m - 1]); if (st ~ /^(cerrado|descartado)/) next
        dest = trim(f[6]); gsub(/`/, "", dest); h = f[7]
        mine = (nn != "" && (dest == nn || dest == e || st ~ ("(^|[^0-9/])" nn "/[0-9][0-9]") \
                || h ~ ("(^|[^0-9/])" nn "/[0-9][0-9]") || index(h, e)))
        if (mine) { full = full $0 "\n"; next }
        # Una diferida se reconoce por su condición; una abierta, por el principio del Hallazgo.
        if (st ~ /^diferido/) { ndif++; dif = dif "- #" id " · " trim(f[4]) " · " trim(f[5]) " · " cut(st, 120) "\n" }
        else { nopen++; open = open "- #" id " · " trim(f[4]) " · " trim(f[5]) " · " st " · " cut(trim(h), 100) "\n" }
    }
    END {
        if (nn != "") printf "### Filas de esta épica\n\n%s\n", (full == "" ? "Ninguna.\n" : full)
        if (compact == 1) {
            printf "Otras filas en .ai/BACKLOG.md: %d abiertas/planificadas y %d diferidas (omite --compact para listarlas).\n", nopen, ndif
        } else {
            printf "### Abiertas o planificadas\n\n%s\n", (open == "" ? "Ninguna.\n" : open)
            printf "### Diferidas (su condición dice cuándo dejan de estarlo)\n\n%s\n", (dif == "" ? "Ninguna.\n" : dif)
        }
        printf "Siguiente #: %d · siguiente D: D%d (contando .ai/archive/).\n", maxb + 1, maxd + 1
    }' "$BK" "$ARC_BK" "$AI/DOMAIN.md" "$ARC_DOM"
