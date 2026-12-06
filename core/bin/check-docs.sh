#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# check-docs.sh — el guardián de los documentos del protocolo.
#
# ◆ QUÉ COMPRUEBA
#   0. instalación — no queda ningún «{{RELLENAR» en los documentos normativos
#                    ni en la capa del proyecto (.ai/project/).
#   1. puntero     — la cabecera de .ai/STATE.md apunta a la primera fila sin
#                    HECHA, ESPERA_EVIDENCIA ni POSPUESTA del mapa
#                    (.claude/skills/phase/SKILL.md §Estado de una fase); sus
#                    seis claves aparecen una vez y sin notas detrás; sólo la
#                    fase activa está EN_CURSO; las filas de cada épica, en
#                    orden.
#   2. fases       — cada phase-*.md: estado válido e igual al del mapa;
#                    «Contrato HTTP» válido; «Tipo» (si lo lleva: código,
#                    operación o validación externa) y «Modo» (ligero: uno o
#                    dos entregables, sin cambio de contrato ni migraciones);
#                    los campos de cabecera propios del stack que pida la
#                    plantilla; «Plan de commits» con filas;
#                    «Depende de» sólo cita fases anteriores; RESULTADO vacío si
#                    no empezó, relleno si se cerró y con los encabezados de la
#                    plantilla; una HECHA, con todas las casillas de «Criterios
#                    de éxito» marcadas; casillas «[humano]» sólo fuera del tipo
#                    código; una ESPERA_EVIDENCIA con sólo casillas «[humano]»
#                    (operación o validación externa) o «[entorno]» (cualquier
#                    tipo) abiertas; una POSPUESTA,
#                    con «> **Pospuesta:** AAAA-MM-DD — <motivo>» (y sólo ella);
#                    una HECHA o
#                    ESPERA_EVIDENCIA con «Revisión», revisada y sin bloqueantes
#                    abiertos, con sus revisiones numeradas 1, 2, 3… sin
#                    huecos, y una revisión «reducida» sólo si la fase es
#                    ligera, de operación o de validación externa; cada
#                    evidencia que enlaza
#                    (`.ai/epics/<NN-slug>/evidence/…`) existe, y una HECHA
#                    cerrada desde el 2026-10-23 cuya «Verificación» marca
#                    bin/verify.sh enlaza el archivo con su salida. Las secciones se
#                    buscan por su nombre, con o sin número delante
#                    («## 5. Criterios de éxito»). Y, como aviso, una HECHA
#                    cerrada desde CLOSE_FROM (core 2.59.0, o la fecha de
#                    .ai/project/verify.conf) tiene su <FF>-tokens.txt (salvo en
#                    /run-epic) y cada viñeta de «Hallazgos fuera de alcance»
#                    cita su fila (#NN) o dice «descartado».
#   3. épicas      — cada epic-plan: estado válido y coherente con el mapa
#                    (CERRADA = todas HECHA y criterio de cierre marcado); su
#                    tabla «Fases», en orden y con las mismas fases que el
#                    mapa; los ids D<n> que cita existen en DOMAIN.md o en
#                    .ai/archive/DOMAIN.md; «Épica activa» no es una CERRADA si
#                    queda otra abierta.
#   4. referencias — «fase NN/FF», la columna «Bloquea» de DOMAIN.md, la
#                    columna «Fase» del manifiesto y «fase FF» dentro de una
#                    épica existen en la tabla de su epic-plan.
#   5. despliegue  — toda fase HECHA que declara migraciones tiene su fila en
#                    docs/runbooks/release.md (sólo si la plantilla las pide).
#   6. traspaso    — toda fase HECHA con «Contrato HTTP: CAMBIO AUTORIZADO»
#                    tiene una fila para un repo hermano que la cita, en
#                    BACKLOG.md o, si ya se cerró, en .ai/archive/BACKLOG.md;
#                    o «> **Traspaso:** ninguno — <motivo>».
#   7. contadores  — la cabecera de STATE.md, §Bloqueo activo y §Pendientes en
#                    otros repos cuadran con DOMAIN.md y BACKLOG.md, y
#                    §Esperando evidencia y §Pospuestas con el mapa
#                    (.claude/skills/phase/SKILL.md §Sincronización
#                    post-lectura).
#   8. destinos    — todo «Destino» de BACKLOG.md nombra una épica que existe;
#                    y ninguna fila abierta o diferida apunta a una épica
#                    CERRADA desde CLOSE_FROM (aviso).
#   9. stack       — cada paquete de .ai/RULES.md §Stack tiene su versión en
#                    .ai/project/DECISIONS.md §Stack, y cada versión de esa
#                    tabla coincide con composer.json / package.json.
#  10. cross-repo  — ningún archivo cita documentos de un repo hermano.
#  11. rutas       — las rutas citadas en los documentos normativos existen.
#  12. secciones   — toda referencia «archivo.md §Sección» cita la sección por
#                    su nombre, no por su número, y el nombre es el de una
#                    sección que existe (un número no sobrevive a renumerar).
#  13. memoria     — la memoria activa sólo guarda lo vigente
#                    (.claude/skills/phase/cierre.md §Archivo de la memoria):
#                    ni filas cerradas o descartadas en BACKLOG.md, ni filas
#                    «planificado — NN/FF» de una fase que ya está HECHA, ni
#                    decisiones reemplazadas o respondidas en DOMAIN.md, ni
#                    mejoras aplicadas o descartadas en PROTOCOL.md, ni más de
#                    10 líneas en «Últimos movimientos» de STATE.md; ningún
#                    id de BACKLOG.md o DOMAIN.md se repite en .ai/archive/; y,
#                    si PROTOCOL.md tiene la columna «Alcance», cada fila dice
#                    núcleo, stack o proyecto.
#  14. tareas      — toda «Tarea externa» de una fase es una fila de un paquete
#                    de .ai/stages/, y su criterio de aceptación está, literal,
#                    en «Criterios de éxito» de la fase
#                    (.claude/skills/plan-epic/SKILL.md §Desde un paquete de
#                    tareas).
#  15. entorno     — toda fase HECHA con `.env.example` en «Archivos tocados
#                    realmente» dice en «Entorno local» qué cambia la persona
#                    en su `.env` (o «ninguno — <motivo>»). Sólo las fases que
#                    ya tienen ese encabezado: las de antes son historia.
#                    Y toda fase HECHA con «Ver en staging» lo rellena (las
#                    URLs y los pasos, o «—» si el cambio no se ve) con
#                    al menos una URL http(s) completa.
#  16. pospuestas  — ninguna fase pendiente cita en «Depende de» una fase
#                    POSPUESTA de su épica: su Paso A pararía.
#
#   11, 12, 16 y los de cierre de 2 y 8 avisan (los dos primeros sacan rutas y secciones de la prosa),
#   y sólo bloquean con --strict. El resto son comparaciones exactas y bloquean
#   siempre. bin/verify.sh lo ejecuta con --strict.
#
# ◆ CÓMO PROVOCAR CADA FALLO
#   Para probar un cambio en este script: tiene que fallar con el defecto y
#   pasar sin él. Restaura después con `git checkout -- <archivo>`.
#    0. escribe «{{RELLENAR: x}}» en .ai/DOMAIN.md.
#    1. en STATE.md, apunta «Fase activa» a una fase HECHA.
#    2. cambia la cabecera de una fase HECHA a EN_CURSO sin tocar el mapa.
#       Variante: marca `bash bin/verify.sh` en «Verificación» de una HECHA con
#       «Fecha:» 2026-10-23 o posterior, sin enlazar un archivo de evidence/.
#       Variante: pon «Fecha:» 2099-01-01 en una HECHA sin evidence/<FF>-tokens.txt,
#       o escribe «- Algo para más adelante.» en sus «Hallazgos fuera de alcance».
#    3. en un epic-plan CERRADA, desmarca una casilla del criterio de cierre.
#       Variante: en una épica con todo HECHA y marcado, deja «Estado: EN_CURSO».
#    4. escribe «fase 01/99» en .ai/BACKLOG.md.
#    5. pon «Migraciones: autorizadas (users)» en una fase HECHA sin fila en
#       el manifiesto.
#    6. pon «Contrato HTTP: CAMBIO AUTORIZADO» en una fase HECHA, sin fila de
#       BACKLOG ni «Traspaso:».
#    7. sube en uno «Decisiones abiertas» sin tocar DOMAIN.md.
#    8. pon «99» en la columna Destino de una fila de BACKLOG.md.
#       Variante: una fila «abierto» con Destino una épica CERRADA cuyas fases
#       tienen «Fecha:» 2099-01-01.
#    9. cambia una versión de la tabla de .ai/project/DECISIONS.md §Stack.
#   10. escribe «<repo hermano>/docs/x.md» en cualquier .md.
#   11. cita `bin/no-existe.sh` en CLAUDE.md.
#   12. cita `.ai/RULES.md §No existe` en CLAUDE.md, o cita una que existe
#       por su número: `.ai/WORKFLOW.md §3`.
#   13. marca como «cerrado — 01/01» una fila de .ai/BACKLOG.md sin pasarla
#       a .ai/archive/BACKLOG.md, deja una «planificado — 01/02» de una fase
#       HECHA, o pon «todos» en el «Alcance» de una fila de
#       .ai/PROTOCOL.md.
#       Variante: deja en una fila un «Estado» que no es ninguno de los cinco
#       («—», «pendiente»), o «diferido — …» en el Hallazgo con «abierto» en la
#       columna.
#   14. pon «> **Tarea externa:** T9-99» en la cabecera de una fase.
#   15. escribe «.env.example | 2 +-» en «Archivos tocados realmente» de una
#       fase HECHA y deja «Entorno local» vacío; o deja «Ver en staging»
#       de una fase HECHA sin rellenar (sólo su comentario).
#   16. pospón una fase (estado, línea «Pospuesta:», mapa, §Pospuestas y
#       puntero) y deja otra pendiente con «Depende de» sobre ella; o deja el
#       puntero en la pospuesta, o quítale su línea «Pospuesta:».
#
# ◆ PORTABILIDAD
#   POSIX sh y awk/sed/grep sin extensiones GNU: corre igual en el host que en
#   un contenedor Alpine (busybox). Sin «\b» en las regex, que musl no
#   garantiza. LC_ALL=C: los acentos se tratan como bytes y no dependen del
#   locale de quien lo ejecuta.
#
# ◆ CÓMO SE EXTIENDE
#   Un chequeo nuevo sólo entra si nace de un fallo que ya ocurrió (anotado en
#   .ai/PROTOCOL.md). Va como un bloque más con su propio «◆», y se documenta
#   arriba: qué comprueba y cómo provocarlo.
#
# ◆ USO
#   sh bin/check-docs.sh             # desde cualquier directorio del repo
#   sh bin/check-docs.sh --strict    # los avisos también fallan
#   sh bin/check-docs.sh --all       # revisa también las fases HECHA de épicas CERRADA que no cambiaron respecto a
#                                    # la rama base (origin/main, o main); sin él se saltan, porque no cambian. Lo
#                                    # usan la CI semanal, /review-epic, protocol-upgrade y tests/run.sh. Sin git,
#                                    # sin rama base o con el archivo cambiado, se revisan siempre.
#
# ◆ CONTRATO
#   Sale 0 si todo está en verde y != 0 si algo falla. Sólo lee el repo.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

