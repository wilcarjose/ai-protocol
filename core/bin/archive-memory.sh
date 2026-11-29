#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# archive-memory.sh — la memoria que se lee en frío, a dieta.
#
# ◆ QUÉ HACE
#   Mueve, enteros y sin reescribirlos, a .ai/archive/ los textos que ya no se
#   leen al arrancar una fase, y deja en su sitio un índice o una fila:
#     · .ai/DOMAIN.md §Decisiones tomadas: las de una épica CERRADA, a
#       .ai/archive/DOMAIN.md; en DOMAIN.md queda una línea por decisión en
#       §Decisiones archivadas (índice). La épica sale del título («fase
#       NN/FF», «épica NN», `NN-slug` o «(NN-slug/FF)») o de la primera línea
#       del texto, si empieza por «Épica `NN-slug`» o «La épica `NN-slug`»; un
#       slug cuenta sólo si es el de una carpeta de .ai/epics/ (el de un repo
#       hermano, no). Si nombra varias épicas, se archiva cuando todas están
#       CERRADA. Las «**Reemplazada por:**» y las filas «respondida» de
#       §Decisiones pendientes se archivan igual, sin índice. Las de una épica
#       abierta y las transversales (sólo «sesión de planificación») se quedan.
#     · .ai/DOMAIN.md §Contrato con el otro repositorio: su texto, a
#       .ai/project/CONTRACT.md (que se lee cuando la fase toca el contrato).
#     · .ai/STATE.md §Mapa de fases: una épica CERRADA queda en una fila («|
#       épica | fases | CERRADA | fecha |»); sus filas por fase, a
#       .ai/archive/STATE.md.
#     · .ai/BACKLOG.md: las filas cerradas o descartadas, a .ai/archive/BACKLOG.md.
#   Es idempotente: sin nada que mover, no toca ningún archivo. Archivar es
#   mecánico, no se le pide a la IA: lo lanzan bin/protocol-upgrade.sh y el
#   cierre de épica (.claude/skills/phase/cierre.md §Archivo de la memoria).
#
# ◆ USO
#   sh bin/archive-memory.sh            archiva y dice qué movió
#   sh bin/archive-memory.sh --check    no cambia nada; lista lo que queda por
#                                       archivar de épicas cerradas y sale 1
#                                       si hay algo (lo usa bin/check-docs.sh)
#
# ◆ CONTRATO
#   POSIX sh + awk, sin dependencias. Corre desde la raíz del proyecto.
# ─────────────────────────────────────────────────────────────────────────────
export LC_ALL=C
set -u
cd "$(dirname "$0")/.." || exit 1
CHECK=0
[ "${1:-}" = --check ] && CHECK=1
AI=.ai
[ -f "$AI/DOMAIN.md" ] && [ -f "$AI/STATE.md" ] || { echo 'archive-memory: no hay .ai/DOMAIN.md ni .ai/STATE.md'; exit 0; }
TMPD=$(mktemp -d) || exit 1
trap 'rm -rf "$TMPD"' EXIT INT TERM
CHANGED=''

