#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# close-phase.sh — el cierre mecánico de una fase: lo derivado, por script.
#
# ◆ QUÉ HACE
#   Con la fase activa (la que señala el puntero de .ai/STATE.md) y el estado con
#   el que se cierra, escribe lo que se puede calcular y deja a la IA lo que pide
#   juicio (el RESULTADO, la revisión, las decisiones y las fricciones):
#     1. archiva la memoria (bin/archive-memory.sh);
#     2. el estado en la cabecera de la fase y en su fila del mapa, con la fecha
#        en «Cerrada» (y «Estado final» y «Fecha» del RESULTADO) (.claude/skills/phase/SKILL.md §Estado de una fase);
#     3. el puntero: la primera fila del mapa sin HECHA, ESPERA_EVIDENCIA ni
#        POSPUESTA;
#     4. las zonas derivadas de STATE.md (§Sincronización post-lectura): los
#        contadores de la cabecera, §Pendientes en otros repos, §Esperando
#        evidencia, §Pospuestas y §Bloqueo activo;
#     5. la línea de «Última actualización» y la de «Últimos movimientos»
#        (arriba, con tope de 10);
#     6. el esqueleto del cuerpo del PR, .ai/epics/<NN-slug>/evidence/<FF>-pr.md,
#        desde .github/pull_request_template.md y el RESULTADO (sólo si no existe).
#   Es idempotente: repetirlo con los mismos datos no cambia nada.
#
# ◆ USO
#   sh bin/close-phase.sh HECHA|ESPERA_EVIDENCIA|BLOQUEADA|VERIFICACION_ROJA [-m "texto de la línea"]
#   sh bin/close-phase.sh --sync    sólo el puntero y las zonas derivadas (sin fase ni estado nuevo)
#   --epic-run                      fase de una épica /run-epic (.claude/skills/run-epic/SKILL.md): no genera el
#                                   <FF>-pr.md; al cerrar la última fase de la épica genera evidence/epic-pr.md
#   CLOSE_DATE=AAAA-MM-DD           fuerza la fecha (por defecto, hoy)
#
#   Va después de escribir el RESULTADO, las casillas y la memoria (cierre.md §Cierre de fase), y antes del último
#   `sh bin/check-docs.sh --strict`. Si la épica se cierra, §Cierre de épica y luego `sh bin/archive-memory.sh`.
#
# ◆ CONTRATO
#   POSIX sh + awk, sin dependencias. Corre desde la raíz del proyecto. Sale 1 si no hay fase activa o el estado no
#   vale; no toca nada si falla antes de escribir.
# ─────────────────────────────────────────────────────────────────────────────
export LC_ALL=C
set -u
cd "$(dirname "$0")/.." || exit 1
AI=.ai
STATE=$AI/STATE.md
DATE=${CLOSE_DATE:-$(date +%F)}
STATUS=''
MSG=''
SYNC=0
ERUN=0
while [ $# -gt 0 ]; do
    case "$1" in
        --sync) SYNC=1 ;;
        --epic-run) ERUN=1 ;;
        -m) shift; MSG=${1:-} ;;
        HECHA | ESPERA_EVIDENCIA | BLOQUEADA | VERIFICACION_ROJA) STATUS=$1 ;;
        *) echo "close-phase: argumento desconocido «$1» (uso: close-phase.sh HECHA|ESPERA_EVIDENCIA|BLOQUEADA|VERIFICACION_ROJA [-m texto] | --sync)"; exit 1 ;;
    esac
    shift
done
[ "$SYNC" -eq 1 ] || [ -n "$STATUS" ] || { echo 'close-phase: falta el estado final (o --sync)'; exit 1; }
[ -f "$STATE" ] || { echo "close-phase: no hay $STATE"; exit 1; }

TMPD=$(mktemp -d) || exit 1
trap 'rm -rf "$TMPD"' EXIT INT TERM

field() { sed -n "s/^- \*\*$1:\*\* *//p" "$STATE" | head -n 1; }
# apply <destino> <origen>: sustituye el archivo si cambió.
apply() { cmp -s "$1" "$2" || { cat "$2" > "$1"; echo "  ✎ $1"; }; }

EPIC=$(field 'Épica activa')
PH=$(field 'Fase activa')
FILE=$(field 'Archivo de la fase' | tr -d '`')