ROOT=$(cd "$(dirname "$0")/.." && pwd)
AI="$ROOT/.ai"
CLAUDE_MD="$ROOT/CLAUDE.md"
SKILLS="$ROOT/.claude/skills"
RULES="$AI/RULES.md"
STATE="$AI/STATE.md"
DOMAIN="$AI/DOMAIN.md"
PROJECT="$AI/project"
DECISIONS="$PROJECT/DECISIONS.md"
BACKLOG="$AI/BACKLOG.md"
ARCHIVE="$AI/archive"
STAGES="$AI/stages"
TPL_PHASE="$AI/templates/phase.template.md"
# La evidencia de bin/verify.sh se exige a las fases cerradas desde esta fecha (la de core 2.22.0), salvo que el
# proyecto fije la suya con EVIDENCE_FROM=AAAA-MM-DD en .ai/project/verify.conf: bin/protocol-upgrade.sh la escribe
# al cruzar core 2.22.0, para no exigir la regla a lo que se cerró antes de que el proyecto la adoptara.
EVIDENCE_FROM=2026-10-23
conf_from=$(sed -n 's/^EVIDENCE_FROM=\([0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\).*/\1/p' "$AI/project/verify.conf" 2> /dev/null | tail -n 1)
[ -z "$conf_from" ] || EVIDENCE_FROM=$conf_from
# Los chequeos de cierre de core 2.59.0 (una fase HECHA sin <FF>-tokens.txt o con un hallazgo fuera de alcance sin su
# fila; una fila del backlog abierta con Destino en una épica CERRADA) valen para lo cerrado desde esta fecha, salvo que
# el proyecto fije la suya con CLOSE_FROM=AAAA-MM-DD en .ai/project/verify.conf (bin/protocol-upgrade.sh la escribe al
# cruzar core 2.59.0): lo cerrado antes es historia.
CLOSE_FROM=2026-12-06
conf_from=$(sed -n 's/^CLOSE_FROM=\([0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\).*/\1/p' "$AI/project/verify.conf" 2> /dev/null | tail -n 1)
[ -z "$conf_from" ] || CLOSE_FROM=$conf_from
MANIFEST="$ROOT/docs/runbooks/release.md"
TAB=$(printf '\t')

STRICT=0
ALL=0
for arg in "$@"; do
    case "$arg" in --strict) STRICT=1 ;; --all) ALL=1 ;; esac
done

for f in "$CLAUDE_MD" "$RULES" "$AI/WORKFLOW.md" "$SKILLS/phase/SKILL.md" "$SKILLS/phase/cierre.md" "$STATE" "$DOMAIN" \
         "$BACKLOG" "$TPL_PHASE" "$PROJECT/README.md" "$DECISIONS"; do
    [ -f "$f" ] || { printf '✗ check-docs: falta %s\n' "${f#"$ROOT"/}"; exit 1; }
done

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT
PROBLEMS="$TMPD/problems"
: > "$PROBLEMS"

FAIL=0
WARN=0

# ── Helpers ─────────────────────────────────────────────────────────────────
ok()   { printf '  ✓ %s\n' "$1"; }
# Anota un problema del chequeo en curso (vale también desde un subshell).
bad()  { printf '%s\n' "$1" >> "$PROBLEMS"; }
# report <fail|warn> <mensaje si todo bien> <mensaje si hay problemas>
report() {
    if [ -s "$PROBLEMS" ]; then
        if [ "$1" = fail ]; then printf '  ✗ %s\n' "$3"; FAIL=$((FAIL + 1))
        else printf '  ⚠ %s\n' "$3"; WARN=$((WARN + 1)); fi
        sort -u "$PROBLEMS" | sed 's/^/      /'
    else
        ok "$2"
    fi
    : > "$PROBLEMS"
}
rel() { printf '%s' "${1#"$ROOT"/}"; }
# since <corte> <fecha>: la fecha (sus 10 primeros caracteres, AAAA-MM-DD) es la del corte o posterior.
since() { [ -n "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$(printf '%.10s' "$2")" | sort | head -n 1)" = "$1" ]; }
# Las líneas no vacías de $1 en una sola, separadas por espacios y cada una con el prefijo $2.
inline() { printf '%s\n' "$1" | awk -v p="${2:-}" 'NF { printf "%s%s ", p, $0 }'; }

# Líneas de la sección «## <título>» de un archivo, hasta la siguiente «## ».
section() { awk -v t="## $2" 'index($0, t) == 1 { f = 1; next } f && /^## / { exit } f' "$1"; }

# Líneas de la sección de una fase que se llama <nombre>, con o sin número delante («## 5. <nombre>»), hasta la
# siguiente «## » o «---». Sale != 0 si la fase no la tiene. Por nombre: renumerar la plantilla no la pierde.
phase_section() {
    awk -v t="$2" '
        /^## / { if (f) exit; h = substr($0, 4); sub(/^[0-9]+[a-z]?\. */, "", h); sub(/ +$/, "", h)
                 if (h == t) { f = 1; next } }
        f && /^---/ { exit }
        f
        END { exit f ? 0 : 1 }' "$1"
}

# Valor de una clave de la cabecera de STATE.md («- **Clave:** valor»).
state_field() { sed -n "s/^- \*\*$1:\*\* *//p" "$STATE" | head -n 1; }

# Estado de la cabecera de un archivo de fase.
phase_state() { sed -n '/^> \*\*Estado:\*\*/{s/^> \*\*Estado:\*\* *\([A-Z_]*\).*/\1/;p;q;}' "$1"; }

# Quita los comentarios HTML (de una línea o de varias): son guía, no contenido. «-» lee la entrada estándar.
strip_comments() {
    awk '
        { line = $0 }
        c { e = index(line, "-->"); if (e == 0) next; line = substr(line, e + 3); c = 0 }
        {
            while ((s = index(line, "<!--")) > 0) {
                rest = substr(line, s + 4); e = index(rest, "-->")
                if (e > 0) { line = substr(line, 1, s - 1) substr(rest, e + 3) }
                else       { line = substr(line, 1, s - 1); c = 1; break }
            }
            print line
        }
    ' "$1"
}

# Fases de la tabla «## Fases» de un epic-plan, en su orden.
epic_table() {
    section "$1" 'Fases' | awk -F'|' '/^\|/ { p = $2; gsub(/[ \t`]/, "", p); if (p ~ /^[0-9][0-9][a-z]?$/) print p }'
}


# ── Datos compartidos ───────────────────────────────────────────────────────
# El mapa: «épica fase estado», una fila por fase, en el orden de STATE.md.
MAP="$TMPD/map"
# Una épica CERRADA puede ocupar una sola fila («| épica | 01 02 02b | CERRADA | fecha |», bin/archive-memory.sh): se
# expande a una fila HECHA por fase, y el resto del guardián no se entera.
section "$STATE" 'Mapa de fases' | awk -F'|' '/^\|/ {
    e = $2; p = $3; s = $4
    gsub(/[ \t`]/, "", e); gsub(/[ \t`]/, "", s)
    if (s == "CERRADA") { n = split(p, a, /[ ,\t`]+/); for (i = 1; i <= n; i++) if (a[i] ~ /^[0-9][0-9][a-z]?$/) print e, a[i], "HECHA"; next }
    gsub(/[ \t`]/, "", p)
    if (p ~ /^[0-9][0-9][a-z]?$/) print e, p, s
}' > "$MAP"

ACT_EPIC=$(state_field 'Épica activa')
ACT_PH=$(state_field 'Fase activa')
ACT_FILE=$(state_field 'Archivo de la fase' | tr -d '`')
NN_ACT=''
[ "$ACT_EPIC" = '—' ] || NN_ACT=${ACT_EPIC%%-*}

# Repos hermanos: los nombres entre comillas invertidas de «> **Repos hermanos:**» de .ai/project/README.md.
REPOS=$(sed -n 's/^> \*\*Repos hermanos:\*\* *//p' "$PROJECT/README.md" | head -n 1)
case "$REPOS" in *'{{'*) REPOS='' ;; esac
# shellcheck disable=SC2016  # las comillas invertidas son literales
REPOS=$(printf '%s\n' "$REPOS" | grep -oE '`[^`]+`' | tr -d '`' | tr '\n' ' ')

TPL_HAS_MIG=0
grep -q '^> \*\*Migraciones:\*\*' "$TPL_PHASE" && TPL_HAS_MIG=1

# ── 0. Instalación ──────────────────────────────────────────────────────────
printf '◆ instalación (no queda ningún {{RELLENAR}} en los documentos normativos ni en .ai/project/)\n'