# Épicas CERRADA: «NN-slug», una por línea (una sola consulta, no un proceso por épica).
# shellcheck disable=SC2046  # una ruta por palabra: las épicas no llevan espacios
{ grep -H -m 1 '\*\*Estado:\*\*' /dev/null $(ls "$AI"/epics/*/epic-plan.md 2> /dev/null) 2> /dev/null || true; } \
    | awk -F: '$0 ~ /\*\*Estado:\*\* *CERRADA *$/ { n = split($1, p, "/"); print p[n - 1] }' > "$TMPD/closed"
CLOSED=$(tr '\n' ' ' < "$TMPD/closed")
# Todas las épicas, cerradas o no: un `NN-slug` que no es una de ellas es de otro repo.
ALL=''
for e in "$AI"/epics/*/; do [ -d "$e" ] && { e=${e%/}; ALL="$ALL ${e##*/}"; }; done

# apply <destino> <origen>: sustituye el archivo si cambió.
apply() {
    cmp -s "$2" "$1" && return 0
    cp "$2" "$1" && CHANGED="$CHANGED $1"
}


# ins <archivo> <sección> <texto|tabla> <contenido> <antes> <cabecera>: pone el contenido bajo «## <sección>» (en una
# tabla, tras su separación) y quita «Ninguna todavía.». Sin la sección, la crea antes de «## <antes>» o al final.
# Deja el resultado en $TMPD/ins.
ins() {
    have=0; grep -q "^## $2\$" "$1" && have=1
    awk -v h="## $2" -v mode="$3" -v cf="$4" -v before="## $5" -v have="$have" -v th="${6:-}" '
        function body(   l) { while ((getline l < cf) > 0) print l; close(cf) }
        function hdr(   s) { if (th != "") { s = th; gsub(/[^|]/, "-", s); print th; print s } }
        $0 == before && !have && !done { print h; print ""; if (mode == "tabla") hdr(); body(); print ""; done = 1 }
        $0 == h && have { print; f = 1; if (mode == "texto") { print ""; body(); done = 1 }; next }
        f && /^## / { f = 0 }
        f && mode == "tabla" && !done && /^\|[-| :]+\|[ \t]*$/ { print; body(); done = 1; next }
        f && /^Ninguna todavía\.$/ { next }
        { print }
        END { if (!done) { print ""; print h; print ""; if (mode == "texto") body(); else { hdr(); body() } } }
    ' "$1" > "$TMPD/ins"
}

# ── DOMAIN.md: el contrato, a CONTRACT.md ───────────────────────────────────
: > "$TMPD/contract"
awk -v cf="$TMPD/contract" '
    function endsec(   i, k, first, real) {
        hold = 0; k = 0
        for (i = 1; i <= n; i++) if (!Cm[i] && H[i] ~ /[^ \t]/) { k++; if (k == 1) first = H[i] }
        real = (k > 0 && !(k == 1 && (first ~ /^(Nada todavía|No aplica)\.?$/ || first ~ /^Movido a /)))
        if (!real) { print head; for (i = 1; i <= n; i++) print H[i]; return }
        print head; print ""
        print "Movido a `.ai/project/CONTRACT.md §Contrato con el otro repositorio`: se lee cuando la fase toca el contrato."
        print ""
        for (i = 1; i <= n; i++) if (!Cm[i]) { if (H[i] ~ /[^ \t]/ || started) { print H[i] > cf; started = 1 } }
    }
    {
        iscom = incom || index($0, "<!--")
        if (!incom && index($0, "<!--") && !index($0, "-->")) incom = 1
        else if (incom && index($0, "-->")) incom = 0
        if (!iscom && $0 ~ /^## /) {
            if (hold) endsec()
            if (substr($0, 4) == "Contrato con el otro repositorio") { hold = 1; head = $0; n = 0; next }
        }
        if (hold) { H[++n] = $0; Cm[n] = iscom; next }
        print
    }
    END { if (hold) endsec() }
' "$AI/DOMAIN.md" > "$TMPD/domain-a"

# ── DOMAIN.md: las decisiones de épicas cerradas, las reemplazadas y las respondidas ──
NNS=$(sed 's/-.*//' "$TMPD/closed" | tr '\n' ' ')
: > "$TMPD/dom-closed"; : > "$TMPD/dom-repl"; : > "$TMPD/dom-resp"
awk -v nns=" $NNS" -v alls="$ALL " -v dir="$TMPD" '
    # E[NN]: las épicas que nombra la decisión. Un slug cuenta si es el de una carpeta de .ai/epics/.
    function slug(s) { if (index(alls, " " s " ")) E[substr(s, 1, 2)] = 1 }
    function slugs(s,   r) {
        r = s; while (match(r, /`[0-9][0-9]-[a-z0-9-]+`/)) { slug(substr(r, RSTART + 1, RLENGTH - 2)); r = substr(r, RSTART + RLENGTH) }
        r = s; while (match(r, /\([0-9][0-9]-[a-z0-9-]+\//)) { slug(substr(r, RSTART + 1, RLENGTH - 2)); r = substr(r, RSTART + RLENGTH) }
    }
    function flush(   i, k, t, fl, closed, repl, out) {
        if (n == 0) return
        repl = 0; for (i = 1; i <= n; i++) if (index(B[i], "**Reemplazada por:**")) repl = 1
        split("", E)
        if (match(B[1], /(ase|pica) [0-9]+/)) { t = substr(B[1], RSTART, RLENGTH); sub(/^[a-z]+ /, "", t); E[sprintf("%02d", t + 0)] = 1 }
        slugs(B[1])
        # La primera línea con texto: «Épica `NN-slug`…» o «La épica `NN-slug`…». Más adelante en la frase no cuenta.
        fl = ""; for (i = 2; i <= n; i++) if (B[i] ~ /[^ \t]/) { fl = B[i]; break }
        sub(/^La /, "", fl)
        if (substr(fl, 1, 8) == "Épica `" || substr(fl, 1, 8) == "épica `") {
            t = substr(fl, 9); k = index(t, "`"); if (k > 1) slug(substr(t, 1, k - 1))
        }
        closed = 0; for (k in E) { closed = 1; break }
        for (k in E) if (!index(nns, " " k " ")) closed = 0
        out = ""
        if (repl) out = dir "/dom-repl"
        else if (closed) { out = dir "/dom-closed"; idx = idx "- " substr(B[1], 5) "\n" }
        for (i = 1; i <= n; i++) if (out == "") print B[i]; else print B[i] > out
        n = 0
    }
    function emit_index() {
        if (done_idx || idx == "") return
        print "## Decisiones archivadas (índice)"; print ""
        print "<!-- Una línea por decisión de una épica cerrada. El texto entero está en .ai/archive/DOMAIN.md, bajo el mismo"
        print "     título; lo mueve bin/archive-memory.sh y bin/check-docs.sh exige que esté allí. -->"
        print ""
        printf "%s%s\n", idx, oldidx
        done_idx = 1
    }
    {
        iscom = incom || index($0, "<!--")
        if (!incom && index($0, "<!--") && !index($0, "-->")) incom = 1
        else if (incom && index($0, "-->")) incom = 0
        if (!iscom && $0 ~ /^## /) {
            flush(); sec = substr($0, 4); skip = 0
            if (sec == "Decisiones pendientes") emit_index()
            if (sec == "Decisiones archivadas (índice)") { skip = 1; next }
            print; next
        }
        if (skip) { if (!iscom && $0 ~ /^- /) oldidx = oldidx $0 "\n"; next }
        if (sec == "Decisiones tomadas") {
            if (!iscom && $0 ~ /^### /) { flush(); n = 1; B[1] = $0; next }
            if (n > 0) { B[++n] = $0; next }
        }
        if (sec == "Decisiones pendientes" && $0 ~ /^\| *D[0-9]+ *\|/) {
            m = split($0, f, "|"); st = f[m - 2]; gsub(/[ \t]/, "", st)
            if (st == "respondida") { print > (dir "/dom-resp"); next }
        }
        print
    }
    END { flush(); emit_index() }
' "$TMPD/domain-a" > "$TMPD/domain-b"

# ── STATE.md: las épicas cerradas, a una fila ───────────────────────────────
: > "$TMPD/state-rows"
awk -v closed=" $CLOSED " -v af="$TMPD/state-rows" '
    function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    { L[NR] = $0 }
    END {
        for (i = 1; i <= NR; i++) {
            iscom = incom || index(L[i], "<!--")
            if (!incom && index(L[i], "<!--") && !index(L[i], "-->")) incom = 1
            else if (incom && index(L[i], "-->")) incom = 0
            if (!iscom && L[i] ~ /^## /) sec = substr(L[i], 4)
            if (iscom || sec != "Mapa de fases" || L[i] !~ /^\| /) continue
            split(L[i], f, "|"); e = trim(f[2]); p = trim(f[3]); s = trim(f[4]); d = trim(f[5])
            if (p !~ /^[0-9][0-9][a-z]?$/ || !index(closed, " " e " ")) continue
            R[i] = e; if (s != "HECHA") bad[e] = 1
            phs[e] = phs[e] (phs[e] == "" ? "" : " ") p
            if (d ~ /^[0-9]/ && d > maxd[e]) maxd[e] = d
        }
        for (i = 1; i <= NR; i++) {
            e = R[i]
            if (e != "" && !bad[e]) {
                print L[i] > af
                if (!emitted[e]) { emitted[e] = 1; print "| " e " | " phs[e] " | CERRADA | " (maxd[e] == "" ? "—" : maxd[e]) " |" }
                continue
            }
            print L[i]
        }
    }
' "$AI/STATE.md" > "$TMPD/state"

# ── BACKLOG.md: las filas cerradas o descartadas ────────────────────────────
: > "$TMPD/bk-rows"
if [ -f "$AI/BACKLOG.md" ]; then
    awk -v af="$TMPD/bk-rows" '/^\| *[0-9]+ *\|/ { st = $(NF - 1); sub(/^[ \t]+/, "", st); if (st ~ /^(cerrado|descartado)/) { print > af; next } } { print }' FS='|' "$AI/BACKLOG.md" > "$TMPD/backlog"
else
    cp "$AI/STATE.md" "$TMPD/backlog"
fi

# ── --check: lo que queda por archivar de épicas cerradas ───────────────────
if [ "$CHECK" -eq 1 ]; then
    rc=0
    n=$(grep -c '^### ' "$TMPD/dom-closed")
    [ "$n" -eq 0 ] || { echo "DOMAIN.md §Decisiones tomadas: $n decisión(es) de épicas cerradas (van a .ai/archive/DOMAIN.md, con una línea en el índice)"; rc=1; }
    n=$(awk -F'|' '{ print $2 }' "$TMPD/state-rows" | sort -u | grep -c .)
    [ "$n" -eq 0 ] || { echo "STATE.md §Mapa de fases: $n épica(s) CERRADA con una fila por fase (se queda una; las filas van a .ai/archive/STATE.md)"; rc=1; }
    exit "$rc"
fi

# ── Aplicar ─────────────────────────────────────────────────────────────────
mkdir -p "$AI/archive" "$AI/project"
ARC="$AI/archive"

# skeleton <archivo> <título> <comentario>: el archivo, si falta.
skeleton() { [ -f "$1" ] || printf '# %s\n\n<!-- %s -->\n' "$2" "$3" > "$1"; }

if [ -s "$TMPD/contract" ]; then
    CT="$AI/project/CONTRACT.md"
    [ -f "$CT" ] || printf '# Contrato del proyecto\n' > "$CT"
    if grep -q '^## Contrato con el otro repositorio$' "$CT"; then h='Contrato con el otro repositorio (desde DOMAIN.md)'; else h='Contrato con el otro repositorio'; fi
    { cat "$CT"; printf '\n## %s\n\n' "$h"; cat "$TMPD/contract"; } > "$TMPD/ct" && apply "$CT" "$TMPD/ct"
fi

if [ -s "$TMPD/dom-closed" ] || [ -s "$TMPD/dom-repl" ] || [ -s "$TMPD/dom-resp" ] || [ -s "$TMPD/contract" ]; then
    apply "$AI/DOMAIN.md" "$TMPD/domain-b"
    skeleton "$ARC/DOMAIN.md" 'Decisiones archivadas' 'Lo que ya no es vigente en .ai/DOMAIN.md, entero y sin reescribir. No se lee en frío.'
    if [ -s "$TMPD/dom-closed" ]; then
        ins "$ARC/DOMAIN.md" 'Decisiones de épicas cerradas' texto "$TMPD/dom-closed" 'Decisiones reemplazadas' && apply "$ARC/DOMAIN.md" "$TMPD/ins"
    fi
    if [ -s "$TMPD/dom-repl" ]; then
        ins "$ARC/DOMAIN.md" 'Decisiones reemplazadas' texto "$TMPD/dom-repl" 'Decisiones respondidas' && apply "$ARC/DOMAIN.md" "$TMPD/ins"
    fi
    if [ -s "$TMPD/dom-resp" ]; then
        ins "$ARC/DOMAIN.md" 'Decisiones respondidas' tabla "$TMPD/dom-resp" '' '| # | Decisión | Categoría | Bloquea | Propuesto por | Estado | Respuesta |' && apply "$ARC/DOMAIN.md" "$TMPD/ins"
    fi
fi

if [ -s "$TMPD/state-rows" ]; then
    apply "$AI/STATE.md" "$TMPD/state"
    skeleton "$ARC/STATE.md" 'Mapa de fases archivado' 'Las filas por fase de las épicas CERRADA, enteras. En .ai/STATE.md queda una fila por épica. No se lee en frío.'
    ins "$ARC/STATE.md" 'Mapa de fases archivado' tabla "$TMPD/state-rows" '' '| Épica | Fase | Estado | Cerrada |' && apply "$ARC/STATE.md" "$TMPD/ins"
fi

if [ -s "$TMPD/bk-rows" ]; then
    apply "$AI/BACKLOG.md" "$TMPD/backlog"
    skeleton "$ARC/BACKLOG.md" 'Hallazgos cerrados o descartados' 'Las filas de .ai/BACKLOG.md que ya no están abiertas, enteras. No se lee en frío.'
    awk -v cf="$TMPD/bk-rows" '{ print } !d && /^\|[-| :]+\|[ \t]*$/ { while ((getline l < cf) > 0) print l; d = 1 }' "$ARC/BACKLOG.md" > "$TMPD/ins"
    if ! grep -q '^|[-| :]*|' "$ARC/BACKLOG.md"; then
        { cat "$ARC/BACKLOG.md"; printf '\n'; grep -m 1 '^| *# *|' "$AI/BACKLOG.md"; grep -m 1 '^|[-| :]*|' "$AI/BACKLOG.md"; cat "$TMPD/bk-rows"; } > "$TMPD/ins"
    fi
    apply "$ARC/BACKLOG.md" "$TMPD/ins"
fi

if [ -z "$CHANGED" ]; then echo 'archive-memory: nada que archivar'; else echo "archive-memory: archivado en$CHANGED"; fi
exit 0