# ── 1 y 2. Estado de la fase y de su fila del mapa ──────────────────────────
if [ "$SYNC" -eq 0 ]; then
    { [ "$EPIC" != '—' ] && [ "$PH" != '—' ] && [ -f "$FILE" ]; } \
        || { echo 'close-phase: el puntero de STATE.md no señala una fase activa'; exit 1; }
    sh bin/archive-memory.sh > "$TMPD/archive.log" 2>&1 || true
    grep -q 'nada que archivar' "$TMPD/archive.log" || { echo '  ✎ memoria archivada (bin/archive-memory.sh)'; }
    sed "s/^> \*\*Estado:\*\* .*/> **Estado:** $STATUS/
        s/^\*\*Estado final:\*\*.*/**Estado final:** $STATUS/
        s/^\*\*Fecha:\*\*.*/**Fecha:** $DATE/" "$FILE" > "$TMPD/phase"
    apply "$FILE" "$TMPD/phase"
    awk -F'|' -v e="$EPIC" -v p="$PH" -v s="$STATUS" -v d="$DATE" '
        /^## Mapa de fases/ { m = 1 } m && /^## / && !/^## Mapa/ { m = 0 }
        m && /^\|/ { ce = $2; cp = $3; gsub(/[ \t`]/, "", ce); gsub(/[ \t`]/, "", cp)
                     if (ce == e && cp == p) { print "| " e " | " p " | " s " | " d " |"; next } }
        { print }' "$STATE" > "$TMPD/state"
    apply "$STATE" "$TMPD/state"
fi