for f in "$CLAUDE_MD" "$ROOT/AGENTS.md" "$AI"/*.md "$AI"/rules/*.md "$PROJECT"/*.md "$SKILLS"/*/*.md "$ROOT"/.claude/agents/*.md \
         "$ROOT/docs/README.md"; do
    [ -f "$f" ] || continue
    n=$(grep -c '{{RELLENAR' "$f")
    [ "$n" -eq 0 ] || bad "$(rel "$f"): $n marcador(es) {{RELLENAR}} sin completar; cada uno dice qué va"
done
report fail 'no queda nada por rellenar' 'la instalación del protocolo no está terminada:'

# ── 1. Puntero de STATE.md ──────────────────────────────────────────────────
printf '◆ puntero de STATE.md (la fase activa es la primera fila sin HECHA, ESPERA_EVIDENCIA ni POSPUESTA del mapa)\n'

for key in 'Épica activa' 'Fase activa' 'Archivo de la fase' 'Decisiones abiertas' 'Pendientes en otros repos' 'Última actualización'; do
    n=$(grep -c "^- \*\*$key:\*\*" "$STATE")
    [ "$n" -eq 1 ] || bad "STATE.md: la clave «$key» aparece $n veces en la cabecera; tiene que aparecer una"
done
grep -qE '^- \*\*(Épica activa|Fase activa):\*\* *[^ ]+ +[^ ]' "$STATE" \
    && bad 'STATE.md: «Épica activa» o «Fase activa» lleva texto detrás del valor; las notas van en §Bloqueo activo'
# shellcheck disable=SC2016  # las comillas invertidas son literales
grep -qE '^- \*\*Archivo de la fase:\*\* *(`[^`]+`|—) *$' "$STATE" \
    || bad 'STATE.md: «Archivo de la fase» lleva algo más que la ruta entre comillas invertidas (o «—»)'

awk '$3 !~ /^(SIN_PLANIFICAR|LISTA_PARA_EJECUTAR|EN_CURSO|BLOQUEADA|VERIFICACION_ROJA|ESPERA_EVIDENCIA|POSPUESTA|HECHA)$/ { print $1 "/" $2 " " $3 }' "$MAP" \
    | while read -r r s; do bad "STATE.md §Mapa de fases: $r tiene un estado que no existe («$s»)"; done

while read -r e p s; do
    [ "$s" = SIN_PLANIFICAR ] || [ -f "$AI/epics/$e/phase-$p.md" ] \
        || bad "STATE.md §Mapa de fases: $e/$p está $s, pero no existe .ai/epics/$e/phase-$p.md"
done < "$MAP"

# Una fase que espera la evidencia de la persona, o que la persona pospuso, no retiene el puntero: lo que depende
# de ella para en su Paso A.
NEXT=$(awk '$3 != "HECHA" && $3 != "ESPERA_EVIDENCIA" && $3 != "POSPUESTA" { print; exit }' "$MAP")
if [ -z "$NEXT" ]; then
    want_e='—'; want_p='—'; want_f='—'
else
    # shellcheck disable=SC2086  # separar «épica fase estado» es lo que se quiere
    set -- $NEXT
    want_e=$1
    if [ "$3" = SIN_PLANIFICAR ]; then want_p='—'; want_f='—'
    else want_p=$2; want_f=".ai/epics/$1/phase-$2.md"; fi
fi
{ [ "$ACT_EPIC" = "$want_e" ] && [ "$ACT_PH" = "$want_p" ] && [ "$ACT_FILE" = "$want_f" ]; } \
    || bad "STATE.md: la cabecera apunta a «$ACT_EPIC · $ACT_PH · $ACT_FILE»; según el mapa debe ser «$want_e · $want_p · $want_f» (.claude/skills/phase/SKILL.md §Estado de una fase)"

awk '$3 == "EN_CURSO" { print $1 "/" $2 }' "$MAP" | while read -r r; do
    [ "$r" = "$ACT_EPIC/$ACT_PH" ] || bad "STATE.md: $r está EN_CURSO, pero la fase activa es $ACT_EPIC/$ACT_PH; sólo una sesión ejecuta"
done

awk '!seen[$1]++ { print $1 }' "$MAP" | while read -r e; do
    seq=$(awk -v e="$e" '$1 == e { print $2 }' "$MAP")
    [ "$seq" = "$(printf '%s\n' "$seq" | sort)" ] \
        || bad "STATE.md §Mapa de fases: las filas de $e no están en orden de ejecución ($(inline "$seq"))"
done
report fail 'el puntero coincide con el mapa' 'el puntero de STATE.md no es fiable:'

# ── 2. Fases ────────────────────────────────────────────────────────────────
printf '◆ fases (estado igual al del mapa, cabecera, «Plan de commits», «Depende de», RESULTADO, revisión, evidencia)\n'

TPL_HEADS="$TMPD/tpl-heads"
awk '/^## RESULTADO DE LA EJECUCI/ { f = 1; next } f && /^### / { print }' "$TPL_PHASE" > "$TPL_HEADS"

# Fases que pueden saltarse: HECHA, de una épica CERRADA y sin cambios respecto a la rama base. Una sola consulta a git;
# sin base (o con --all) la lista queda vacía y se revisan todas.
SKIP="$TMPD/skip-phases"
: > "$SKIP"
if [ "$ALL" -eq 0 ]; then
    base=''
    for b in origin/main main; do
        git -C "$ROOT" rev-parse --verify -q "$b^{commit}" > /dev/null 2>&1 && { base=$b; break; }
    done
    if [ -n "$base" ]; then
        {
            git -C "$ROOT" diff --name-only "$base" -- .ai/epics
            git -C "$ROOT" ls-files --others --exclude-standard -- .ai/epics
        } > "$TMPD/changed-phases" 2> /dev/null
        for plan in "$AI"/epics/*/epic-plan.md; do
            [ -f "$plan" ] || continue
            [ "$(sed -n 's/.*\*\*Estado:\*\* *\([A-Z_]*\).*/\1/p' "$plan" | head -n 1)" = CERRADA ] || continue
            d=${plan%/*}
            for f in "$d"/phase-*.md; do
                [ -f "$f" ] || continue
                grep -qxF "${f#"$ROOT"/}" "$TMPD/changed-phases" || printf '%s\n' "$f" >> "$SKIP"
            done
        done
    fi
fi
# Las que se saltan siguen comparando su cabecera con el mapa, pero en una sola pasada y no una por fase.
skipped=$(wc -l < "$SKIP" | tr -d ' ')
if [ "$skipped" -gt 0 ]; then
    # shellcheck disable=SC2046  # una ruta por línea, sin espacios: las de las fases
    awk -v root="$ROOT/" '
        NR == FNR { m[$1 "/" $2] = $3; next }
        FNR == 1 { done = 0 }
        !done && /^> \*\*Estado:\*\*/ {
            done = 1; st = $0; sub(/^> \*\*Estado:\*\* */, "", st)
            n = split(FILENAME, a, "/"); e = a[n - 1]; p = a[n]; sub(/^phase-/, "", p); sub(/\.md$/, "", p)
            if (st != "HECHA" || m[e "/" p] != "HECHA") { r = FILENAME; sub(root, "", r); print r ": dice " st " y el mapa dice " m[e "/" p] "; se escriben a la vez (.claude/skills/phase/SKILL.md §Estado de una fase)" }
        }' "$MAP" $(cat "$SKIP") | while IFS= read -r l; do bad "$l"; done
fi
SKIPNL="
$(cat "$SKIP")
"

for f in "$AI"/epics/*/phase-*.md; do
    [ -f "$f" ] || continue
    case "$SKIPNL" in *"
$f
"*) continue ;; esac
    r=${f#"$ROOT"/}
    e=${f%/*}; e=${e##*/}
    p=${f##*/}; p=${p%.md}; p=${p#phase-}
    fs=$(phase_state "$f")
    # Una fase de una épica /run-epic: sin <FF>-verify.txt ni «Revisión» propios; los da la épica entera (epic-verify.txt
    # y «Revisiones de tramo» del epic-plan, que exige su cierre).
    erun=''
    head -n 40 "$AI/epics/$e/epic-plan.md" 2> /dev/null | grep -q '^> \*\*Ejecución:\*\* run-epic' && erun=1
    # Una fase cerrada con /phase (deja su <FF>-pr.md, que /run-epic no genera) sigue las reglas de siempre.
    [ -z "$erun" ] || [ ! -f "$AI/epics/$e/evidence/$p-pr.md" ] || erun=''
    case "$fs" in
        SIN_PLANIFICAR|LISTA_PARA_EJECUTAR|EN_CURSO|BLOQUEADA|VERIFICACION_ROJA|ESPERA_EVIDENCIA|POSPUESTA|HECHA) ;;
        *) bad "$r: la cabecera no tiene un «> **Estado:**» válido"; continue ;;
    esac
    grep -qE '^> \*\*Estado:\*\* *[A-Z_]+ *$' "$f" || bad "$r: «Estado:» lleva algo más que el estado"

    # Una POSPUESTA dice desde cuándo y por qué (.claude/skills/phase/SKILL.md §Estado de una fase); la línea se
    # quita al reactivarla, así que ninguna otra la lleva.
    pl=$(sed -n '/^> \*\*Pospuesta:\*\*/{s/^> \*\*Pospuesta:\*\* *//;p;q;}' "$f")
    if [ "$fs" = POSPUESTA ]; then
        printf '%s\n' "$pl" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2} — .+' \
            || bad "$r (POSPUESTA): la cabecera no tiene «> **Pospuesta:** AAAA-MM-DD — <motivo>»"
    elif [ -n "$pl" ]; then
        bad "$r: tiene «Pospuesta:» y está $fs; la línea se quita al reactivarla"
    fi

    ms=$(awk -v e="$e" -v p="$p" '$1 == e && $2 == p { print $3; exit }' "$MAP")
    if [ -z "$ms" ]; then
        bad "$r: no tiene fila «| $e | $p |» en STATE.md §Mapa de fases"
    elif [ "$fs" != "$ms" ]; then
        bad "$r: dice $fs y el mapa dice $ms; se escriben a la vez (.claude/skills/phase/SKILL.md §Estado de una fase)"
    fi

    grep -qE '^> \*\*Contrato HTTP:\*\* *(\*\*)?(SIN CAMBIOS|CAMBIO AUTORIZADO)' "$f" \
        || bad "$r: la cabecera no tiene «Contrato HTTP:» (SIN CAMBIOS | CAMBIO AUTORIZADO …)"
    if [ "$TPL_HAS_MIG" -eq 1 ]; then
        grep -q '^> \*\*Migraciones:\*\* ' "$f" || bad "$r: la cabecera no tiene «Migraciones:» (la plantilla lo pide)"
    fi

    # «Tipo» y «Modo» son opcionales: sin ellos, código y modo normal (las fases escritas antes de que existieran).
    tipo=$(sed -n '/^> \*\*Tipo:\*\*/{s/^> \*\*Tipo:\*\* *//;s/ *$//;p;q;}' "$f")
    case "$tipo" in
        ''|código|operación|'validación externa') ;;
        *) bad "$r: «Tipo:» es «$tipo»; tiene que ser código, operación o validación externa" ;;
    esac
    [ -n "$tipo" ] || tipo=código
    modo=$(sed -n '/^> \*\*Modo:\*\*/{s/^> \*\*Modo:\*\* *//;s/ *$//;p;q;}' "$f")
    case "$modo" in
        '') ;;
        ligero)
            n=$(phase_section "$f" 'Entregables' | strip_comments - | grep -cE '^[0-9]+\.')
            { [ "$n" -ge 1 ] && [ "$n" -le 2 ]; } \
                || bad "$r: es ligera y tiene $n entregable(s); una fase ligera tiene uno o dos (.claude/skills/plan-phase/SKILL.md §Fases ligeras)"
            grep -qE '^> \*\*Contrato HTTP:\*\* *(\*\*)?SIN CAMBIOS' "$f" \
                || bad "$r: es ligera y cambia el contrato; una fase ligera no lo cambia"
            if [ "$TPL_HAS_MIG" -eq 1 ]; then
                grep -qi '^> \*\*Migraciones:\*\* *ninguna' "$f" || bad "$r: es ligera y declara migraciones; una fase ligera no las tiene"
            fi ;;
        *) bad "$r: «Modo:» es «$modo»; el único modo que se declara es «ligero»" ;;
    esac

    for sec in 'Criterios de éxito' 'Plan de commits'; do
        phase_section "$f" "$sec" > /dev/null || bad "$r: no tiene la sección «$sec» (la de la plantilla)"
    done
    phase_section "$f" 'Plan de commits' | grep -qE '^\| *[0-9]+[a-z]? *\|' || bad "$r: «Plan de commits» sin filas"

    # «Depende de» sólo cita fases anteriores de su épica; las de otra épica («NN/FF») no se comparan.
    # shellcheck disable=SC2013  # una fase por palabra: los números de fase no llevan espacios
    for dep in $(sed -n '/\*\*Depende de:\*\*/{s/.*\*\*Depende de:\*\* *//;s#[0-9][0-9]/[0-9][0-9][a-z]*##g;p;q;}' "$f" \
                 | grep -oE '[0-9][0-9][a-z]?'); do
        first=$(printf '%s\n%s\n' "$dep" "$p" | sort | head -n 1)
        { [ "$dep" != "$p" ] && [ "$first" = "$dep" ]; } \
            || bad "$r: «Depende de» cita la fase $dep, que no es anterior a la $p"
    done

    # La fase sin comentarios, en un archivo: cada consulta lee el archivo en vez de pasarle $body por una tubería.
    strip_comments "$f" > "$TMPD/body"
    # shellcheck disable=SC2016  # las comillas invertidas son literales
    grep -oE '`\.ai/epics/[^`]+/evidence/[^`]+`' "$TMPD/body" | tr -d '`' | sort -u | while read -r ev; do
        [ -f "$ROOT/$ev" ] || bad "$r: enlaza la evidencia $ev, que no existe (.claude/skills/phase/cierre.md §Cierre de fase)"
    done
    fecha=$(sed -n '/^\*\*Fecha:\*\*/{s/^\*\*Fecha:\*\* *//;p;q;}' "$TMPD/body")
    case "$fs" in
        SIN_PLANIFICAR|LISTA_PARA_EJECUTAR|POSPUESTA)
            [ -z "$fecha" ] || bad "$r ($fs): el RESULTADO tiene «Fecha:»; una fase que no ha empezado lo deja vacío"
            txt=$(awk '/^## RESULTADO DE LA EJECUCI/ { s = 1; next }
                s && /^### / { h = 1; next } s && h && NF > 0 { print; exit }' "$TMPD/body")
            [ -z "$txt" ] || bad "$r ($fs): el RESULTADO tiene contenido («$txt»); una fase que no ha empezado lo deja vacío"
            ;;
        HECHA|ESPERA_EVIDENCIA|BLOQUEADA|VERIFICACION_ROJA)
            case "$fecha" in
                [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*) ;;
                *) bad "$r ($fs): el RESULTADO no tiene «Fecha:» (AAAA-MM-DD); el cierre la rellena siempre" ;;
            esac
            for h in 'Qué se hizo' 'Lo que la siguiente fase necesita saber'; do
                txt=$(awk -v h="### $h" 'index($0, h) == 1 { s = 1; next }
                    s && /^#/ { exit } s && NF > 0 { print; exit }' "$TMPD/body")
                [ -n "$txt" ] || bad "$r ($fs): «$h» está vacío"
            done
            ;;
    esac

    # La evidencia que sólo puede dar la persona («- [ ] [humano] …») es de operación o de validación externa. La de un
    # criterio que se puede ejecutar tal como está escrito pero no donde corre la fase («- [ ] [entorno] …»: un VPS sin
    # Docker) vale en cualquier tipo, también en el de código. Es lo único que una ESPERA_EVIDENCIA deja abierto
    # (.claude/skills/phase/cierre.md §Evidencia humana).
    phase_section "$f" 'Criterios de éxito' | strip_comments - > "$TMPD/crit"
    # shellcheck disable=SC2046  # tres números, partidos a propósito
    set -- $(awk '/^- \[[ x]\] \[humano\]/ { h++ } /^- \[ \] \[humano\]/ { ho++ } /^- \[ \] \[entorno\]/ { eo++ }
        /^- \[ \]/ && !/^- \[ \] \[humano\]/ && !/^- \[ \] \[entorno\]/ { a++ }
        END { print h + 0, ho + 0, a + 0, eo + 0 }' "$TMPD/crit")
    hum=$1; hum_open=$2; auto_open=$3; ent_open=$4
    [ "$tipo" != código ] || [ "$hum" -eq 0 ] \
        || bad "$r: tiene casillas [humano] y es de tipo código; la evidencia humana es de operación o validación externa"
    if [ "$fs" = ESPERA_EVIDENCIA ]; then
        [ $((hum_open + ent_open)) -gt 0 ] || bad "$r (ESPERA_EVIDENCIA): no tiene ninguna casilla [humano] ni [entorno] abierta; sin evidencia que esperar, se cierra HECHA"
        [ "$auto_open" -eq 0 ] || bad "$r (ESPERA_EVIDENCIA): $auto_open casilla(s) sin [humano] ni [entorno] sin marcar; sólo se espera la evidencia de fuera"
    fi

    # La revisión (.claude/skills/review/SKILL.md): una fase que la IA dio por terminada pasó por /review y no deja
    # bloqueantes abiertos. Las fases escritas antes de que la plantilla tuviera «Revisión» no la llevan.
    case "$fs" in HECHA|ESPERA_EVIDENCIA)
        if [ -z "$erun" ] && rev=$(phase_section "$f" 'Revisión'); then
            rev=$(printf '%s\n' "$rev" | strip_comments -)
            printf '%s\n' "$rev" | grep -q '^\*\*Revisión [0-9]' \
                || bad "$r ($fs): «Revisión» no tiene ninguna revisión; la fase no pasó por /review"
            # Las revisiones se numeran 1, 2, 3… en el orden en que se escriben: un hueco es una que no se escribió.
            nums=$(printf '%s\n' "$rev" | sed -n 's/^\*\*Revisión \([0-9][0-9]*\).*/\1/p')
            printf '%s\n' "$nums" | awk '$1 != NR { r = 1 } END { exit r }' \
                || bad "$r ($fs): «Revisión» numera sus revisiones «$(printf '%s' "$nums" | tr '\n' ' ' | sed 's/ $//')»; tienen que ser 1, 2, 3… sin huecos"
            n=$(printf '%s\n' "$rev" | grep -c '^- \[ \] \*\*B[0-9]')
            [ "$n" -eq 0 ] || bad "$r ($fs): $n hallazgo(s) bloqueante(s) de «Revisión» sin resolver"
            # La reducida (.claude/skills/review/SKILL.md) abre menos de .ai/project/: sólo la puede tener una fase
            # que no toca contrato, migraciones ni dependencias (ligera) o que no cambia el producto (operación y
            # validación externa). Una de código en modo normal se revisa entera.
            if printf '%s\n' "$rev" | grep -q '^\*\*Revisión [0-9].* · reducida'; then
                [ "$modo" = ligero ] || [ "$tipo" != código ] \
                    || bad "$r ($fs): «Revisión» es reducida y la fase no es ligera ni de operación ni de validación externa"
            fi
        fi ;;
    esac

    if [ "$fs" = HECHA ]; then
        n=$(phase_section "$f" 'Criterios de éxito' | grep -c '^- \[ \]')
        [ "$n" -eq 0 ] || bad "$r (HECHA): $n casilla(s) de «Criterios de éxito» sin marcar (.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir)"
    else
        # Una fase viva tiene los encabezados del RESULTADO de la plantilla vigente: si se escribió con una
        # plantilla vieja, salta en su Paso A y no al cerrarla. Las HECHA son historia.
        while IFS= read -r h; do
            [ -n "$h" ] || continue
            grep -qxF "$h" "$f" || bad "$r: el RESULTADO no tiene «$h» (encabezado de la plantilla)"
        done < "$TPL_HEADS"
    fi

    # La salida de `bash bin/verify.sh` va entera a un archivo de evidence/ que «Verificación» enlaza, sin contar
    # líneas (.claude/skills/phase/cierre.md §Cierre de fase, paso 3): resumirla en una línea («VERDE, 233 tests»)
    # no la deja revisable. Las fases cerradas antes de $EVIDENCE_FROM son historia y no se exigen.
    if [ "$fs" = HECHA ] && [ -z "$erun" ]; then
        ver=$(awk '/^### Verificación/ { s = 1; next } s && /^#+ / { exit } s' "$TMPD/body")
        if printf '%s\n' "$ver" | grep -q 'bin/verify\.sh' && ! printf '%s\n' "$ver" | grep -q '\.ai/epics/[^`]*/evidence/' \
           && [ "$(printf '%s\n%s\n' "$EVIDENCE_FROM" "$(printf '%.10s' "$fecha")" | sort | head -n 1)" = "$EVIDENCE_FROM" ]; then
            bad "$r (HECHA): «Verificación» marca bin/verify.sh y no enlaza ningún archivo de .ai/epics/$e/evidence/ con su salida entera (.claude/skills/phase/cierre.md §Cierre de fase, paso 3)"
        fi
    fi

    # Lo que el cierre deja para medir y para no perder (avisos, desde $CLOSE_FROM): los tokens de la sesión
    # (cierre.md §Reporte final, punto 6; una fase de /run-epic los deja por épica) y cada hallazgo fuera de alcance con
    # su fila del backlog o descartado (cierre.md §Cierre de fase, paso 5): lo que sólo está en prosa no llega a nadie.
    if [ "$fs" = HECHA ] && since "$CLOSE_FROM" "$fecha"; then
        [ -n "$erun" ] || [ -f "$AI/epics/$e/evidence/$p-tokens.txt" ] \
            || printf '%s\n' "$r: falta .ai/epics/$e/evidence/$p-tokens.txt (.claude/skills/phase/cierre.md §Reporte final)" >> "$TMPD/closing"
        awk '/^### Hallazgos fuera de alcance/ { s = 1; next } s && /^#+ / { exit } s' "$TMPD/body" | awk -v r="$r" '
            function done_() { if (it != "") { t = it; sub(/^[-*][ \t]+/, "", t); low = tolower(t); gsub(/[ \t.]+$/, "", low)
                if (low !~ /^(ninguno|ninguna|nada|—|-)$/ && it !~ /#[0-9]+/ && low !~ /descartad/)
                    printf "%s: el hallazgo fuera de alcance «%.60s» no cita su fila del backlog (#NN) ni dice «descartado — <motivo>» (.claude/skills/phase/cierre.md §Cierre de fase, paso 5)\n", r, t }
                it = "" }
            /^[-*][ \t]/ { done_(); it = $0; next }
            /^[ \t]+[^ \t]/ && it != "" { it = it " " $0; next }
            /^[ \t]*$/ { done_(); next }
            { done_() }
            END { done_() }' >> "$TMPD/closing"
    fi
done
report fail 'las fases están bien formadas y coinciden con el mapa' 'problemas en las fases:'
[ "$skipped" -eq 0 ] || printf '    (%d fase(s) HECHA de épicas CERRADA sin cambios respecto a %s: no se repiten; --all las revisa)\n' "$skipped" "$base"
[ ! -s "$TMPD/closing" ] || cp "$TMPD/closing" "$PROBLEMS"
report warn "lo que el cierre deja (tokens, hallazgos con su fila) está, desde $CLOSE_FROM" 'fases HECHA a las que les falta algo del cierre:'

# ── 3. Épicas ───────────────────────────────────────────────────────────────
printf '◆ épicas (estado frente al mapa, tabla «Fases», ids de DOMAIN.md)\n'

DOM_IDS="$TMPD/dom-ids"
# shellcheck disable=SC2046  # el archivo puede no existir todavía: entonces no cuenta
awk -F'|' '/^\| *D[0-9]+ *\|/ { i = $2; gsub(/[ \t]/, "", i); print i }' "$DOMAIN" $(ls "$ARCHIVE/DOMAIN.md" 2>/dev/null) \
    | sort -u > "$DOM_IDS"

epic_state() { sed -n 's/.*\*\*Estado:\*\* *\([A-Z_]*\).*/\1/p' "$1" | head -n 1; }

OPEN=0
for d in "$AI"/epics/*/; do
    [ -d "$d" ] || continue
    e=$(basename "$d")
    plan="$AI/epics/$e/epic-plan.md"
    r=".ai/epics/$e/epic-plan.md"
    case "$e" in [0-9][0-9]-*) ;; *) bad ".ai/epics/$e: el nombre de la carpeta no es «NN-slug»"; continue ;; esac
    [ -f "$plan" ] || { bad "$r: no existe; cada épica tiene su epic-plan"; continue; }

    est=$(epic_state "$plan")
    grep -F '**Estado:**' "$plan" | head -n 1 | grep -qE '\*\*Estado:\*\* *(SIN_EMPEZAR|EN_CURSO|CERRADA) *$' \
        || bad "$r: «Estado:» tiene que ser SIN_EMPEZAR, EN_CURSO o CERRADA, sin nada detrás"
    rows=$(awk -v e="$e" '$1 == e { print $3 }' "$MAP")
    started=$(printf '%s\n' "$rows" | grep -cvE '^(SIN_PLANIFICAR|LISTA_PARA_EJECUTAR|POSPUESTA)?$')
    unfinished=$(printf '%s\n' "$rows" | grep -cvE '^(HECHA)?$')
    [ "$est" = CERRADA ] || OPEN=$((OPEN + 1))
    case "$est" in
        SIN_EMPEZAR)
            [ "$started" -eq 0 ] || bad "$r: SIN_EMPEZAR, pero el mapa tiene fases suyas empezadas" ;;
        EN_CURSO)
            [ "$started" -gt 0 ] || bad "$r: EN_CURSO, pero ninguna fase suya ha empezado en el mapa"
            # Todo hecho y todo marcado, pero sin cerrar: la última casilla se cumplió después de cerrar la última fase.
            if [ -n "$rows" ] && [ "$unfinished" -eq 0 ]; then
                crit=$(section "$plan" 'Criterio de cierre')
                [ "$(printf '%s\n' "$crit" | grep -c '^- \[x\]')" -gt 0 ] && [ "$(printf '%s\n' "$crit" | grep -c '^- \[ \]')" -eq 0 ] \
                    && bad "$r: EN_CURSO con todas las fases HECHA y todas las casillas del «Criterio de cierre» marcadas; ciérrala (.claude/skills/phase/cierre.md §Cierre de épica)"
            fi ;;
        CERRADA)
            { [ -n "$rows" ] && [ "$unfinished" -eq 0 ]; } || bad "$r: CERRADA, pero el mapa tiene fases suyas sin HECHA"
            n=$(section "$plan" 'Criterio de cierre' | grep -c '^- \[ \]')
            [ "$n" -eq 0 ] || bad "$r: CERRADA con $n casilla(s) del «Criterio de cierre» sin marcar (.claude/skills/phase/cierre.md §Cierre de épica)"
            # /run-epic: el verify completo de la épica (enlazado) y al menos una revisión de tramo, sin bloqueantes.
            if head -n 40 "$plan" | grep -q '^> \*\*Ejecución:\*\* run-epic'; then
                { grep -q 'evidence/epic-verify\.txt' "$plan" && [ -f "$AI/epics/$e/evidence/epic-verify.txt" ]; } \
                    || bad "$r: épica run-epic CERRADA sin evidence/epic-verify.txt enlazado en el epic-plan (la salida entera de bin/verify.sh)"
                rt=$(section "$plan" 'Revisiones de tramo' | strip_comments -)
                printf '%s\n' "$rt" | grep -q '^\*\*Revisión [0-9]' \
                    || bad "$r: épica run-epic CERRADA sin «## Revisiones de tramo» con al menos una revisión (.claude/skills/review/SKILL.md §Tramo)"
                n=$(printf '%s\n' "$rt" | grep -c '^- \[ \] \*\*B[0-9]')
                [ "$n" -eq 0 ] || bad "$r: épica run-epic CERRADA con $n hallazgo(s) bloqueante(s) de «Revisiones de tramo» sin resolver"
            fi ;;
    esac

    seq=$(epic_table "$plan")
    [ "$seq" = "$(printf '%s\n' "$seq" | sort)" ] \
        || bad "$r: la tabla «Fases» no está en orden de ejecución ($(inline "$seq"))"
    mseq=$(awk -v e="$e" '$1 == e { print $2 }' "$MAP" | sort)
    [ "$(printf '%s\n' "$seq" | sort)" = "$mseq" ] \
        || bad "$r: la tabla «Fases» ($(inline "$seq")) y STATE.md §Mapa de fases ($(inline "$mseq")) no tienen las mismas fases"

    grep -oE '(^|[^A-Za-z0-9])D[0-9]+' "$plan" | sed 's/^[^D]*//' | sort -u | while read -r id; do
        grep -qx "$id" "$DOM_IDS" || bad "$r: cita $id, que no existe en DOMAIN.md §Decisiones pendientes ni en .ai/archive/DOMAIN.md"
    done
done
awk '{ print $1 }' "$MAP" | sort -u | while read -r e; do
    [ -d "$AI/epics/$e" ] || bad "STATE.md §Mapa de fases: la épica $e no tiene carpeta en .ai/epics/"
done
if [ -n "$NN_ACT" ] && [ -f "$AI/epics/$ACT_EPIC/epic-plan.md" ] && [ "$OPEN" -gt 0 ] \
   && [ "$(epic_state "$AI/epics/$ACT_EPIC/epic-plan.md")" = CERRADA ]; then
    bad "STATE.md: «Épica activa» es $ACT_EPIC, que está CERRADA, y quedan épicas abiertas"
fi
report fail 'el estado de cada épica cuadra con el mapa' 'problemas en las épicas:'

# ── 3b. Pospuestas ──────────────────────────────────────────────────────────
printf '◆ pospuestas (ninguna fase pendiente depende de una pospuesta)\n'

for f in "$AI"/epics/*/phase-*.md; do
    [ -f "$f" ] || continue
    e=$(basename "$(dirname "$f")")
    case "$(phase_state "$f")" in HECHA|POSPUESTA) continue ;; esac
    for dep in $(sed -n 's/.*\*\*Depende de:\*\* *//p' "$f" | head -n 1 \
                 | sed 's#[0-9][0-9]/[0-9][0-9][a-z]*##g' | grep -oE '[0-9][0-9][a-z]?'); do
        [ "$(awk -v e="$e" -v p="$dep" '$1 == e && $2 == p { print $3 }' "$MAP")" = POSPUESTA ] \
            && bad "$(rel "$f"): «Depende de» cita la fase $dep, que está POSPUESTA; su Paso A parará hasta que se reactive o se cambie la dependencia"
    done
done
report warn 'ninguna fase pendiente depende de una pospuesta' 'fases pendientes que dependen de una POSPUESTA:'

# ── 4. Referencias a fases ──────────────────────────────────────────────────
printf '◆ referencias a fases (existen en la tabla de su épica; las fases no se renumeran)\n'

# Las fases que tiene cada épica en su tabla «Fases», «NN/FF» por línea, y las que cita cada archivo, «archivo<TAB>
# NN/FF» (o «archivo<TAB>FF» para «fase FF» dentro de los archivos de una épica): una pasada por cada cosa, no varios
# procesos por referencia.
PH="$TMPD/phases"
: > "$PH"
for plan in "$AI"/epics/*/epic-plan.md; do
    [ -f "$plan" ] || continue
    nn=${plan#"$AI"/epics/}; nn=${nn%%-*}
    epic_table "$plan" | awk -v n="$nn" '{ print n "/" $0 }' >> "$PH"
done
REFS="$TMPD/phase-refs"
# shellcheck disable=SC2016  # los $ son de awk
{
    for f in "$DOMAIN" "$STATE" "$BACKLOG" "$MANIFEST" "$AI"/epics/*/*.md "$ARCHIVE"/*.md; do
        [ -f "$f" ] && printf '%s\n' "$f"
    done
} | xargs awk '
    function refs(line, f,    s, m) {
        while (match(line, /[Ff]ases? [0-9][0-9]\/[0-9][0-9][a-z]?/)) {
            m = substr(line, RSTART, RLENGTH); sub(/^[Ff]ases? /, "", m); print f "\t" m
            line = substr(line, RSTART + RLENGTH)
        }
    }
    function local(line, f,    m) {
        while (match(line, /[Ff]ases? [0-9][0-9][a-z]?\/?/)) {
            m = substr(line, RSTART, RLENGTH); line = substr(line, RSTART + RLENGTH)
            if (m ~ /\/$/) continue
            sub(/^[Ff]ases? /, "", m); print f "\tlocal\t" m
        }
    }
    { refs($0, FILENAME) }
    FILENAME ~ /\/epics\/[0-9][0-9]-[^\/]*\/[^\/]*\.md$/ { local($0, FILENAME) }' > "$REFS"
# La columna de fases de las decisiones de DOMAIN.md y la primera columna del manifiesto de despliegue.
{
    awk -F'|' '/^\| *D[0-9]+ *\|/ { print $(NF-4) }' "$DOMAIN" | awk -v f="$DOMAIN" '{ while (match($0, /[0-9][0-9]\/[0-9][0-9][a-z]?/)) { print f "\t" substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH) } }'
    if [ -f "$MANIFEST" ]; then
        awk -F'|' -v f="$MANIFEST" '/^\| *[0-9][0-9]\/[0-9][0-9][a-z]? *\|/ { x = $2; gsub(/[ \t]/, "", x); print f "\t" x }' "$MANIFEST"
    fi
} >> "$REFS"
awk -F'\t' -v root="$ROOT/" '
    NR == FNR { have[$1] = 1; next }
    { f = $1; if (index(f, root) == 1) f = substr(f, length(root) + 1) }
    $2 == "local" {
        e = $1; sub(/.*\/epics\//, "", e); sub(/-.*/, "", e)
        k = e "/" $3; if (!(k in have) && !(("L" f SUBSEP k) in seen)) { seen["L" f SUBSEP k] = 1; print f ": cita la fase " $3 ", que no está en la tabla «Fases» de su épica" }
        next
    }
    { split($2, a, "/"); if (!($2 in have) && !((f SUBSEP $2) in seen)) { seen[f SUBSEP $2] = 1; print f ": cita la fase " $2 ", que no está en la tabla «Fases» de la épica " a[1] } }' "$PH" "$REFS" | while IFS= read -r line; do
    bad "$line"
done
report fail 'todas las referencias a fases existen' 'referencias a fases que no existen:'

# ── 5. Manifiesto de despliegue ─────────────────────────────────────────────
printf '◆ despliegue (toda fase HECHA con migraciones está en el manifiesto)\n'

if [ "$TPL_HAS_MIG" -eq 0 ]; then
    ok 'la plantilla de fase no declara migraciones: no aplica'
else
    MANIFESTS=$(ls "$MANIFEST" "$ROOT"/docs/archive/releases/*.md 2>/dev/null)
    for f in "$AI"/epics/*/phase-*.md; do
        [ -f "$f" ] || continue
        [ "$(phase_state "$f")" = HECHA ] || continue
        sed -n 's/^> \*\*Migraciones:\*\* *//p' "$f" | head -n 1 | grep -qi '^ninguna' && continue
        e=$(basename "$(dirname "$f")"); p=$(basename "$f" .md); p=${p#phase-}; x="${e%%-*}/$p"
        # shellcheck disable=SC2086  # varios manifiestos, separados por espacios
        { [ -n "$MANIFESTS" ] && cat $MANIFESTS | grep -qF "| $x |"; } \
            || bad "$(rel "$f"): declara migraciones y no tiene fila «| $x |» en docs/runbooks/release.md §Pasos por fase"
    done
    report fail 'toda fase con migraciones está en el manifiesto' 'fases con migraciones fuera del manifiesto:'
fi

# ── 6. Traspaso al repo hermano ─────────────────────────────────────────────
printf '◆ traspaso (una fase HECHA que cambió el contrato deja su fila para el repo hermano)\n'

if [ -z "$REPOS" ]; then
    ok '.ai/project/README.md no declara repos hermanos: no aplica'
else
    for f in "$AI"/epics/*/phase-*.md; do
        [ -f "$f" ] || continue
        [ "$(phase_state "$f")" = HECHA ] || continue
        sed -n 's/^> \*\*Contrato HTTP:\*\* *//p' "$f" | head -n 1 | grep -qE '^(\*\*)?CAMBIO AUTORIZADO' || continue
        grep -q '^> \*\*Traspaso:\*\* *ninguno' "$f" && continue
        e=$(basename "$(dirname "$f")"); p=$(basename "$f" .md); p=${p#phase-}; x="${e%%-*}/$p"
        found=0
        # La fila abierta está en BACKLOG.md; la cerrada, en el archivo (.claude/skills/phase/cierre.md §Archivo de la
        # memoria). Las dos cuentan.
        for repo in $REPOS; do
            for b in "$BACKLOG" "$ARCHIVE/BACKLOG.md"; do
                [ -f "$b" ] || continue
                awk -F'|' -v a="$repo" -v re="fase $x([^0-9a-z]|$)" '/^\| *[0-9]+ *\|/ {
                        r = $4; gsub(/[ \t`]/, "", r); if (r == a && match($0, re)) hit = 1 }
                    END { exit hit ? 0 : 1 }' "$b" && found=1
            done
        done
        [ "$found" -eq 1 ] || bad "$(rel "$f"): cambia el contrato y nada lo traspasa: ni una fila de BACKLOG.md (o de .ai/archive/BACKLOG.md) con Área $REPOS que diga «fase $x», ni «> **Traspaso:** ninguno — <motivo>» (.claude/skills/phase/cierre.md §Traspaso al otro repo)"
    done
    report fail 'toda fase que cambió el contrato tiene su traspaso' 'cambios de contrato sin traspaso:'
fi

# ── 7. Contadores y secciones derivadas de STATE.md ─────────────────────────
printf '◆ contadores (cabecera, §Bloqueo activo y §Pendientes en otros repos de STATE.md)\n'

# Decisiones pendientes como «id bloquea(0|1)». Columnas contadas desde el final, porque el texto de la
# decisión puede llevar «|»: … | Bloquea | Propuesto por | Estado | Respuesta |
awk -F'|' -v nn="$NN_ACT" '/^\| *D[0-9]+ *\|/ {
    id = $2; gsub(/[ \t]/, "", id)
    st = $(NF - 2); gsub(/[ \t]/, "", st)
    if (st != "pendiente") next
    blk = 0
    if (nn != "") {
        n = split($(NF - 4), t, "[^0-9a-z/]+")
        for (i = 1; i <= n; i++) if (t[i] == nn || index(t[i], nn "/") == 1) blk = 1
    }
    print id, blk
}' "$DOMAIN" > "$TMPD/dpend"
d_n=$(grep -c . "$TMPD/dpend")
d_m=$(awk '$2 == 1' "$TMPD/dpend" | grep -c .)

hdr=$(state_field 'Decisiones abiertas')
h_n=$(printf '%s' "$hdr" | sed -n 's/^\([0-9][0-9]*\) *(\([0-9][0-9]*\) .*/\1/p')
h_m=$(printf '%s' "$hdr" | sed -n 's/^\([0-9][0-9]*\) *(\([0-9][0-9]*\) .*/\2/p')
if [ -z "$h_n" ]; then
    bad 'STATE.md: la cabecera no tiene «Decisiones abiertas: N (M bloquean la épica activa)»'
elif [ "$h_n" != "$d_n" ] || [ "$h_m" != "$d_m" ]; then
    bad "STATE.md: la cabecera dice «Decisiones abiertas: $h_n ($h_m bloquean…)», pero DOMAIN.md tiene $d_n pendientes y $d_m bloquean la épica activa"
fi

blq=$(strip_comments "$STATE" | awk 'index($0, "## Bloqueo activo") == 1 { f = 1; next } f && /^## / { exit } f')
blq_ids=$(printf '%s\n' "$blq" | grep -oE '(^|[^A-Za-z0-9])D[0-9]+' | sed 's/^[^D]*//' | sort -u)
want_ids=$(awk '$2 == 1 { print $1 }' "$TMPD/dpend" | sort -u)
[ "$blq_ids" = "$want_ids" ] \
    || bad "STATE.md §Bloqueo activo nombra «$(inline "$blq_ids")» y las decisiones pendientes que bloquean la épica activa son «$(inline "$want_ids")»"
[ "$d_m" -gt 0 ] || printf '%s\n' "$blq" | grep -q 'Ninguno' \
    || bad 'STATE.md §Bloqueo activo: no hay decisiones que bloqueen y la sección no dice «**Ninguno.**»'

# Pendientes en otros repos como «id despliegue(0|1)»: filas de BACKLOG con Área = un repo hermano y
# Estado (la última columna) que no empieza por cerrado ni descartado.
: > "$TMPD/xpend"
for repo in $REPOS; do
    awk -F'|' -v a="$repo" '/^\| *[0-9]+ *\|/ {
        r = $4; gsub(/[ \t`]/, "", r); if (r != a) next
        st = $(NF - 1); sub(/^[ \t]+/, "", st); if (st ~ /^(cerrado|descartado)/) next
        id = $2; gsub(/[ \t]/, "", id)
        print id, (index($0, "**Despliegue:**") ? 1 : 0)
    }' "$BACKLOG" >> "$TMPD/xpend"
done
x_n=$(grep -c . "$TMPD/xpend")
x_m=$(awk '$2 == 1' "$TMPD/xpend" | grep -c .)

hdr=$(state_field 'Pendientes en otros repos')
h_n=$(printf '%s' "$hdr" | sed -n 's/^\([0-9][0-9]*\) *(\([0-9][0-9]*\) .*/\1/p')
h_m=$(printf '%s' "$hdr" | sed -n 's/^\([0-9][0-9]*\) *(\([0-9][0-9]*\) .*/\2/p')
if [ -z "$h_n" ]; then
    bad 'STATE.md: la cabecera no tiene «Pendientes en otros repos: N (M condicionan el despliegue)»'
elif [ "$h_n" != "$x_n" ] || [ "$h_m" != "$x_m" ]; then
    bad "STATE.md: la cabecera dice «Pendientes en otros repos: $h_n ($h_m condicionan…)», pero BACKLOG.md tiene $x_n abiertas para un repo hermano y $x_m condicionan el despliegue"
fi
tbl_ids=$(section "$STATE" 'Pendientes en otros repos' | grep -oE '^\| *#[0-9]+' | tr -dc '0-9\n' | sort -u)
want_ids=$(awk '{ print $1 }' "$TMPD/xpend" | sort -u)
[ "$tbl_ids" = "$want_ids" ] \
    || bad "STATE.md §Pendientes en otros repos lista «$(inline "$tbl_ids" '#')» y BACKLOG.md tiene abiertas «$(inline "$want_ids" '#')»"
# Las fases que esperan la evidencia de la persona: el puntero las salta, así que STATE.md las nombra. Una
# instalación anterior a ESPERA_EVIDENCIA no tiene la sección: sólo hace falta cuando hay alguna.
want_w=$(awk '$3 == "ESPERA_EVIDENCIA" { print $1 "/" $2 }' "$MAP" | sort -u)
if grep -q '^## Esperando evidencia' "$STATE"; then
    esp=$(strip_comments "$STATE" | awk 'index($0, "## Esperando evidencia") == 1 { f = 1; next } f && /^## / { exit } f')
    have_w=$(printf '%s\n' "$esp" | grep -oE '[0-9][0-9]-[a-z0-9-]+/[0-9][0-9][a-z]?' | sort -u)
    [ "$have_w" = "$want_w" ] \
        || bad "STATE.md §Esperando evidencia nombra «$(inline "$have_w")» y las fases en ESPERA_EVIDENCIA del mapa son «$(inline "$want_w")»"
    [ -n "$want_w" ] || printf '%s\n' "$esp" | grep -q 'Ninguna' \
        || bad 'STATE.md §Esperando evidencia: ninguna fase espera evidencia y la sección no dice «**Ninguna.**»'
elif [ -n "$want_w" ]; then
    bad "STATE.md no tiene §Esperando evidencia y el mapa tiene fases en ESPERA_EVIDENCIA ($(inline "$want_w"))"
fi
# Las que la persona pospuso: el puntero también las salta, así que STATE.md las nombra. Una instalación anterior a
# POSPUESTA no tiene la sección: sólo hace falta cuando hay alguna.
want_s=$(awk '$3 == "POSPUESTA" { print $1 "/" $2 }' "$MAP" | sort -u)
if grep -q '^## Pospuestas' "$STATE"; then
    pos=$(strip_comments "$STATE" | awk 'index($0, "## Pospuestas") == 1 { f = 1; next } f && /^## / { exit } f')
    have_s=$(printf '%s\n' "$pos" | grep -oE '[0-9][0-9]-[a-z0-9-]+/[0-9][0-9][a-z]?' | sort -u)
    [ "$have_s" = "$want_s" ] \
        || bad "STATE.md §Pospuestas nombra «$(inline "$have_s")» y las fases POSPUESTA del mapa son «$(inline "$want_s")»"
    [ -n "$want_s" ] || printf '%s\n' "$pos" | grep -q 'Ninguna' \
        || bad 'STATE.md §Pospuestas: ninguna fase está pospuesta y la sección no dice «**Ninguna.**»'
elif [ -n "$want_s" ]; then
    bad "STATE.md no tiene §Pospuestas y el mapa tiene fases POSPUESTA ($(inline "$want_s"))"
fi
report fail "contadores al día (decisiones: $d_n/$d_m · otros repos: $x_n/$x_m)" 'STATE.md no está sincronizado (.claude/skills/phase/SKILL.md §Sincronización post-lectura):'

# ── 8. Destinos de BACKLOG.md ───────────────────────────────────────────────
printf '◆ destinos (todo «Destino» de BACKLOG.md es una épica que existe)\n'

awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; d = $6; gsub(/[ \t]/, "", id); gsub(/[ \t`]/, "", d)
    if (d != "" && d != "—") print id, d }' "$BACKLOG" | while read -r id d; do
    nn=$(printf '%s' "$d" | sed -nE 's/^([0-9][0-9])(-[a-z0-9-]+)?$/\1/p')
    if [ -z "$nn" ]; then
        bad "BACKLOG.md #$id: «Destino» es «$d», que no es una épica (NN o NN-slug)"
    elif ! ls -d "$AI"/epics/"$nn"-*/ >/dev/null 2>&1; then
        bad "BACKLOG.md #$id: «Destino» es $d, pero no existe ninguna .ai/epics/$nn-*"
    fi
done
report fail 'todos los destinos existen' 'destinos que no son una épica:'

# Una fila abierta o diferida cuyo Destino es una épica CERRADA no la recoge nadie: ni la épica, que ya no tiene fases,
# ni el triaje de /plan-epic, que sólo cuenta las de Destino «—» (cierre.md §Cierre de épica). Desde $CLOSE_FROM (la
# fecha de cierre de la épica es la más reciente de sus fases).
awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; d = $6; st = $(NF - 1); gsub(/[ \t]/, "", id); gsub(/[ \t`]/, "", d); sub(/^[ \t]+/, "", st)
    if (d != "" && d != "—" && st ~ /^(abierto|diferido)/) print id, d }' "$BACKLOG" | while read -r id d; do
    nn=$(printf '%s' "$d" | sed -nE 's/^([0-9][0-9])(-[a-z0-9-]+)?$/\1/p')
    [ -n "$nn" ] || continue
    for ed in "$AI"/epics/"$nn"-*/; do
        [ -f "$ed/epic-plan.md" ] || continue
        grep -q '^> \*\*Estado:\*\* *CERRADA' "$ed/epic-plan.md" || continue
        cf=$(sed -n 's/^\*\*Fecha:\*\* *\([0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\).*/\1/p' "$ed"/phase-*.md 2> /dev/null | sort | tail -n 1)
        since "$CLOSE_FROM" "$cf" || continue
        e=${ed%/}; bad "BACKLOG.md #$id: sigue abierta con «Destino» ${e##*/}, que está CERRADA: ciérrala o vuelve a «—» con una nota"
    done
done
report warn 'ninguna fila abierta apunta a una épica cerrada' 'filas del backlog con Destino en una épica CERRADA (.claude/skills/phase/cierre.md §Cierre de épica):'

# ── 9. Stack ────────────────────────────────────────────────────────────────
printf '◆ stack (.ai/RULES.md §Stack y .ai/project/DECISIONS.md §Stack frente a composer.json y package.json)\n'

MANIFS=''
for m in composer.json package.json; do [ -f "$ROOT/$m" ] && MANIFS="$MANIFS $ROOT/$m"; done
if ! grep -qE '^## [0-9]+\. Stack' "$RULES"; then
    bad 'RULES.md: no tiene la sección «## N. Stack y versiones exactas»'
fi
grep -q '^## Stack y versiones exactas' "$DECISIONS" \
    || bad '.ai/project/DECISIONS.md: no tiene la sección «## Stack y versiones exactas»'
# Los paquetes que el stack da por hechos: la primera columna de la tabla de RULES.md §Stack, uno por línea.
awk '/^## [0-9]+\. Stack/ { f = 1; next } f && /^## / { exit } f' "$RULES" | awk -F'|' '
    /^\|/ && !/^\| *-/ {
        n = $2; gsub(/`/, "", n); gsub(/^ +| +$/, "", n)
        if (n == "Paquete" || n == "") next
        nn = split(n, N, / \/ /); for (i = 1; i <= nn; i++) print N[i]
    }' > "$TMPD/stack-rules"
# Las versiones del proyecto: «paquete<TAB>versión», o «paquete<TAB><TAB>MAL» si una fila tiene un número de
# versiones que no cuadra con el de paquetes.
section "$DECISIONS" 'Stack y versiones exactas' | awk -F'|' '
    /^\|/ && !/^\| *-/ {
        n = $2; v = $3; gsub(/`/, "", n); gsub(/^ +| +$/, "", n); gsub(/^ +| +$/, "", v)
        if (n == "Paquete" || n == "") next
        nn = split(n, N, / \/ /); nv = split(v, V, / \/ /)
        for (i = 1; i <= nn; i++) {
            if (nv == 1) print N[i] "\t" V[1]
            else if (nv == nn) print N[i] "\t" V[i]
            else print N[i] "\t\tMAL"
        }
    }' > "$TMPD/stack"
while read -r name; do
    [ -n "$name" ] || continue
    cut -f1 "$TMPD/stack" | grep -qxF "$name" \
        || bad "DECISIONS.md §Stack: «$name» (de RULES.md §Stack) no tiene versión"
done < "$TMPD/stack-rules"
while IFS="$TAB" read -r name ver flag; do
    [ -n "$name" ] || continue
    if [ -n "${flag:-}" ]; then bad "DECISIONS.md §Stack: la fila de «$name» no tiene una versión por paquete"; continue; fi
    case "$ver" in ''|*'{{'*) bad "DECISIONS.md §Stack: «$name» no tiene versión"; continue ;; esac
    found=''
    for m in $MANIFS; do grep -qF "\"$name\": \"$ver\"" "$m" && found=1; done
    [ -n "$found" ] && continue
    qname=$(printf '%s' "$name" | sed 's/[].[^$*\\]/\\&/g')
    # shellcheck disable=SC2086  # los manifiestos van separados por espacios
    have=$( [ -n "$MANIFS" ] && grep -hoE "\"$qname\": *\"[^\"]*\"" $MANIFS | head -n 1 | sed 's/.*: *"//; s/"$//')
    if [ -z "$have" ]; then bad "DECISIONS.md §Stack: «$name» no está en composer.json ni en package.json"
    else bad "DECISIONS.md §Stack: «$name» dice $ver y el manifiesto dice $have"; fi