# ── 3. El puntero ───────────────────────────────────────────────────────────
awk -F'|' '
    /^## Mapa de fases/ { m = 1; next } m && /^## / { m = 0 }
    m && /^\|/ { e = $2; p = $3; s = $4; gsub(/[ \t`]/, "", e); gsub(/[ \t`]/, "", p); gsub(/[ \t`]/, "", s)
                 if (p !~ /^[0-9][0-9][a-z]?$/ || s == "CERRADA") next
                 if (s != "HECHA" && s != "ESPERA_EVIDENCIA" && s != "POSPUESTA") { print e, p, s; exit } }' "$STATE" > "$TMPD/next"
if [ -s "$TMPD/next" ]; then
    # shellcheck disable=SC2046  # «épica fase estado»
    set -- $(cat "$TMPD/next")
    N_EPIC=$1
    if [ "$3" = SIN_PLANIFICAR ]; then N_PH='—'; N_FILE='—'
    else N_PH=$2; N_FILE="\`.ai/epics/$1/phase-$2.md\`"; fi
else
    N_EPIC='—'; N_PH='—'; N_FILE='—'
fi
NN_ACT=''
[ "$N_EPIC" = '—' ] || NN_ACT=${N_EPIC%%-*}

# ── 4. Zonas derivadas ──────────────────────────────────────────────────────
# Decisiones pendientes: «id bloquea título».
awk -F'|' -v nn="$NN_ACT" '/^\| *D[0-9]+ *\|/ {
    id = $2; gsub(/[ \t]/, "", id)
    st = $(NF - 2); gsub(/[ \t]/, "", st)
    if (st != "pendiente") next
    blk = 0
    if (nn != "") {
        n = split($(NF - 4), t, "[^0-9a-z/]+")
        for (i = 1; i <= n; i++) if (t[i] == nn || index(t[i], nn "/") == 1) blk = 1
    }
    ti = $3; sub(/^[ \t]+/, "", ti); sub(/[ \t]+$/, "", ti); if (length(ti) > 90) ti = substr(ti, 1, 87) "..."
    print id "\t" blk "\t" ti
}' "$AI/DOMAIN.md" > "$TMPD/dpend"
D_N=$(grep -c . "$TMPD/dpend")
D_M=$(awk -F'\t' '$2 == 1' "$TMPD/dpend" | grep -c .)
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
{
    if [ "$D_M" -gt 0 ]; then awk -F'\t' '$2 == 1 { print "- " $1 " — " $3 }' "$TMPD/dpend"
    elif [ "$N_EPIC" = '—' ]; then printf '**Ninguno.** No hay fase activa: el siguiente paso es planificar la siguiente épica (`/plan-epic`).\n'
    else printf '**Ninguno.**\n'; fi
} > "$TMPD/body-bloqueo"

# Pendientes en otros repos: filas abiertas de BACKLOG con Área = un repo hermano.
REPOS=$(sed -n 's/^> \*\*Repos hermanos:\*\* *//p' "$AI/project/README.md" 2> /dev/null | head -n 1)
case "$REPOS" in *'{{'*) REPOS='' ;; esac
# shellcheck disable=SC2016  # las comillas invertidas son literales
REPOS=$(printf '%s\n' "$REPOS" | grep -oE '`[^`]+`' | tr -d '`' | tr '\n' ' ')
: > "$TMPD/xpend"
for repo in $REPOS; do
    awk -F'|' -v a="$repo" '/^\| *[0-9]+ *\|/ {
        r = $4; gsub(/[ \t`]/, "", r); if (r != a) next
        st = $(NF - 1); sub(/^[ \t]+/, "", st); sub(/[ \t]+$/, "", st); if (st ~ /^(cerrado|descartado)/) next
        id = $2; gsub(/[ \t]/, "", id)
        tx = $7; sub(/^[ \t]+/, "", tx); sub(/[ \t]+$/, "", tx); gsub(/\|/, "/", tx)
        # Si la fila lleva **Cambio:**, es ese texto (hasta el siguiente **Campo:**), no el comienzo del hallazgo.
        if (match(tx, /\*\*Cambio:\*\*/)) {
            tx = substr(tx, RSTART + RLENGTH); sub(/\*\*[A-Za-zñé]+:\*\*.*$/, "", tx)
            sub(/^[ \t]+/, "", tx); sub(/[ \t.;,]+$/, "", tx)
        }
        if (length(tx) > 100) { tx = substr(tx, 1, 99); sub(/[ \t]+[^ \t]*$/, "", tx); tx = tx "…" }
        print id "\t" a "\t" tx "\t" (index($0, "**Despliegue:**") ? "sí" : "no") "\t" st
    }' "$AI/BACKLOG.md" >> "$TMPD/xpend"
done
X_N=$(grep -c . "$TMPD/xpend")
X_M=$(awk -F'\t' '$4 == "sí"' "$TMPD/xpend" | grep -c .)
{
    printf '| BACKLOG | Repo | Qué hay que cambiar | Condiciona el despliegue | Estado |\n|---|---|---|---|---|\n'
    awk -F'\t' '{ print "| #" $1 " | " $2 " | " $3 " | " $4 " | " $5 " |" }' "$TMPD/xpend"
} > "$TMPD/body-pendientes"

# Esperando evidencia y Pospuestas, desde el mapa y el archivo de cada fase.
awk -F'|' '/^## Mapa de fases/ { m = 1; next } m && /^## / { m = 0 }
    m && /^\|/ { e = $2; p = $3; s = $4; gsub(/[ \t`]/, "", e); gsub(/[ \t`]/, "", p); gsub(/[ \t`]/, "", s)
                 if ((s == "ESPERA_EVIDENCIA" || s == "POSPUESTA") && p ~ /^[0-9][0-9][a-z]?$/) print s, e, p }' "$STATE" > "$TMPD/waiting"
: > "$TMPD/body-espera"; : > "$TMPD/body-pospuestas"
while read -r s e p; do
    f=$AI/epics/$e/phase-$p.md
    if [ "$s" = ESPERA_EVIDENCIA ]; then
        falta=$(awk '/^## .*Criterios de éxito/ { f = 1; next } f && /^(## |---)/ { exit }
            f && /^- \[ \]/ { l = $0; sub(/^- \[ \] */, "", l); if (length(l) > 80) { l = substr(l, 1, 79); sub(/[ \t]+[^ \t]*$/, "", l); l = l "…" } printf "%s%s", (n++ ? "; " : ""), l }' "$f" 2> /dev/null)
        printf '%s\n' "- $e/$p — falta: ${falta:-la evidencia de la persona}." >> "$TMPD/body-espera"
    else
        mot=$(sed -n 's/^> \*\*Pospuesta:\*\* *//p' "$f" 2> /dev/null | head -n 1)
        printf '%s\n' "- $e/$p — ${mot:-pospuesta}" >> "$TMPD/body-pospuestas"
    fi
done < "$TMPD/waiting"
[ -s "$TMPD/body-espera" ] || printf '**Ninguna.**\n' > "$TMPD/body-espera"
[ -s "$TMPD/body-pospuestas" ] || printf '**Ninguna.**\n' > "$TMPD/body-pospuestas"

# Última línea de «Últimos movimientos».
if [ "$SYNC" -eq 0 ]; then
    NN=${EPIC%%-*}
    if [ -z "$MSG" ]; then
        MSG=$(sed -n '1s/^# *Fase *[0-9a-z]* *— *//p' "$FILE")
    fi
    MOVE="- $DATE — $NN/$PH $STATUS: $MSG"
else
    MOVE=''
fi


# Reescribe STATE.md: puntero, contadores y el cuerpo de cada sección derivada. Una sección que el proyecto no tiene
# (anterior a ESPERA_EVIDENCIA o a POSPUESTA) se deja como está.
awk -v ne="$N_EPIC" -v np="$N_PH" -v nf="$N_FILE" -v dn="$D_N" -v dm="$D_M" -v xn="$X_N" -v xm="$X_M" \
    -v date="$DATE" -v sync="$SYNC" -v tmp="$TMPD" '
    function emit(f,   l) { while ((getline l < f) > 0) print l; close(f) }
    function body_in() { print ""; emit(body); print ""; st = 4 }
    BEGIN {
        sec["Pendientes en otros repos"] = tmp "/body-pendientes"
        sec["Esperando evidencia"] = tmp "/body-espera"
        sec["Pospuestas"] = tmp "/body-pospuestas"
        sec["Bloqueo activo"] = tmp "/body-bloqueo"
    }
    /^- \*\*Épica activa:\*\*/ { print "- **Épica activa:** " ne; next }
    /^- \*\*Fase activa:\*\*/ { print "- **Fase activa:** " np; next }
    /^- \*\*Archivo de la fase:\*\*/ { print "- **Archivo de la fase:** " nf; next }
    /^- \*\*Decisiones abiertas:\*\*/ { print "- **Decisiones abiertas:** " dn " (" dm " bloquean la épica activa)"; next }
    /^- \*\*Pendientes en otros repos:\*\*/ { print "- **Pendientes en otros repos:** " xn " (" xm " condicionan el despliegue)"; next }
    /^- \*\*Última actualización:\*\*/ { if (sync) print; else print "- **Última actualización:** " date; next }
    /^## / {
        st = 0; h = substr($0, 4)
        print
        if (h in sec) { st = 1; body = sec[h] }
        next
    }
    st == 1 {
        if ($0 ~ /^[ \t]*$/) next
        if ($0 ~ /^<!--/) { print ""; print; if ($0 ~ /-->/) body_in(); else st = 2; next }
        body_in(); next
    }
    st == 2 { print; if ($0 ~ /-->/) body_in(); next }
    st == 4 { next }
    { print }' "$STATE" > "$TMPD/state2"
if [ "$SYNC" -eq 0 ]; then
    # Últimos movimientos: la línea de esta fase arriba (sin repetirla si ya estaba), 10 como mucho.
    awk -v move="$MOVE" -v pref="- [0-9-]+ — $NN/$PH " '
        function flush(   i, n) {
            print ""; print move; n = 1
            for (i = 1; i <= c; i++) if (b[i] !~ "^" pref && n < 10) { print b[i]; n++ }
            print ""
        }
        /^## / { if (st) { flush(); st = 0 } print; if (substr($0, 4) == "Últimos movimientos") { st = 1; c = 0; incom = 0 } next }
        st { if (incom || $0 ~ /^<!--/) { print; incom = ($0 !~ /-->/); next }
             if ($0 ~ /^- /) b[++c] = $0
             next }
        { print }
        END { if (st) flush() }' "$TMPD/state2" > "$TMPD/state3"
    apply "$STATE" "$TMPD/state3"
else
    apply "$STATE" "$TMPD/state2"
fi

# ── 6. El esqueleto del cuerpo del PR ───────────────────────────────────────
# Con --epic-run no hay <FF>-pr.md: sólo el epic-pr.md, y cuando no queda en el mapa otra fase pendiente de la épica.
DOPR=1; PR=$AI/epics/$EPIC/evidence/${PH}-pr.md; FASELBL="\`$EPIC/$PH\` — \`$AI/epics/$EPIC/phase-$PH.md\`"
if [ "$ERUN" -eq 1 ]; then
    DOPR=0
    case $STATUS in HECHA | ESPERA_EVIDENCIA) [ "$N_EPIC" != "$EPIC" ] && DOPR=1 ;; esac
    PR=$AI/epics/$EPIC/evidence/epic-pr.md; FASELBL="\`$EPIC\` — \`$AI/epics/$EPIC/epic-plan.md\` (épica entera, /run-epic)"
fi
if [ "$SYNC" -eq 0 ] && [ "$DOPR" -eq 1 ] && [ -f .github/pull_request_template.md ]; then
    if [ -f "$PR" ]; then
        echo "  = $PR ya existe: no se toca"
    else
        # El texto de una subsección del RESULTADO, sin comentarios ni líneas vacías.
        res() {
            awk -v t="### $1" '
                /^## RESULTADO/ { r = 1; next }
                r && index($0, t) == 1 { f = 1; next }
                f && /^(### |## )/ { exit }
                f { if (c) { if ($0 ~ /-->/) c = 0; next }
                    if ($0 ~ /^<!--/) { if ($0 !~ /-->/) c = 1; next }
                    if ($0 !~ /^[ \t]*$/) print }' "${RF:-$FILE}"
        }
        if [ "$ERUN" -eq 1 ]; then
            # Un resumen por fase: su «Qué se hizo» (3 líneas como mucho).
            : > "$TMPD/que"
            for pf in "$AI/epics/$EPIC"/phase-*.md; do
                [ -f "$pf" ] || continue
                pn=${pf##*/phase-}; pn=${pn%.md}
                printf '**Fase %s**\n' "$pn" >> "$TMPD/que"
                RF=$pf res 'Qué se hizo' | head -n 3 >> "$TMPD/que"
            done
        else
            res 'Qué se hizo' | head -n 12 > "$TMPD/que"
        fi
        [ -s "$TMPD/que" ] || echo '—' > "$TMPD/que"
        res 'Ver en staging' > "$TMPD/stag"
        [ -s "$TMPD/stag" ] || echo '—' > "$TMPD/stag"
        if [ "$ERUN" -eq 1 ]; then
            # Evidencia pendiente de toda la épica: las casillas abiertas de cada fase (la cola puede tener varias).
            : > "$TMPD/pend"
            for pf in "$AI/epics/$EPIC"/phase-*.md; do
                [ -f "$pf" ] || continue
                awk -v p="${pf##*/phase-}" '/^## .*Criterios de éxito/ { f = 1; next } f && /^(## |---)/ { exit } f && /^- \[ \]/ { print "- Fase " substr(p, 1, length(p) - 3) ": " substr($0, 7) }' "$pf" >> "$TMPD/pend"
            done
        elif [ "$STATUS" = ESPERA_EVIDENCIA ]; then
            awk '/^## .*Criterios de éxito/ { f = 1; next } f && /^(## |---)/ { exit } f && /^- \[ \]/' "$FILE" > "$TMPD/pend"
        else
            : > "$TMPD/pend"
        fi
        [ -s "$TMPD/pend" ] || echo '—' > "$TMPD/pend"
        ext=$(sed -n 's/^> \*\*Tarea externa:\*\* *//p' "$FILE" | head -n 1)
        base=$(sed -n 's/^> \*\*Rama base:\*\* *//p' "$AI/epics/$EPIC/epic-plan.md" 2> /dev/null | head -n 1 | tr -d '`')
        mkdir -p "$AI/epics/$EPIC/evidence"
        awk -v fase="$FASELBL" -v ext="${ext:-—}" -v st="$STATUS" -v base="\`${base:-main}\`" \
            -v que="$TMPD/que" -v stag="$TMPD/stag" -v pend="$TMPD/pend" '
            function emit(f,   l) { while ((getline l < f) > 0) print l; close(f) }
            /^## / { sec = substr($0, 4); done = 0 }
            /^- \*\*Fase:\*\*/ { print "- **Fase:** " fase; next }
            /^- \*\*Tarea externa:\*\*/ { print "- **Tarea externa:** " ext; next }
            /^- \*\*Estado al cerrar:\*\*/ { print "- **Estado al cerrar:** " st; next }
            /^- \*\*Base:\*\*/ { print "- **Base:** " base; next }
            /^<!-- Qué cambia/ { emit(que); next }
            sec == "Ver en staging" && !done && /^—$/ { emit(stag); done = 1; next }
            sec == "Evidencia pendiente" && !done && /^—$/ { emit(pend); done = 1; next }
            { print }' .github/pull_request_template.md > "$PR"
        echo "  ✎ $PR (esqueleto: completa «Para el Tech Lead» y «Protocolo»)"
    fi
fi
echo "close-phase: puntero → $N_EPIC · $N_PH · decisiones $D_N/$D_M · otros repos $X_N/$X_M. Ahora: sh bin/check-docs.sh --strict"