done < "$TMPD/stack"
report fail 'las versiones del stack coinciden con los manifiestos' 'las versiones del stack no coinciden con lo instalado:'

# ── 10. Cross-repo ──────────────────────────────────────────────────────────
printf '◆ cross-repo (los documentos de un repo hermano no se citan; su código, sí)\n'

if [ -z "$REPOS" ]; then
    ok '.ai/project/README.md no declara repos hermanos: no aplica'
else
    ( cd "$ROOT" && find . \( -name .git -o -name node_modules -o -path ./vendor -o -path ./storage \
            -o -path ./bootstrap/cache -o -path ./public/build -o -path ./.next -o -path ./coverage \
            -o -path ./playwright-report -o -path ./test-results -o -path ./.ai/handoffs \) -prune -o -type f \
            \( -name '*.md' -o -name '*.mdc' -o -name '*.php' -o -name '*.ts' -o -name '*.tsx' -o -name '*.js' \
            -o -name '*.mjs' -o -name '*.cjs' -o -name '*.json' -o -name '*.yml' -o -name '*.yaml' -o -name '*.txt' \
            -o -name '*.sh' -o -name '*.neon' \) -print ) \
        | sed 's#^\./##' | grep -vxE '\.ai/PROTOCOL\.md|bin/check-docs\.sh|package-lock\.json|composer\.lock' > "$TMPD/files"
    for repo in $REPOS; do
        qrepo=$(printf '%s' "$repo" | sed 's/[].[^$*\\]/\\&/g')
        pat="(^|[^A-Za-z0-9_-])$qrepo/(docs|\.ai)/|(^|[^A-Za-z0-9_-])$qrepo/(CLAUDE|AGENTS|README)\.md"
        ( cd "$ROOT" && tr '\n' '\0' < "$TMPD/files" | xargs -0 -r grep -lE "$pat" 2>/dev/null ) | while read -r f; do
            bad "$f: cita documentos de «$repo» (su código sí se puede citar: CLAUDE.md §El otro repositorio)"
        done
    done
    report fail 'ningún archivo cita documentos de un repo hermano' 'archivos que citan documentos de un repo hermano:'
fi

# ── 11 y 12. Rutas y secciones citadas en los documentos normativos ─────────
NORMATIVE="$CLAUDE_MD $ROOT/AGENTS.md $RULES $AI/rules/*.md $AI/WORKFLOW.md $DOMAIN $PROJECT/*.md $AI/templates/*.md $SKILLS/*/*.md $ROOT/.claude/agents/*.md $ROOT/.claude/rules/*.md $STAGES/README.md $ROOT/docs/README.md"

printf '◆ rutas citadas en los documentos normativos (aviso; falla con --strict)\n'
for src in $NORMATIVE; do
    [ -f "$src" ] || continue
    # shellcheck disable=SC2016  # las comillas invertidas son literales
    for c in $(grep -oE '`[A-Za-z0-9_.][A-Za-z0-9_./@-]*/[A-Za-z0-9_.@-]+\.(php|ts|tsx|js|mjs|cjs|md|mdc|sh|json|neon|txt|xml|yml|yaml)`' "$src" \
               | tr -d '`' | sort -u); do
        case "$c" in ../*) continue ;; esac
        skip=''
        for repo in $REPOS; do case "$c" in "$repo"/*) skip=1 ;; esac; done
        [ -z "$skip" ] || continue
        [ -e "$ROOT/$c" ] || [ -e "$ROOT/src/$c" ] || bad "$(rel "$src"): cita \`$c\`, que no existe"
    done
done
report warn 'todas las rutas citadas existen' 'rutas citadas que no existen:'

printf '◆ referencias «archivo.md §Sección» (por su nombre; aviso, falla con --strict)\n'
# «archivo<TAB>sección» por cada «X.md §Sección». La sección termina en una comilla invertida, una
# puntuación, un punto seguido de espacio, «», », «—», «-->» u otro «§»; y sin un «y»/«o» final. Escribir la
# referencia entre comillas invertidas (`CLAUDE.md §Orden de lectura`) la delimita sin ambigüedad.
for src in $NORMATIVE; do
    [ -f "$src" ] || continue
    awk -v src="$(rel "$src")" '{
        line = $0
        while ((i = index(line, ".md \302\247")) > 0) {
            s = i
            while (s > 1 && substr(line, s - 1, 1) ~ /[A-Za-z0-9_.\/-]/) s--
            file = substr(line, s, i + 3 - s)
            rest = substr(line, i + 6)
            sec = rest
            k = match(sec, /[`,;:()|]/); if (k > 0) sec = substr(sec, 1, k - 1)
            n = split("\302\253 \302\273 \342\200\224 \302\247 -->", M, " ")
            for (q = 1; q <= n; q++) { k = index(sec, M[q]); if (k > 0) sec = substr(sec, 1, k - 1) }
            k = index(sec, ". "); if (k > 0) sec = substr(sec, 1, k - 1)
            sub(/[ .]+$/, "", sec)
            sub(/ (y|o)$/, "", sec)
            if (sec != "") print src "\t" file "\t" sec
            line = rest
        }
    }' "$src"
done > "$TMPD/refs"
while IFS="$TAB" read -r src file sec; do
    case "${file#./}" in
        CLAUDE.md) t="$CLAUDE_MD" ;;
        RULES.md|.ai/RULES.md) t="$RULES" ;;
        WORKFLOW.md|.ai/WORKFLOW.md) t="$AI/WORKFLOW.md" ;;
        DOMAIN.md|.ai/DOMAIN.md) t="$DOMAIN" ;;
        STATE.md|.ai/STATE.md) t="$STATE" ;;
        BACKLOG.md|.ai/BACKLOG.md) t="$BACKLOG" ;;
        docs/runbooks/release.md) t="$MANIFEST" ;;
        .ai/project/*.md|.ai/rules/*.md|.ai/archive/*.md|.ai/stages/*.md|.claude/skills/*.md|.claude/agents/*.md)
            t="$ROOT/${file#./}"; [ -f "$t" ] || { bad "$src: cita «$file», que no existe"; continue; } ;;
        *) continue ;;
    esac
    case "$sec" in *'<'*|*'NN'*) continue ;; esac
    case "$sec" in
        [0-9]*) bad "$src: cita «$file §$sec» por su número; cítala por su nombre"; continue ;;
    esac
    printf '%s\t%s\t%s\t%s\n' "$t" "$src" "$file" "$sec"
done < "$TMPD/refs" > "$TMPD/refchk"
# Una sola pasada: los encabezados de cada archivo se leen una vez, no tres procesos por referencia.
awk -F'\t' '
    !($1 in H) { H[$1] = "\n"; while ((getline l < $1) > 0) if (l ~ /^(##|###|####) /) { sub(/^#+ +/, "", l); H[$1] = H[$1] l "\n" } close($1) }
    index(H[$1], $4) == 0 { print $2 "\t" $3 "\t" $4 }' "$TMPD/refchk" | while IFS="$TAB" read -r src file sec; do
    bad "$src: cita «$file §$sec», que no es ninguna sección de $file"
done
report warn 'todas las referencias a secciones existen y van por su nombre' 'referencias a secciones que no existen o van por su número:'

section_of() { awk -v t="## $1" 'index($0, t) == 1 { f = 1; next } f && /^## / { exit } f'; }

# ── 13. Memoria ─────────────────────────────────────────────────────────────
printf '◆ memoria (lo cerrado está en .ai/archive/ y «Últimos movimientos» no pasa de 10 líneas)\n'

# ids <archivo> <regex del id>: la primera columna de las filas de tabla cuyo id casa, una por línea.
ids() { [ -f "$1" ] || return 0; awk -F'|' -v re="^ *$2 *$" '$1 == "" && $2 ~ re { i = $2; gsub(/[ \t]/, "", i); print i }' "$1"; }

awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); st = $(NF - 1); sub(/^[ \t]+/, "", st)
    if (st ~ /^(cerrado|descartado)/) print id }' "$BACKLOG" | while read -r id; do
    bad "BACKLOG.md #$id está cerrada o descartada: va a .ai/archive/BACKLOG.md"
done
# La columna Estado de BACKLOG.md es una de cinco: abierto · planificado — · diferido — · cerrado — · descartado —
# (la plantilla). Una fila que dice «diferido — …» en el Hallazgo y «abierto» en la columna cuenta para el triaje.
awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); st = $(NF - 1); sub(/^[ \t]+/, "", st); sub(/[ \t]+$/, "", st)
    if (st !~ /^(abierto$|planificado — |diferido — |cerrado — |descartado — )/) print id ": el Estado «" st "» no es abierto, planificado — , diferido — , cerrado — ni descartado — "
    else if (st == "abierto" && index($0, "diferido —")) print id ": dice «diferido —» en el Hallazgo y su Estado es «abierto»; el Estado es «diferido — <condición>»" }' "$BACKLOG" | while read -r id msg; do
    bad "BACKLOG.md #${id%:} $msg (.ai/BACKLOG.md, columna Estado)"
done
# Una fila «planificado — NN/FF» se cierra con la fase que la cumple: si esa fase ya está HECHA, la fila sobra.
awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); st = $(NF - 1)
    if (st ~ /^ *planificado/) { sub(/^[^0-9]*/, "", st); sub(/[^0-9a-z\/].*/, "", st); print id, st } }' "$BACKLOG" | while read -r id x; do
    for f in "$AI"/epics/"${x%%/*}"-*/phase-"${x#*/}".md; do
        [ -f "$f" ] && [ "$(phase_state "$f")" = HECHA ] \
            && bad "BACKLOG.md #$id sigue «planificado — $x», y esa fase está HECHA: se cierra y va a .ai/archive/BACKLOG.md (.claude/skills/phase/cierre.md §Cierre de fase, paso 7)"
    done
done
awk -F'|' '/^\| *D[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); st = $(NF - 2); gsub(/[ \t]/, "", st)
    if (st == "respondida") print id }' "$DOMAIN" | while read -r id; do
    bad "DOMAIN.md §Decisiones pendientes: $id está respondida: va a .ai/archive/DOMAIN.md"
done
strip_comments "$DOMAIN" | grep -qF '**Reemplazada por:**' \
    && bad 'DOMAIN.md §Decisiones tomadas: una decisión «**Reemplazada por:**» sigue aquí: va a .ai/archive/DOMAIN.md'
if [ -f "$AI/PROTOCOL.md" ]; then
    awk -F'|' '/^\| *[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); st = $(NF - 1); sub(/^[ \t]+/, "", st)
        if (st ~ /^(aplicada|descartada)/) print id }' "$AI/PROTOCOL.md" | while read -r id; do
        bad "PROTOCOL.md #$id está aplicada o descartada: va a .ai/archive/PROTOCOL.md"
    done
    # Con la columna «Alcance» (la penúltima), cada fila dice a quién le toca; una tabla sin ella es la de antes.
    awk -F'|' '/^\| *# *\|/ { a = (index($0, "| Alcance |") > 0); next }
        a && /^\| *[0-9]+ *\|/ { id = $2; gsub(/[ \t]/, "", id); al = $(NF - 2); gsub(/^[ \t]+|[ \t]+$/, "", al)
        if (al != "núcleo" && al != "stack" && al != "proyecto") print id " " al }' "$AI/PROTOCOL.md" | while read -r id al; do
        bad "PROTOCOL.md #$id: el alcance es «$al»; tiene que ser núcleo, stack o proyecto"
    done
fi
n=$(strip_comments "$STATE" | awk 'index($0, "## Últimos movimientos") == 1 { f = 1; next } f && /^## / { exit } f' | grep -c '^- ')
[ "$n" -le 10 ] || bad "STATE.md §Últimos movimientos tiene $n líneas; el tope es 10 (el detalle vive en el RESULTADO de cada fase)"
# Una fila del backlog tiene tantas celdas como su cabecera: una barra vertical sin escapar dentro del Hallazgo sobra una.
awk -F'|' '/^\| *# *\|/ { n = NF; next } n && /^\| *[0-9]+ *\|/ && NF != n { id = $2; gsub(/[ \t]/, "", id); print id " " NF - 2 " " n - 2 }' "$BACKLOG" | while read -r id got want; do
    bad "BACKLOG.md #$id: tiene $got celdas y la cabecera $want (¿una «|» sin escapar en el Hallazgo? se escribe «\\|»)"
done
# El # de PROTOCOL.md es único entre la tabla y su archivo.
{ ids "$AI/PROTOCOL.md" '[0-9]+'; ids "$ARCHIVE/PROTOCOL.md" '[0-9]+'; } | sort | uniq -d | while read -r id; do
    bad "PROTOCOL.md: el # $id se repite entre .ai/PROTOCOL.md y .ai/archive/PROTOCOL.md; los números no se reutilizan"
done
for pair in "BACKLOG.md:[0-9]+" "DOMAIN.md:D[0-9]+"; do
    file=${pair%%:*}; re=${pair#*:}
    ids "$AI/$file" "$re" | sort > "$TMPD/active"
    ids "$ARCHIVE/$file" "$re" | sort > "$TMPD/archived"
    comm -12 "$TMPD/active" "$TMPD/archived" | while read -r id; do
        bad "$file: el id $id ya está en .ai/archive/$file; los ids no se reutilizan"
    done
done
# Lo de las épicas CERRADA que debería estar archivado, y el índice de DOMAIN.md: cada línea tiene su texto entero.
if [ -f "$ROOT/bin/archive-memory.sh" ]; then
    sh "$ROOT/bin/archive-memory.sh" --check 2> /dev/null | while read -r l; do
        bad "$l (sh bin/archive-memory.sh, .claude/skills/phase/cierre.md §Archivo de la memoria)"
    done
fi
strip_comments "$DOMAIN" | section_of 'Decisiones archivadas (índice)' | grep '^- ' | sed 's/^- //' | while IFS= read -r t; do
    # shellcheck disable=SC2046  # el archivo, si existe, o nada
    grep -qxF "### $t" "$DOMAIN" $(ls "$ARCHIVE/DOMAIN.md" 2> /dev/null) \
        || bad "DOMAIN.md §Decisiones archivadas (índice): «$t» no tiene su texto («### $t») en .ai/archive/DOMAIN.md"
done
report fail 'la memoria activa sólo guarda lo vigente' 'la memoria tiene algo por archivar (.claude/skills/phase/cierre.md §Archivo de la memoria):'

# ── 14. Tareas externas ─────────────────────────────────────────────────────
printf '◆ tareas externas (cada «Tarea externa» está en un paquete de .ai/stages/, con su criterio literal en la fase)\n'

# Las tareas de los paquetes, «id<TAB>criterio»: las filas de la tabla «| ID | Tarea | Repo | Criterio de
# aceptación | Depende de |» (.ai/stages/README.md).
: > "$TMPD/tasks"
for s in "$STAGES"/*.md; do
    [ -f "$s" ] || continue
    [ "${s##*/}" = README.md ] && continue
    awk -F'|' '/^\|/ && !/^\| *-/ { id = $2; c = $5; gsub(/[ \t`]/, "", id); sub(/^[ \t]+/, "", c); sub(/[ \t]+$/, "", c)
        if (id != "" && id != "ID") print id "\t" c }' "$s" >> "$TMPD/tasks"
done
# Sólo las fases que declaran una tarea: un grep sobre todas, no un sed por fase.
# shellcheck disable=SC2013,SC2046  # una ruta por palabra: las fases no llevan espacios
for f in $(grep -l '^> \*\*Tarea externa:\*\*' "$AI"/epics/*/phase-*.md 2> /dev/null); do
    [ -f "$f" ] || continue
    t=$(sed -n 's/^> \*\*Tarea externa:\*\* *//p' "$f" | head -n 1 | tr -d '`' | awk '{ print $1 }')
    [ -n "$t" ] || continue
    r=$(rel "$f")
    if ! cut -f 1 "$TMPD/tasks" | grep -qxF "$t"; then
        bad "$r: «Tarea externa» es $t, que no es una fila de ningún paquete de .ai/stages/"
        continue
    fi
    c=$(awk -F'\t' -v t="$t" '$1 == t { print $2; exit }' "$TMPD/tasks")
    if [ -z "$c" ]; then
        bad "$r: la tarea $t no tiene criterio de aceptación en su paquete"
    elif ! phase_section "$f" 'Criterios de éxito' | grep -qF -- "$c"; then
        bad "$r: el criterio de $t no está, literal, en «Criterios de éxito» («$c»)"
    fi
done
report fail 'toda tarea externa está en un paquete y su criterio, en su fase' 'tareas externas que no cuadran con su paquete (.claude/skills/plan-epic/SKILL.md §Desde un paquete de tareas):'

# ── 15. El entorno local de la persona ─────────────────────────────────────
printf '◆ entorno (una fase HECHA que cambió .env.example dice qué cambia la persona en su .env)\n'

# Líneas de la subsección «### <título>» de una fase, sin comentarios, hasta el siguiente encabezado.
subsection() { awk -v t="### $2" '$0 == t { f = 1; next } f && /^##/ { exit } f' "$1" | strip_comments -; }
# Sólo las fases que tienen la subsección: un grep sobre todas, no varios procesos por fase.
STAGING_PHASES=$(grep -lx '### Ver en staging' "$AI"/epics/*/phase-*.md 2> /dev/null)
# shellcheck disable=SC2013,SC2046  # una ruta por palabra: las fases no llevan espacios
for f in $(grep -lx '### Entorno local' "$AI"/epics/*/phase-*.md 2> /dev/null); do
    [ -f "$f" ] || continue
    [ "$(phase_state "$f")" = HECHA ] || continue
    subsection "$f" 'Archivos tocados realmente' | grep -qF '.env.example' || continue
    subsection "$f" 'Entorno local' | grep -v '^[[:space:]]*$' | grep -qvx '[[:space:]]*—[[:space:]]*' \
        || bad "$(rel "$f"): cambió .env.example y «Entorno local» no dice qué cambia la persona en su .env, ni «ninguno — <motivo>» (.claude/skills/phase/cierre.md §Cierre de fase)"
done
report fail 'toda fase que cambió .env.example dice qué cambia en el .env local' 'cambios de .env.example sin su nota para el .env local:'

# «Ver en staging» de todas las fases HECHA en una sola pasada de awk (sin los comentarios HTML, que son guía).
# shellcheck disable=SC2086  # una ruta por palabra: las fases no llevan espacios
[ -z "$STAGING_PHASES" ] || awk '
    function verdict() {
        if (!(st == "HECHA" && has)) return
        if (!nb) print "E " FILENAME_PREV
        else if (real && !url) print "U " FILENAME_PREV
    }
    FNR == 1 { if (NR > 1) verdict(); FILENAME_PREV = FILENAME; st = ""; has = 0; sec = 0; nb = 0; real = 0; url = 0; c = 0 }
    { line = $0 }
    c { e = index(line, "-->"); if (e == 0) next; line = substr(line, e + 3); c = 0 }
    { while ((s = index(line, "<!--")) > 0) {
          rest = substr(line, s + 4); e = index(rest, "-->")
          if (e > 0) line = substr(line, 1, s - 1) substr(rest, e + 3)
          else { line = substr(line, 1, s - 1); c = 1; break } } }
    st == "" && /^> \*\*Estado:\*\*/ { st = $0; sub(/^> \*\*Estado:\*\* */, "", st); sub(/[^A-Z_].*/, "", st) }
    line == "### Ver en staging" { has = 1; sec = 1; next }
    sec && line ~ /^##/ { sec = 0 }
    sec && line !~ /^[ \t]*$/ {
        nb = 1
        if (line !~ /^[ \t]*—[ \t]*$/) real = 1
        if (line ~ /https?:\/\/[^ \t]+/) url = 1
    }
    END { verdict() }' $STAGING_PHASES | while read -r k f; do
    case "$k" in
        E) bad "$(rel "$f"): «Ver en staging» está vacío: las URLs y los pasos, o «—» si el cambio no se ve (.claude/skills/phase/cierre.md §Cierre de fase)" ;;
        U) bad "$(rel "$f"): «Ver en staging» no trae ninguna URL http(s) completa: dominio + ruta de la pantalla, o «—» (.claude/skills/phase/cierre.md §Cierre de fase)" ;;
    esac
done
report fail 'toda fase HECHA con «Ver en staging» lo rellena' 'fases HECHAS con «Ver en staging» sin rellenar:'

# ESPERA_EVIDENCIA, «[humano]» y «[entorno]» de fase se retiran (docs/plan-test-epic.md §Contrato nuevo). Mientras convivan
# los dos mundos no son error —una fase HECHA sin ellos sigue válida—, pero cada fase que aún los usa avisa y dice cómo salir.
for f in "$AI"/epics/*/phase-*.md; do
    [ -f "$f" ] || continue
    fs=$(phase_state "$f"); [ "$fs" != HECHA ] || continue
    r=$(rel "$f")
    if [ "$fs" = ESPERA_EVIDENCIA ]; then
        bad "$r: está en ESPERA_EVIDENCIA, un estado que se retira. Para salir: pasa la fase a HECHA (Estado: y fila del mapa); su evidencia de un tercero va como casilla del «Criterio de cierre» de la épica y lo que este servidor no pudo comprobar, como «No verificado aquí: <qué>» en RESULTADOS con fila de BACKLOG; quita su línea de STATE.md §Esperando evidencia"
    fi
    n=$(phase_section "$f" 'Criterios de éxito' 2> /dev/null | strip_comments - | grep -cE '^- \[[ xX]\] \[(humano|entorno)\]' || true)
    [ "${n:-0}" -eq 0 ] || bad "$r: $n casilla(s) [humano]/[entorno] de fase; dejan de existir: la prueba funcional va a /test-epic, la evidencia de un tercero al «Criterio de cierre» de la épica y lo que no se pudo comprobar aquí a «No verificado aquí» en RESULTADOS (docs/plan-test-epic.md §Contrato nuevo)"
done
# El aviso se imprime pero no suma a WARN: con --strict (la CI de los proyectos) el contrato antiguo no puede romper nada
# hasta core 3.0.0, donde pasa a error.
if [ -s "$PROBLEMS" ]; then
    printf '  ⚠ fases con el contrato antiguo (se retira en core 3.0.0; docs/plan-test-epic.md §Contrato nuevo):\n'
    sort -u "$PROBLEMS" | sed 's/^/      /'
else ok 'ninguna fase usa ESPERA_EVIDENCIA ni casillas [humano]/[entorno]'; fi
: > "$PROBLEMS"

# ── Veredicto ───────────────────────────────────────────────────────────────
printf '\n'
if [ "$FAIL" -gt 0 ]; then
    printf '✗ check-docs: %d chequeo(s) en rojo, %d aviso(s)\n' "$FAIL" "$WARN"
    exit 1
fi
if [ "$WARN" -gt 0 ] && [ "$STRICT" -eq 1 ]; then
    printf '✗ check-docs: %d aviso(s) con --strict\n' "$WARN"
    exit 1
fi
printf '✓ check-docs: %d aviso(s)\n' "$WARN"
exit 0
