#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# tests/run.sh — el instalador y el guardián de cada stack, probados en las dos
# direcciones, y tests/structure.sh frente a sus propios fallos.
#
# ◆ QUÉ HACE, POR STACK
#   1. Lo instala con install.sh en un directorio temporal, como un proyecto
#      nuevo, y superpone tests/fixtures/<kit>/: el composer.json o package.json con una versión
#      por paquete de .ai/RULES.md §Stack y versiones exactas, y los archivos
#      del proyecto que RULES.md cita. Escribe esas versiones en
#      .ai/project/DECISIONS.md, rellena cada {{RELLENAR}} y declara un repo
#      hermano para que los chequeos «traspaso» y «cross-repo» apliquen.
#   2. Crea desde las plantillas (make_test_epics, en tests/lib.sh, que usan
#      también los e2e) las épicas de prueba: 01-demo, CERRADA, con dos
#      fases HECHA; y 02-paquete, creada desde el paquete de tareas
#      tests/fixtures/stages/E1.md como lo haría /plan-epic: una fase de código
#      HECHA y revisada, una de operación HECHA y una ligera
#      LISTA_PARA_EJECUTAR, con el puntero de STATE.md en ella.
#   3. Comprueba que `sh bin/check-docs.sh --strict` pasa sobre esa instalación,
#      que bin/measure-context.sh la mide y que bin/handoff.sh imprime lo que
#      una fase cerrada dejó para la siguiente (y falla con una sin cerrar). Y
#      bin/protocol-feedback.sh con un gh de mentira en el PATH: un issue por
#      fila de núcleo o stack en «propuesta», que pasa a «enviada —
#      ai-protocol#N», sin tocar las de proyecto ni las ya enviadas; sin gh,
#      imprime el texto y .ai/PROTOCOL.md no cambia; y con --persona, un solo
#      issue que no escribe ningún archivo. Y bin/signoff.sh, con un
#      gh y un bash de mentira: no firma sin la rama en origin, con un commit
#      sin empujar ni con el árbol sucio; publica «verify» success o failure
#      en el commit empujado; sin status, lanza verify.yml; sin nada, sale 3.
#   4. Provoca (guardian_cases, en tests/lib.sh, que usan también los e2e),
#      cada uno en una copia limpia, los 16 fallos de «CÓMO PROVOCAR
#      CADA FALLO» de la cabecera de bin/check-docs.sh, más sus variantes (los
#      casos con letra): el puntero en una fase que espera evidencia (1e), una
#      fase con las secciones sin número (2n), una evidencia enlazada que no
#      existe (2e), los campos de la cabecera de una fase y la evidencia humana
#      (2t, 2h, 2w, 2x, 2l, 2c), su revisión (2r, 2s, 2g, 2q), un id D<n> que no existe
#      en ningún sitio (3n), un paquete de
#      RULES.md sin versión en .ai/project/DECISIONS.md (9n), una cita de
#      sección por su número (12n), cada tope de la memoria (13a…13e), un
#      alcance de .ai/PROTOCOL.md que no existe (13k) y un
#      criterio de una tarea externa que no está literal en su fase (14c). Cada
#      caso tiene que fallar con el mensaje de su chequeo, no con cualquier
#      otro. Y al revés, casos que tienen que pasar: una evidencia que sí existe
#      (2f), una fase sin «Tipo» (2a, como las de antes de los tipos), un
#      bloqueante resuelto (2v), dos revisiones seguidas (2m), una revisión reducida en una
#      fase de operación (2p), un epic-plan que cita una decisión archivada
#      en .ai/archive/DOMAIN.md (3a), filas «propuesta» y «enviada» de
#      .ai/PROTOCOL.md (13p, 13s) y su tabla de antes, sin «Alcance» (13v), una fila
#      diferida de .ai/BACKLOG.md (13f); y
#      una fase que cambió .env.example con su nota del .env local (15n, 15v)
#      o escrita antes de «Entorno local» (15a); y una fase HECHA con «Ver en staging» sin rellenar (15s).
#   El fallo 5 (migraciones) sólo existe si la plantilla de fase declara
#   «Migraciones:»; en un kit que no lo hace, se comprueba en su lugar que el
#   guardián acepta fases sin ese campo.
#   5. Comprueba que lo que lee cada sesión al arrancar no se aleja más de un
#      3 % de tests/context-baseline.txt: falla si crece y avisa si baja, para
#      que se actualice la línea base.
#   6. Prueba el instalador: el lock tiene la suma de cada archivo instalado;
#      --dry-run no escribe nada; instalar otra vez falla; un --upgrade sin
#      cambios dice «sin cambios» y no toca ningún archivo; con un kit nuevo,
#      actualiza lo que el proyecto no tocó, deja como conflicto lo que sí
#      tocó, retira lo que ya no trae (con su carpeta si queda vacía), no toca
#      la memoria y avisa de la fila «enviada» de .ai/PROTOCOL.md cuyo issue
#      cita el CHANGELOG.md de la versión nueva, y no de la que no cita; y no
#      instala un stack incompatible con el núcleo.
#   7. Prueba el modo de proyecto nuevo (install.sh --new-project) en una copia
#      de la instalación como una plantilla ya usada: con la épica de prueba,
#      el paquete E1, una entrega, una evidencia y una línea de más en cada
#      semilla del núcleo. --dry-run no escribe nada. Después, la memoria,
#      README.md y SENSITIVE-ZONES.md de .ai/project/ son la semilla y las
#      carpetas de la memoria sólo tienen lo del kit; el lock, los archivos del
#      kit, lo que hereda el proyecto y el código no cambian; lista los
#      {{RELLENAR}} que quedan y el guardián falla sólo en «instalación» hasta
#      rellenarlos. Un --upgrade justo después dice «sin cambios». Sin lock, o
#      con el kit en otra versión que el lock, falla.
#   8. Prueba la protección del protocolo (bin/check-protocol.sh) en una copia
#      de la instalación hecha repositorio git: una rama de fase que edita
#      CLAUDE.md, o el propio script, en un commit que no es de ámbito protocol
#      falla; el mismo cambio en un commit chore(protocol) pasa, y también los
#      cambios en archivos del proyecto (la memoria, .ai/project/verify.conf)
#      y cualquier cambio fuera de una rama de fase. Y lo mismo dentro de un
#      git worktree, como los del VPS (docs/modos.md): el guardián pasa y la
#      protección compara con origin/main aunque el main local vaya por
#      detrás. Necesita git.
#
# ◆ ADEMÁS
#   Provoca en una copia del repo un fallo de cada chequeo de
#   tests/structure.sh y comprueba que lo detecta. Y bin/verify-lib.sh con un
#   bin/verify.sh de prueba: los gates de un lote corren a la vez y salen en
#   orden; uno en rojo deja su log entero en .git/verify-logs/ (también en un
#   worktree) sin ensuciar git status, y la consola lo compacta; un verde
#   vacía los logs y sella la métrica que dejó un gate. Y corre docs/vps/doctor.sh
#   con un PATH de stubs: con todo, pasa; sin gitleaks, con Node 20 o con un
#   .env de staging legible, lo reporta. Y comprueba que cada ruta y cada
#   script que cita docs/guia.md existen en el kit o en una instalación de
#   prueba (con la épica del ejemplo), y que una ruta que no existe se reporta.
#   Y el modo de carpeta de proyecto (install.sh --workspace) en una carpeta
#   temporal, sin stack: --dry-run no escribe nada; crea CLAUDE.md, ROADMAP.md
#   (con la versión del núcleo) y reference/, el .gitignore con cada repo de
#   --repos y worktrees/, y un repo git en main sin commits; una segunda
#   ejecución no cambia nada ni pisa un archivo editado; sin --repos, con un
#   repo con ruta o junto a --stack falla; el CLAUDE.md de la plantilla no pasa
#   de 40 líneas y core/ y stacks/ no citan la carpeta de proyecto.
#
# ◆ CÓMO SE AÑADE UN CASO
#   Un chequeo nuevo del guardián trae su caso en tests/lib.sh: una rama en
#   estropea() que mete el defecto en la instalación (corre en su raíz) y una
#   línea `provoke` en guardian_cases con el texto que el guardián tiene que
#   imprimir (o `accept`, si el caso tiene que pasar). Un caso con número es
#   un fallo de la cabecera de bin/check-docs.sh; uno con letra, una variante.
#   Así lo prueban también los e2e, sobre un proyecto de verdad.
#
# ◆ USO
#   sh tests/run.sh             # los tres stacks
#   sh tests/run.sh laravel     # sólo uno (structure.sh se prueba siempre)
#
# ◆ TIEMPO: MENOS DE 2 MINUTOS
#   Una prueba que tarda más no se corre, y lo que no se corre no protege. Lo que cuesta en esta máquina es lanzar
#   procesos (cada fork+exec, ~2 ms), no el cómputo; por eso:
#   - Los bloques corren a la vez (group): cada stack, y dentro de cada uno el guardián, el instalador, el upgrade…
#     Cada bloque trabaja en sus propias carpetas y su salida se imprime en orden al final.
#   - Los casos del guardián y de structure.sh corren de JOBS en JOBS (4) (case_job, en tests/lib.sh), cada uno en su copia.
#   - Los scripts del núcleo, iguales en todos los stacks (feedback, upgrade, firma, sync-main, proyecto nuevo,
#     protección), y las variantes con letra del guardián se prueban con el primer stack; el resto, con cada uno.
#   - Los casos del guardián de expo, sólo si es el primer stack (sh tests/run.sh expo): sus plantillas son las de
#     nextjs salvo la orden de los tests, y su e2e (tests/e2e-expo.sh) los provoca todos sobre un proyecto de verdad.
#     Un tercer bloque de casos llevaba run.sh a 2 min 10 s.
#   - Un caso nuevo no puede compartir carpeta ni archivo temporal con otro bloque (un «mv» sobre un .tmp ajeno falla
#     sólo cuando coinciden), y tests/lib.sh sólo lo paraleliza con PARALLEL_CASES=1: los e2e restauran un solo proyecto.
#   TESTS_TIMING=1 imprime lo que tarda cada bloque.
#
# ◆ CONTRATO
#   Sale 0 si la instalación pasa el guardián, el instalador hace lo que dice y
#   todos los fallos provocados se detectan; != 0 si no. No toca el repo:
#   trabaja en un directorio temporal.
# ─────────────────────────────────────────────────────────────────────────────
# shellcheck disable=SC2329  # los bloques y los casos se lanzan por su nombre (group, case_job): no se ven llamados
# shellcheck disable=SC2015  # «[ cond ] && ok … || fail …»: ok sólo imprime y cuenta, no falla; es el idioma de toda la suite
# shellcheck disable=SC2012  # «ls» sólo vuelca nombres de la prueba en el diagnóstico de un fallo
# shellcheck disable=SC2143  # «[ -z "$(… | grep -v …)" ]»: se comprueba que el filtro no deja líneas, no una coincidencia
# shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, JSX, «$(», un verify.conf), no expansiones
set -u
export LC_ALL=C

ROOT=$(cd "$(dirname "$0")/.." && pwd)
FIXTURES="$ROOT/tests/fixtures"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

KITS=${1:-'laravel nextjs expo'}
FAIL=0
# Los casos de un mismo bloque corren en paralelo (tests/lib.sh, case_job), y los bloques entre sí (group, más abajo).
PARALLEL_CASES=1
JOBS=${JOBS:-4}
PARDIR=$WORK/par
mkdir -p "$PARDIR"

# ── Helpers ─────────────────────────────────────────────────────────────────
ok()   { printf '  ✓ %s\n' "$1"; }
fail() { printf '  ✗ %s\n' "$1"; FAIL=1; }

# sha <archivo>: su suma SHA-256.
sha() {
    if command -v sha256sum > /dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

# snapshot <dir>: «suma ruta» de cada archivo, ordenado: dos iguales = nada cambió.
snapshot() { ( cd "$1" && find . -type f | sort | while read -r f; do printf '%s %s\n' "$(sha "$f")" "$f"; done ); }

# json_list <archivo> <clave>: los elementos de una lista de un manifiesto, uno por línea.
json_list() {
    awk -v k="\"$2\":" '
        !f && index($0, k) { if ($0 ~ /\[ *\]/) exit; f = 1; next }
        f && /^ *\]/ { exit }
        f { l = $0; sub(/^ *"/, "", l); sub(/",? *$/, "", l); if (l != "") print l }' "$1"
}

# kit_copy <dir>: una copia del repo del kit, para cambiarla sin tocar el de verdad.
kit_copy() { mkdir -p "$1" && cp -R "$ROOT/install.sh" "$ROOT/core" "$ROOT/stacks" "$ROOT/tests" "$1/"; }

# edit, awk_edit, fill_stack, fill_markers, la épica de prueba (make_test_epics) y los fallos del guardián
# (guardian_cases).
# shellcheck source=tests/lib.sh
. "$ROOT/tests/lib.sh"

# fresh <caso>: el directorio de una copia limpia de la instalación de prueba, para provocar ese caso en ella.
fresh() { d="$WORK/$KIT-$1"; cp -R "$BASE" "$d" && printf '%s' "$d"; }

# install <kit> <dir>: el kit instalado con install.sh y con la épica de prueba.
install() {
    if ! sh "$ROOT/install.sh" --stack "$1" --target "$2" > "$2.install.log" 2>&1; then
        sed 's/^/      /' "$2.install.log"
        return 1
    fi
    cp -R "$FIXTURES/$1/." "$2/"
    (
        cd "$2" || exit 1
        manifest=composer.json
        [ -f package.json ] && manifest=package.json
        fill_stack .ai/RULES.md .ai/project/DECISIONS.md "$manifest"
        find . -type f -name '*.md' -exec grep -lF '{{RELLENAR' {} + | while read -r f; do fill_markers "$f" "$SIBLING"; done

        make_test_epics
    )
}

# ── check-docs incremental: las fases cerradas sin cambios no se repiten (plan 1h, fase 3) ──
test_incremental() {
    printf '  ◆ bin/check-docs.sh: fases cerradas sin cambios\n'
    d=$(fresh incr)
    g() { git -C "$d" -c user.email=t@t -c user.name=t "$@"; }
    f=.ai/epics/01-demo/phase-01.md
    # Un defecto ya en la rama base (main) de una fase HECHA de una épica CERRADA: no se repite, salvo con --all.
    if ! { g init -q -b main && sed '/^## .*Plan de commits/,/^---/{/^| *[0-9]/d;}' "$d/$f" > "$d/$f.tmp" && mv "$d/$f.tmp" "$d/$f" \
           && g add -A && g commit -q -m base; }; then fail 'incremental: no pude preparar el repo'; return; fi
    if (cd "$d" && sh bin/check-docs.sh --strict > "$WORK/incr.log" 2>&1) && grep -qF 'no se repiten' "$WORK/incr.log"; then
        ok 'una fase cerrada sin cambios respecto a la base no se revisa'
    else fail 'una fase cerrada sin cambios se revisó (o no lo dijo):'; sed 's/^/      /' "$WORK/incr.log"; fi
    if (cd "$d" && sh bin/check-docs.sh --strict --all > "$WORK/incr.log" 2>&1); then
        fail 'con --all, el defecto de la fase cerrada pasó'
    else ok 'con --all se revisan también las cerradas'; fi
    # Tocarla (aunque sea sin commit) la vuelve a revisar.
    printf '\n' >> "$d/$f"
    if (cd "$d" && sh bin/check-docs.sh --strict > "$WORK/incr.log" 2>&1); then
        fail 'una fase cerrada modificada no se revisó'
    else ok 'una fase cerrada que cambió respecto a la base se revisa'; fi
}

# ── Archivo de la memoria: lo de las épicas cerradas sale de lo que se lee en frío (plan 1h, fase 4) ──
test_archive() {
    printf '  ◆ bin/archive-memory.sh: decisiones, mapa y contrato de épicas cerradas\n'
    d=$(fresh arch)
    # La épica 01-demo de la instalación de prueba está CERRADA: una decisión suya y el contrato con texto.
    sed -i '/^## Decisiones tomadas/,/^## /{/^Ninguna todavía\./c\
### 2026-01-02 — Usar tokens (fase 01/01)\
\
Texto de la decisión.\

}' "$d/.ai/DOMAIN.md"
    # Las de planificación: la épica sale del título o de la primera línea, con el slug exacto de una carpeta. Se
    # quedan la transversal, la que nombra una épica abierta y la que nombra la de un repo hermano.
    # shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
    printf '%s\n' '' '### 2026-01-03 — La demo, `01-demo` (sesión de planificación)' '' 'Texto A.' \
        '' '### 2026-01-04 — El paquete (sesión de planificación)' '' 'Épica `01-demo` (R1). Texto B.' \
        '' '### 2026-01-05 — Un detalle (01-demo/01)' '' 'Texto C.' \
        '' '### 2026-01-06 — Transversal (sesión de planificación)' '' 'Vale para todo; la épica `01-demo` lo estrenó.' \
        '' '### 2026-01-07 — Dos épicas, `01-demo` y `02-paquete` (sesión de planificación)' '' 'Texto D.' \
        '' '### 2026-01-08 — Del hermano (sesión de planificación)' '' 'La épica `01-otra` es del repo hermano.' \
        > "$WORK/arch.dec"
    awk -v f="$WORK/arch.dec" '{ print } /^### 2026-01-02 — Usar tokens/ { t = 1 } t && /^Texto de la decisión\.$/ { while ((getline l < f) > 0) print l; t = 0 }' \
        "$d/.ai/DOMAIN.md" > "$WORK/arch.dom" && cp "$WORK/arch.dom" "$d/.ai/DOMAIN.md"
    sed -i '/^## Contrato con el otro repositorio/,/^## /{/^Nada todavía\./c\
GET /api/x devuelve 404 si no existe.
}' "$d/.ai/DOMAIN.md"
    if (cd "$d" && sh bin/archive-memory.sh --check > "$WORK/arch.log" 2>&1); then fail 'archive --check no vio la decisión de la épica cerrada'
    else ok 'archive --check lista lo que queda por archivar'; fi
    if (cd "$d" && sh bin/check-docs.sh --strict > "$WORK/arch.log" 2>&1); then fail 'el guardián dejó pasar una decisión de épica cerrada sin archivar'
    else ok 'el guardián exige archivar la decisión'; fi
    (cd "$d" && sh bin/archive-memory.sh > "$WORK/arch.log" 2>&1)
    if grep -qF '### 2026-01-02 — Usar tokens (fase 01/01)' "$d/.ai/archive/DOMAIN.md" \
       && ! grep -q '^### 2026-01-02' "$d/.ai/DOMAIN.md" \
       && grep -qxF -- '- 2026-01-02 — Usar tokens (fase 01/01)' "$d/.ai/DOMAIN.md"; then ok 'la decisión pasó entera al archivo y dejó su línea en el índice'
    else fail 'la decisión no se archivó bien:'; sed 's/^/      /' "$WORK/arch.log"; fi
    if [ "$(grep -c '^### 2026-01-0[345] ' "$d/.ai/archive/DOMAIN.md")" = 3 ] && ! grep -q '^### 2026-01-0[345] ' "$d/.ai/DOMAIN.md" \
       && [ "$(grep -c '^- 2026-01-0[345] ' "$d/.ai/DOMAIN.md")" = 3 ] \
       && [ "$(grep -c '^### 2026-01-0[678] ' "$d/.ai/DOMAIN.md")" = 3 ] && ! grep -q '^### 2026-01-0[678] ' "$d/.ai/archive/DOMAIN.md"; then
        ok 'las de planificación de la épica cerrada se archivan; la transversal, la de dos épicas y la del hermano se quedan'
    else fail 'las decisiones de planificación no se archivaron como se espera:'; grep -n '^### \|^- 20' "$d/.ai/DOMAIN.md" | sed 's/^/      /'; fi
    if grep -q 'GET /api/x' "$d/.ai/project/CONTRACT.md" && ! grep -q 'GET /api/x' "$d/.ai/DOMAIN.md"; then ok 'el contrato pasó a .ai/project/CONTRACT.md'
    else fail 'el contrato no pasó a CONTRACT.md'; fi
    if (cd "$d" && sh bin/archive-memory.sh 2>&1 | grep -qF 'nada que archivar' && sh bin/check-docs.sh --strict > "$WORK/arch.log" 2>&1); then ok 'es idempotente y el guardián queda en verde'
    else fail 'tras archivar, el guardián falla o el script no es idempotente:'; sed 's/^/      /' "$WORK/arch.log"; fi
    sed -i 's/^- 2026-01-02 — Usar tokens (fase 01\/01)$/&\n- 2026-09-09 — Fantasma (fase 01\/01)/' "$d/.ai/DOMAIN.md"
    if (cd "$d" && sh bin/check-docs.sh --strict > "$WORK/arch.log" 2>&1); then fail 'una línea del índice sin texto pasó el guardián'
    else ok 'una línea del índice sin su texto en el archivo falla'; fi
}

# ── bin/phase-context.sh: el briefing en frío de una fase, sin leer DOMAIN.md ni BACKLOG.md enteros ──
test_phase_context() {
    printf '  ◆ bin/phase-context.sh: el briefing en frío de la fase activa\n'
    d=$(fresh pctx)
    # Una decisión de la épica activa (02-paquete) y una transversal; una fila de la épica, una diferida y una
    # archivada, que cuenta para el siguiente #.
    # shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
    printf '%s\n' '### 2026-01-03 — El paquete, `02-paquete` (sesión de planificación)' '' 'Texto de la épica.' '' \
        '### 2026-01-04 — Transversal (sesión de planificación)' '' 'Texto transversal.' > "$WORK/$KIT-pctx.dec"
    awk -v f="$WORK/$KIT-pctx.dec" '/^## / { s = $0 } s == "## Decisiones tomadas" && /^Ninguna todavía\.$/ { while ((getline l < f) > 0) print l; next } { print }' \
        "$d/.ai/DOMAIN.md" > "$WORK/$KIT-pctx.dom" && cp "$WORK/$KIT-pctx.dom" "$d/.ai/DOMAIN.md"
    printf '| 7 | %s | api | interno | 02 | Hallazgo de la épica. | — | abierto |\n| 8 | %s | api | interno | — | Un hallazgo que no sale. | — | diferido — cuando haya un consumidor |\n' \
        "$DATE" "$DATE" >> "$d/.ai/BACKLOG.md"
    printf '| 9 | %s | api | — | — | Archivada. | 01/01 | cerrado — 01/01 |\n' "$DATE" >> "$d/.ai/archive/BACKLOG.md"
    out=$(cd "$d" && sh bin/phase-context.sh 2>&1); rc=$?
    if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qx '# Contexto en frío — 02-paquete/03' \
       && printf '%s\n' "$out" | grep -q '^## Lo que dejó la fase anterior' \
       && printf '%s\n' "$out" | grep -qx 'Texto de la épica\.' && ! printf '%s\n' "$out" | grep -q 'Texto transversal' \
       && printf '%s\n' "$out" | grep -qx -- '- 2026-01-04 — Transversal (sesión de planificación)' \
       && printf '%s\n' "$out" | grep -q '^| 7 | .*Hallazgo de la épica\.' \
       && printf '%s\n' "$out" | grep -qx -- '- #8 · api · interno · diferido — cuando haya un consumidor' \
       && ! printf '%s\n' "$out" | grep -q 'Un hallazgo que no sale' && ! printf '%s\n' "$out" | grep -q '^#* *Planificación' \
       && printf '%s\n' "$out" | grep -q '^Siguiente #: 10 · siguiente D: D1 '; then
        ok 'sin argumentos, la fase activa: lo de su épica entero, del resto un índice, y el siguiente #'
    else fail 'phase-context.sh no dio el briefing que se espera:'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if (cd "$d" && sh bin/phase-context.sh --decision Transversal | grep -qx 'Texto transversal\.') \
       && ! (cd "$d" && sh bin/phase-context.sh --decision 'No existe' > /dev/null 2>&1); then
        ok '--decision imprime el texto entero de una decisión, y sale 1 si no hay ninguna'
    else fail '--decision no imprime la decisión o no falla sin ella'; fi
    (cd "$d" && sh bin/phase-context.sh 99-nada > /dev/null 2>&1); r1=$?
    (cd "$d" && sh bin/phase-context.sh 02-paquete 3 > /dev/null 2>&1); r2=$?
    (cd "$d" && sh bin/phase-context.sh 02-paquete 04 > "$WORK/$KIT-pctx.new" 2>&1); r3=$?
    if [ "$r1" = 1 ] && [ "$r2" = 2 ] && [ "$r3" = 0 ] && grep -q 'la fase aún no existe' "$WORK/$KIT-pctx.new"; then
        ok 'una épica que no existe sale 1, un uso mal 2, y una fase por planificar se acepta'
    else fail "phase-context.sh: épica inexistente $r1 (1), uso $r2 (2), fase por planificar $r3 (0)"; fi
    cmp_out=$(cd "$d" && sh bin/phase-context.sh --compact 2>&1); rc_cmp=$?
    out_file="$WORK/$KIT-pctx.out"
    (cd "$d" && sh bin/phase-context.sh --out "$out_file" > /dev/null 2>&1); rc_out=$?
    if [ "$rc_cmp" = 0 ] && printf '%s\n' "$cmp_out" | grep -q '^| 7 | .*Hallazgo de la épica\.' \
       && printf '%s\n' "$cmp_out" | grep -q '^Otras filas en .ai/BACKLOG.md: ' \
       && ! printf '%s\n' "$cmp_out" | grep -q '^- #8 · api ·' \
       && [ "$rc_out" = 0 ] && grep -q '^- #8 · api ·' "$out_file"; then
        ok 'phase-context.sh --compact omite filas ajenas y --out guarda la salida completa'
    else fail "phase-context.sh --compact/--out falló (rc_cmp=$rc_cmp rc_out=$rc_out)"; fi
}

# ── bin/close-phase.sh: lo derivado del cierre, por script (plan 1h, fase 5) ──
test_close() {
    printf '  ◆ bin/close-phase.sh: estado, puntero, zonas derivadas y esqueleto del PR\n'
    d=$(fresh close)
    f=.ai/epics/02-paquete/phase-03.md
    # La fase 03 arranca: EN_CURSO en su archivo y en el mapa, con el RESULTADO a medio escribir.
    sed 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/' "$d/$f" > "$d/$f.tmp" && mv "$d/$f.tmp" "$d/$f"
    sed 's/^| 02-paquete | 03 | LISTA_PARA_EJECUTAR | — |/| 02-paquete | 03 | EN_CURSO | — |/' "$d/.ai/STATE.md" > "$d/s.tmp" && mv "$d/s.tmp" "$d/.ai/STATE.md"
    awk_edit "$d/$f" '/^### (Qué se hizo|Lo que la siguiente fase necesita saber)/ { print; print ""; print "Texto de prueba."; next } { print }'
    if (cd "$d" && CLOSE_DATE=2026-02-03 sh bin/close-phase.sh BLOQUEADA -m 'se bloquea a mitad' > "$WORK/close.log" 2>&1) \
       && grep -qx '> \*\*Estado:\*\* BLOQUEADA' "$d/$f" \
       && grep -qx '| 02-paquete | 03 | BLOQUEADA | 2026-02-03 |' "$d/.ai/STATE.md" \
       && grep -qx -- '- \*\*Fase activa:\*\* 03' "$d/.ai/STATE.md" \
       && grep -qx -- '- 2026-02-03 — 02/03 BLOQUEADA: se bloquea a mitad' "$d/.ai/STATE.md" \
       && [ -f "$d/.ai/epics/02-paquete/evidence/03-pr.md" ] \
       && grep -qx -- '- \*\*Estado al cerrar:\*\* BLOQUEADA' "$d/.ai/epics/02-paquete/evidence/03-pr.md"; then ok 'BLOQUEADA: fase, mapa, puntero, movimiento y esqueleto del PR'
    else fail 'close-phase.sh BLOQUEADA no dejó la fase, el mapa, el puntero o el PR como se espera:'; sed 's/^/      /' "$WORK/close.log"; fi
    if (cd "$d" && sh bin/check-docs.sh --strict > "$WORK/close.log" 2>&1); then ok 'tras close-phase.sh el guardián queda en verde'
    else fail 'tras close-phase.sh el guardián falla:'; grep -v '^  ✓' "$WORK/close.log" | sed 's/^/      /'; fi
    cp "$d/.ai/STATE.md" "$WORK/close.before"
    (cd "$d" && CLOSE_DATE=2026-02-03 sh bin/close-phase.sh BLOQUEADA -m 'se bloquea a mitad' > "$WORK/close.log" 2>&1)
    if cmp -s "$d/.ai/STATE.md" "$WORK/close.before" && [ "$(grep -c '02/03 BLOQUEADA' "$d/.ai/STATE.md")" = 1 ]; then ok 'repetirlo no cambia nada ni repite la línea'
    else fail 'close-phase.sh no es idempotente'; fi
    # --sync: «Pendientes en otros repos» copia el **Cambio:** y no corta a media palabra.
    # shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
    sed 's/^> \*\*Repos hermanos:\*\*.*/> **Repos hermanos:** `hermano`/' "$d/.ai/project/README.md" > "$d/r.tmp" && mv "$d/r.tmp" "$d/.ai/project/README.md"
    printf '%s\n' '| 7 | 2026-02-03 | hermano | visible | — | Un hallazgo largo que no cabe y que sigue y sigue. **Cambio:** renombrar el campo notifications_enabled por notifications.enabled en el formulario de ajustes y en su test. **Origen:** 02/03. | — | abierto |' >> "$d/.ai/BACKLOG.md"
    (cd "$d" && sh bin/close-phase.sh --sync > "$WORK/close.log" 2>&1)
    if grep -q '^| #7 | hermano | renombrar el campo notifications_enabled por notifications.enabled en el formulario de ajustes y… |' "$d/.ai/STATE.md" \
       && ! grep -q '^| #7 .*Origen' "$d/.ai/STATE.md" && ! grep -q '^| #7 .*Un hallazgo largo' "$d/.ai/STATE.md" \
       && ! grep -q '^| #7 .*\.\.\.' "$d/.ai/STATE.md"; then ok '--sync: pendientes en otros repos con el **Cambio:**, cortado en una palabra entera'
    else fail '--sync no copia el **Cambio:** de la fila del BACKLOG:'; grep '^| #7' "$d/.ai/STATE.md" | sed 's/^/      /'; fi
    # HECHA: el puntero avanza (no queda ninguna fase pendiente) y los contadores siguen al día.
    (cd "$d" && sh bin/close-phase.sh HECHA > "$WORK/close.log" 2>&1)
    if grep -qx -- '- \*\*Fase activa:\*\* —' "$d/.ai/STATE.md" && grep -qx -- '- \*\*Archivo de la fase:\*\* —' "$d/.ai/STATE.md" \
       && sh "$d/bin/check-docs.sh" 2>&1 | grep -q 'contadores al día'; then ok 'HECHA: el puntero pasa a — y los contadores cuadran'
    else fail 'close-phase.sh HECHA no mueve el puntero o descuadra los contadores'; fi
    # --sync repara una zona derivada a mano.
    sed 's/^- \*\*Decisiones abiertas:\*\* .*/- **Decisiones abiertas:** 9 (9 bloquean la épica activa)/' "$d/.ai/STATE.md" > "$d/s.tmp" && mv "$d/s.tmp" "$d/.ai/STATE.md"
    (cd "$d" && sh bin/close-phase.sh --sync > "$WORK/close.log" 2>&1)
    if sh "$d/bin/check-docs.sh" 2>&1 | grep -q 'contadores al día'; then ok '--sync regenera los contadores'
    else fail '--sync no repara los contadores'; fi
}

# ── Lo que lee cada sesión, frente a tests/context-baseline.txt ─────────────
# Sobre una instalación limpia: la de prueba tiene la épica y los marcadores rellenos, y mide otra cosa.
test_context() {
    clean="$WORK/$KIT-clean"
    sh "$ROOT/install.sh" --stack "$KIT" --target "$clean" > /dev/null 2>&1 || { fail 'no se pudo instalar limpio'; return; }
    sh "$clean/bin/measure-context.sh" > "$WORK/$KIT.context" || { fail 'bin/measure-context.sh falla'; return; }
    if sh "$clean/bin/phase-context.sh" 2>&1 | grep -q '^# Contexto en frío — sin fase activa$'; then ok 'phase-context.sh, en una instalación limpia: sin fase activa y sale 0'
    else fail 'phase-context.sh falla en una instalación limpia'; fi
    awk -v k="$KIT" '$1 == k { print $2, $3 }' "$ROOT/tests/context-baseline.txt" | while read -r sess base; do
        now=$(awk -v s="$sess" '$1 == s { print $2 }' "$WORK/$KIT.context")
        if [ -z "$now" ]; then
            printf '  ✗ contexto: bin/measure-context.sh no mide la sesión «%s»\n' "$sess"; echo x >> "$WORK/context-fail"
        elif [ $((now * 100)) -gt $((base * 103)) ]; then
            printf '  ✗ contexto: %s lee %s caracteres, más de un 3 %% sobre los %s de tests/context-baseline.txt\n' "$sess" "$now" "$base"
            echo x >> "$WORK/context-fail"
        elif [ $((now * 100)) -lt $((base * 97)) ]; then
            printf '  ⚠ contexto: %s lee %s caracteres, más de un 3 %% bajo los %s de tests/context-baseline.txt: actualízala\n' "$sess" "$now" "$base"
        else
            printf '  ✓ contexto: %s lee %s caracteres (línea base %s, ±3 %%)\n' "$sess" "$now" "$base"
        fi
    done
    [ ! -s "$WORK/context-fail" ] || FAIL=1
    rm -f "$WORK/context-fail"
    # .claude/rules/: una regla sin «paths:» entra en el arranque (sube «cualquiera» lo que ocupa); una con «paths:», no.
    before=$(awk '$1 == "cualquiera" { print $2 }' "$WORK/$KIT.context")
    printf 'Regla de arranque.\n' > "$clean/.claude/rules/arranque.md"
    printf -- '---\npaths:\n  - "src/**"\n---\nRegla por ruta.\n' > "$clean/.claude/rules/ruta.md"
    after=$(sh "$clean/bin/measure-context.sh" | awk '$1 == "cualquiera" { print $2 }')
    if [ "$after" = "$((before + 19))" ]; then ok 'measure-context.sh suma las reglas de .claude/rules/ sin «paths:» y no las que lo llevan'
    else fail "measure-context.sh: «cualquiera» pasó de $before a $after con una regla de 19 caracteres sin paths (y otra con paths)"; fi
    rm -f "$clean/.claude/rules/arranque.md" "$clean/.claude/rules/ruta.md"
}

# ── El instalador, sobre la instalación de prueba ($BASE) ───────────────────
# shellcheck disable=SC2016  # las comillas invertidas de los mensajes son literales
test_installer() {
    lock="$BASE/.ai/protocol.lock"
    printf '  ◆ instalador\n'

    # El lock: las dos versiones y una línea por archivo de los manifiestos, con la suma de lo instalado. Los
    # archivos que la instalación de prueba rellenó (semillas) ya no tienen esa suma: se miden en la de --dry-run.
    want=$(for m in "$ROOT/core/core.json" "$ROOT/stacks/$KIT/stack.json"; do
               json_list "$m" files; json_list "$m" seed
           done | grep -c .)
    have=$(grep -c '^file ' "$lock" 2>/dev/null)
    bad_sums=$(awk '$1 == "file" && $2 == "kit" { print $3, $4 }' "$lock" | while read -r s p; do
                   [ "$(sha "$BASE/$p")" = "$s" ] || printf '%s ' "$p"; done)
    if grep -q '^package core ' "$lock" && grep -q "^package $KIT " "$lock" && [ "$have" -eq "$want" ] && [ -z "$bad_sums" ]; then
        ok "deja .ai/protocol.lock con las versiones y la suma de los $have archivos"
    else
        fail "el lock no cuadra: $have líneas de $want; sumas que no coinciden: ${bad_sums:-ninguna}"
    fi

    dry="$WORK/$KIT-dry"
    if sh "$ROOT/install.sh" --stack "$KIT" --target "$dry" --dry-run > /dev/null 2>&1 && [ ! -e "$dry" ]; then
        ok '--dry-run termina en 0 y no escribe nada'
    else
        fail '--dry-run escribió algo o no terminó en 0'
    fi

    if out=$(sh "$ROOT/install.sh" --stack "$KIT" --target "$BASE" 2>&1); then
        fail 'instalar sobre una instalación con lock no falla'
    else
        if printf '%s\n' "$out" | grep -qF 'ya tiene .ai/protocol.lock'; then ok 'instalar otra vez falla: eso es un --upgrade'
        else fail "instalar otra vez falla, pero sin decir por qué: $out"; fi
    fi

    before=$(snapshot "$BASE")
    out=$(sh "$ROOT/install.sh" --upgrade --target "$BASE" 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF 'sin cambios' && [ "$(snapshot "$BASE")" = "$before" ]; then
        ok '--upgrade sin cambios dice «sin cambios» y no modifica ningún archivo'
    else
        fail "--upgrade sin cambios salió $rc o tocó algo:"; printf '%s\n' "$out" | sed 's/^/      /'
    fi

    # Un kit nuevo cambia WORKFLOW.md (el proyecto no lo tocó) y CLAUDE.md (el proyecto sí), y retira la skill
    # /close; el proyecto cambió además su STATE.md, que es memoria. El núcleo sube de versión y su CHANGELOG.md
    # cita el #901, que resuelve una fila «enviada» del proyecto; la del #90 sigue abierta.
    up="$WORK/$KIT-up"
    cp -R "$BASE" "$up"
    printf '| 2 | %s | fase 01/01 | Prueba. | núcleo | enviada — ai-protocol#901 |\n' "$DATE" >> "$up/.ai/PROTOCOL.md"
    printf '| 3 | %s | fase 01/01 | Prueba. | stack | enviada — ai-protocol#90 |\n' "$DATE" >> "$up/.ai/PROTOCOL.md"
    kit_copy "$WORK/$KIT-kit2"
    edit "$WORK/$KIT-kit2/core/core.json" 's/"version": ".*"/"version": "3.99.0"/'
    awk_edit "$WORK/$KIT-kit2/core/CHANGELOG.md" "!d && /^## \\[/ { print \"## [3.99.0] — $DATE\\n\\n- Arreglo (#901).\\n\"; d = 1 } 1"
    printf '\nNovedad del kit.\n' >> "$WORK/$KIT-kit2/core/.ai/WORKFLOW.md"
    printf '\nNovedad del kit.\n' >> "$WORK/$KIT-kit2/core/CLAUDE.md"
    rm -r "$WORK/$KIT-kit2/core/.claude/skills/close"
    edit "$WORK/$KIT-kit2/core/core.json" '\#"\.claude/skills/close/SKILL\.md",#d'
    printf '\nCambio del proyecto.\n' >> "$up/CLAUDE.md"
    state=$(sha "$up/.ai/STATE.md")
    out=$(sh "$WORK/$KIT-kit2/install.sh" --upgrade --target "$up" 2>&1)
    again=$(sh "$WORK/$KIT-kit2/install.sh" --upgrade --target "$up" --dry-run 2>&1)
    if printf '%s\n' "$out" | grep -qE '~ \.ai/WORKFLOW\.md +actualizado' \
       && cmp -s "$up/.ai/WORKFLOW.md" "$WORK/$KIT-kit2/core/.ai/WORKFLOW.md"; then
        ok '--upgrade actualiza, con su diff, un archivo del kit que el proyecto no tocó'
    else
        fail '--upgrade no actualizó .ai/WORKFLOW.md:'; printf '%s\n' "$out" | sed 's/^/      /'
    fi
    if printf '%s\n' "$out" | grep -qE '! CLAUDE\.md +conflicto' && tail -n 1 "$up/CLAUDE.md" | grep -qF 'Cambio del proyecto.' \
       && printf '%s\n' "$again" | grep -qE '! CLAUDE\.md +conflicto'; then
        ok '--upgrade no pisa lo que el proyecto cambió: conflicto con su diff, hasta que se resuelve'
    else
        fail '--upgrade no trató CLAUDE.md como conflicto:'; printf '%s\n' "$out" | sed 's/^/      /'
    fi
    if printf '%s\n' "$out" | grep -qE -- '- \.claude/skills/close/SKILL\.md +retirado' && [ ! -e "$up/.claude/skills/close" ] \
       && [ -d "$up/.claude/skills/phase" ]; then
        ok '--upgrade retira lo que el kit ya no trae, con la carpeta que deja vacía'
    else
        fail '--upgrade no retiró .claude/skills/close/:'; printf '%s\n' "$out" | sed 's/^/      /'
    fi
    if [ "$(sha "$up/.ai/STATE.md")" = "$state" ]; then ok '--upgrade no toca la memoria (.ai/STATE.md)'
    else fail '--upgrade modificó .ai/STATE.md'; fi
    if printf '%s\n' "$out" | grep -qF '#2  enviada — ai-protocol#901' && ! printf '%s\n' "$out" | grep -qF '#3  enviada' \
       && printf '%s\n' "$out" | grep -qF "aplicada — kit core 3.99.0 + $KIT"; then
        ok '--upgrade avisa de la fila «enviada» cuyo issue cita el CHANGELOG.md nuevo, y no de la otra'
    else
        fail '--upgrade no avisó de la fila #2 (ai-protocol#901) o avisó de la #3 (ai-protocol#90):'
        printf '%s\n' "$out" | sed 's/^/      /'
    fi

    # El «gitignore» del stack: la instalación lo deja en .gitignore, y un --upgrade añade la línea que falte (aquí,
    # una que el proyecto escribió sin barras cuenta como presente) sin tocar las demás.
    json_list "$ROOT/stacks/$KIT/stack.json" gitignore > "$WORK/$KIT.gitignore"
    if [ -s "$WORK/$KIT.gitignore" ]; then
        missing=$(while read -r e; do grep -qxF -- "$e" "$BASE/.gitignore" 2>/dev/null || printf '%s ' "$e"; done < "$WORK/$KIT.gitignore")
        gi=$(fresh gitignore)
        first=$(head -n 1 "$WORK/$KIT.gitignore"); last=$(tail -n 1 "$WORK/$KIT.gitignore")
        bare=${first#/}; bare=${bare%/}
        printf '/node_modules\n%s\n' "$bare" > "$gi/.gitignore"
        out=$(sh "$ROOT/install.sh" --upgrade --target "$gi" 2>&1)
        if [ -z "$missing" ] && printf '%s\n' "$out" | grep -qE "\\+ \\.gitignore +ignora $last" \
           && ! printf '%s\n' "$out" | grep -qE "ignora $first\$" \
           && [ "$(head -n 2 "$gi/.gitignore")" = "$(printf '/node_modules\n%s' "$bare")" ] && grep -qxF -- "$last" "$gi/.gitignore"; then
            ok 'el «gitignore» del stack: lo deja al instalar, y --upgrade añade sólo la línea que falta'
        else
            fail "el «gitignore» del stack no cuadra (faltan al instalar: ${missing:-ninguna}):"; printf '%s\n' "$out" | sed 's/^/      /'
        fi
    fi

    # Una semilla que el kit renombra («moved»): --upgrade renombra la del proyecto, con su contenido, y no copia la
    # nueva al lado de la vieja; con las dos presentes avisa de un conflicto y no toca ninguna. Aquí, la primera
    # semilla del stack renombrada en una copia del kit (su «moved» va primero, y es el que lee el instalador); y si
    # el manifiesto real renombra alguna, la de verdad también.
    seed=$(json_list "$ROOT/stacks/$KIT/stack.json" seed | head -n 1)
    kit_copy "$WORK/$KIT-kitm"
    mv "$WORK/$KIT-kitm/stacks/$KIT/$seed" "$WORK/$KIT-kitm/stacks/$KIT/$seed.moved"
    edit "$WORK/$KIT-kitm/stacks/$KIT/stack.json" "s#\"$seed\"#\"$seed.moved\"#"
    edit "$WORK/$KIT-kitm/stacks/$KIT/stack.json" "s#^  \"seed\": \\[#  \"moved\": [\\n    \"$seed $seed.moved\"\\n  ],\\n  \"seed\": [#"
    mv_dir=$(fresh moved)
    printf '\n# del proyecto\n' >> "$mv_dir/$seed"
    mv_sum=$(sha "$mv_dir/$seed")
    dry=$(sh "$WORK/$KIT-kitm/install.sh" --upgrade --target "$mv_dir" --dry-run 2>&1)
    if [ -e "$mv_dir/$seed" ] && [ ! -e "$mv_dir/$seed.moved" ] && printf '%s\n' "$dry" | grep -qF "renombrado a $seed.moved" \
       && ! printf '%s\n' "$dry" | grep -qE "\+ $seed\.moved"; then
        ok "--upgrade --dry-run dice que renombra la semilla movida y no escribe nada"
    else
        fail '--upgrade --dry-run no trató bien la semilla movida:'; printf '%s\n' "$dry" | sed 's/^/      /'
    fi
    out=$(sh "$WORK/$KIT-kitm/install.sh" --upgrade --target "$mv_dir" 2>&1)
    again=$(sh "$WORK/$KIT-kitm/install.sh" --upgrade --target "$mv_dir" 2>&1)
    if printf '%s\n' "$out" | grep -qF "renombrado a $seed.moved" && [ ! -e "$mv_dir/$seed" ] \
       && [ "$(sha "$mv_dir/$seed.moved")" = "$mv_sum" ] && ! printf '%s\n' "$out" | grep -qE "\+ $seed\.moved" \
       && printf '%s\n' "$again" | grep -qF '✓ sin cambios'; then
        ok '--upgrade renombra la semilla que el kit movió, con el contenido del proyecto, y no copia la nueva al lado'
    else
        fail '--upgrade no renombró la semilla movida:'; printf '%s\n' "$out" "$again" | sed 's/^/      /'
    fi
    mv_both=$(fresh moved-both)
    cp "$mv_both/$seed" "$mv_both/$seed.moved"
    printf '\n# la otra\n' >> "$mv_both/$seed.moved"
    before=$(sha "$mv_both/$seed")$(sha "$mv_both/$seed.moved")
    out=$(sh "$WORK/$KIT-kitm/install.sh" --upgrade --target "$mv_both" 2>&1)
    if printf '%s\n' "$out" | grep -qE "! $seed +conflicto: existe también $seed\.moved" \
       && [ "$(sha "$mv_both/$seed")$(sha "$mv_both/$seed.moved")" = "$before" ]; then
        ok '--upgrade con la semilla vieja y la nueva a la vez: conflicto, sin tocar ninguna'
    else
        fail '--upgrade no avisó del conflicto de la semilla movida:'; printf '%s\n' "$out" | sed 's/^/      /'
    fi
    real=$(json_list "$ROOT/stacks/$KIT/stack.json" moved | head -n 1)
    if [ -n "$real" ]; then
        old=${real%% *}; new=${real#* }
        rd=$(fresh moved-real)
        mv "$rd/$new" "$rd/$old"
        out=$(sh "$ROOT/install.sh" --upgrade --target "$rd" 2>&1)
        if printf '%s\n' "$out" | grep -qF "renombrado a $new" && [ -f "$rd/$new" ] && [ ! -e "$rd/$old" ]; then
            ok "--upgrade renombra $old a $new, como dice el stack.json de $KIT"
        else
            fail "--upgrade no renombró $old a $new:"; printf '%s\n' "$out" | sed 's/^/      /'
        fi
    fi

    [ -d "$FIXTURES/kit-1x/$KIT" ] && test_upgrade_1x

    kit_copy "$WORK/$KIT-kit3"
    edit "$WORK/$KIT-kit3/stacks/$KIT/stack.json" 's/"core": ".*"/"core": ">=9.0.0 <10.0.0"/'
    if out=$(sh "$WORK/$KIT-kit3/install.sh" --stack "$KIT" --target "$WORK/$KIT-kit3-p" 2>&1); then
        fail 'install.sh instala un stack que pide otra versión del núcleo'
    else
        if printf '%s\n' "$out" | grep -qF 'pide el núcleo' && [ ! -e "$WORK/$KIT-kit3-p" ]; then
            ok 'no instala un stack incompatible con la versión del núcleo'
        else
            fail "un stack incompatible falla, pero no por el rango del núcleo: $out"
        fi
    fi
}

# memory <dir>: «suma ruta» de cada archivo de la memoria (STATE, DOMAIN, BACKLOG, PROTOCOL y las épicas).
memory() {
    ( cd "$1" && find .ai/STATE.md .ai/DOMAIN.md .ai/BACKLOG.md .ai/PROTOCOL.md .ai/epics -type f | sort \
        | while read -r f; do printf '%s %s\n' "$(sha "$f")" "$f"; done )
}

# Un proyecto con el kit 1.x: tests/fixtures/kit-1x/<kit>/ es la carpeta del stack tal como la copiaba `cp -Rn`
# antes del instalador (la «Versión del kit» 2026-10-04, la de c2151e4), sin lock. El proyecto ha usado su memoria.
# shellcheck disable=SC2016  # las comillas invertidas de los mensajes son literales
test_upgrade_1x() {
    old="$WORK/$KIT-1x"
    cp -R "$FIXTURES/kit-1x/$KIT" "$old"
    mkdir -p "$old/.ai/epics/01-demo"
    printf '# Épica 01 — Demo\n' > "$old/.ai/epics/01-demo/epic-plan.md"
    printf -- '- %s — Movimiento del proyecto.\n' "$DATE" >> "$old/.ai/STATE.md"
    before=$(memory "$old")

    if ! out=$(sh "$ROOT/install.sh" --upgrade --target "$old" 2>&1) && printf '%s\n' "$out" | grep -qF 'di qué stack tiene con --stack'; then
        ok '1.x: sin lock, --upgrade pide --stack'
    else
        fail '1.x: sin lock, --upgrade no pide --stack:'; printf '%s\n' "$out" | sed 's/^/      /'
    fi

    out=$(sh "$ROOT/install.sh" --upgrade --stack "$KIT" --target "$old" 2>&1)
    rc=$?
    printf '%s\n' "$out" > "$WORK/$KIT-1x.log"
    if [ "$rc" -eq 0 ] && grep -qE '^  ! CLAUDE\.md +conflicto' "$WORK/$KIT-1x.log" \
       && grep -qF -- '--- proyecto/CLAUDE.md' "$WORK/$KIT-1x.log" && grep -qF '+++ kit/CLAUDE.md' "$WORK/$KIT-1x.log" \
       && grep -qE '^  \+ \.claude/skills/phase/SKILL\.md +copiado' "$WORK/$KIT-1x.log" \
       && [ -f "$old/.ai/protocol.lock" ] && [ -f "$old/.ai/project/README.md" ]; then
        ok "1.x: --upgrade --stack $KIT termina en 0, enseña el diff de lo que difiere del kit ($(grep -c '^  ! ' "$WORK/$KIT-1x.log") conflictos) y copia lo nuevo"
    else
        fail "1.x: --upgrade --stack $KIT salió $rc o no enseñó los diffs:"; sed 's/^/      /' "$WORK/$KIT-1x.log" | head -n 40
    fi
    if [ "$(memory "$old")" = "$before" ]; then ok '1.x: --upgrade no toca la memoria (STATE, DOMAIN, BACKLOG, PROTOCOL y las épicas)'
    else fail '1.x: --upgrade modificó la memoria'; fi
}

# ── El modo de proyecto nuevo (install.sh --new-project) ────────────────────
# reset_seeds: lo que vuelve a la semilla, las semillas del núcleo salvo lo que el proyecto hereda en .ai/project/.
reset_seeds() {
    json_list "$ROOT/core/core.json" seed \
        | grep -vxE '\.ai/project/(ARCHITECTURE|COMMIT-SCOPES|CONTRACT|CROSS-CUTTING|DECISIONS|FEATURES|GLOSSARY)\.md'
}

# kept <dir>: el snapshot de lo que el modo no toca: todo menos esas semillas y las carpetas de la memoria.
kept() {
    snapshot "$1" | awk -v r="$(reset_seeds | tr '\n' ' ')" '
        BEGIN { n = split(r, s, " "); for (i = 1; i <= n; i++) skip["./" s[i]] = 1 }
        !($2 in skip) && $2 !~ /^\.\/\.ai\/(archive|epics|handoffs|stages)\//'
}

# Sobre una copia de la instalación de prueba, como una plantilla ya usada: la capa del proyecto rellena, las dos
# épicas de prueba y el paquete E1, y además una entrega, una evidencia y una línea de más en cada semilla del núcleo.
test_new_project() {
    printf '  ◆ proyecto nuevo\n'
    np="$WORK/$KIT-new"
    cp -R "$BASE" "$np"
    mkdir -p "$np/.ai/handoffs/$DATE-demo" "$np/.ai/epics/01-demo/evidence"
    echo 'Rutas.' > "$np/.ai/handoffs/$DATE-demo/routes.md"
    echo ok > "$np/.ai/epics/01-demo/evidence/02-verify.txt"
    for f in $(json_list "$ROOT/core/core.json" seed); do printf '\nDe la plantilla.\n' >> "$np/$f"; done

    before=$(snapshot "$np")
    out=$(sh "$ROOT/install.sh" --new-project --target "$np" --dry-run 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ] && [ "$(snapshot "$np")" = "$before" ] && printf '%s\n' "$out" | grep -qE '↺ \.ai/STATE\.md +vuelve a la semilla' \
       && printf '%s\n' "$out" | grep -qE -- '- \.ai/stages/E1\.md +de la plantilla'; then
        ok '--dry-run dice qué haría y no escribe nada'
    else
        fail "--dry-run salió $rc o escribió algo:"; printf '%s\n' "$out" | sed 's/^/      /'
    fi

    was_kept=$(kept "$np")
    out=$(sh "$ROOT/install.sh" --new-project --target "$np" 2>&1)
    rc=$?
    if [ "$rc" -ne 0 ]; then fail "--new-project salió $rc:"; printf '%s\n' "$out" | sed 's/^/      /'; return; fi

    differ=$(for f in $(reset_seeds); do cmp -s "$np/$f" "$ROOT/core/$f" || printf '%s ' "$f"; done)
    left=$(cd "$np" && find .ai/archive .ai/epics .ai/handoffs .ai/stages | sort | tr '\n' ' ')
    want='.ai/archive .ai/archive/BACKLOG.md .ai/archive/DOMAIN.md .ai/archive/PROTOCOL.md .ai/archive/STATE.md .ai/epics .ai/epics/.gitkeep '
    want="$want.ai/handoffs .ai/handoffs/README.md .ai/stages .ai/stages/README.md "
    if [ -z "$differ" ] && [ "$left" = "$want" ]; then
        ok 'la memoria, README.md y SENSITIVE-ZONES.md son la semilla, sin épicas, paquetes ni entregas'
    else
        fail "no es la semilla: ${differ:-}· queda: $left"
    fi
    bad_kit=$(awk '$1 == "file" && $2 == "kit" { print $3, $4 }' "$np/.ai/protocol.lock" | while read -r s p; do
                  [ "$(sha "$np/$p")" = "$s" ] || printf '%s ' "$p"; done)
    if [ "$(kept "$np")" = "$was_kept" ] && [ -z "$bad_kit" ]; then
        ok 'no cambian el lock, los archivos del kit, lo que hereda el proyecto ni el código'
    else
        fail "cambió algo que se conserva: ${bad_kit:-}"
        printf '%s\n' "$was_kept" > "$WORK/$KIT-kept"; kept "$np" | diff "$WORK/$KIT-kept" - | sed 's/^/      /'
    fi
    n=$(cd "$np" && grep -rn '{{RELLENAR' CLAUDE.md .ai docs 2>/dev/null | grep -c .)
    listed=$(printf '%s\n' "$out" | grep -E '^    [^ :]+:[0-9]+:' | grep -cF '{{RELLENAR')
    if [ "$n" -gt 0 ] && [ "$listed" -eq "$n" ]; then ok "al terminar, lista los $n {{RELLENAR}} que quedan"
    else fail "lista $listed {{RELLENAR}} y quedan $n:"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    out=$(sh "$np/bin/check-docs.sh" --strict --all 2>&1)
    rc=$?
    if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF 'la instalación del protocolo no está terminada' \
       && printf '%s\n' "$out" | grep -qF '1 chequeo(s) en rojo, 0 aviso(s)'; then
        ok 'el guardián falla sólo en «instalación» mientras quedan marcadores'
    else
        fail "el guardián salió $rc y no falla sólo en «instalación»:"; printf '%s\n' "$out" | grep -E '✗|⚠' | sed 's/^/      /'
    fi

    before=$(snapshot "$np")
    out=$(sh "$ROOT/install.sh" --upgrade --target "$np" 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF 'sin cambios' && [ "$(snapshot "$np")" = "$before" ]; then
        ok 'un --upgrade justo después dice «sin cambios»'
    else
        fail "un --upgrade justo después salió $rc o cambió algo:"; printf '%s\n' "$out" | sed 's/^/      /'
    fi

    ( cd "$np" && find . -type f -name '*.md' -exec grep -lF '{{RELLENAR' {} + | while read -r f; do fill_markers "$f" "$SIBLING"; done )
    if out=$(sh "$np/bin/check-docs.sh" --strict --all 2>&1); then ok 'con los marcadores rellenos, el guardián pasa (--strict)'
    else fail 'con los marcadores rellenos, el guardián no pasa:'; printf '%s\n' "$out" | grep -E '✗|⚠' | sed 's/^/      /'; fi

    mkdir -p "$WORK/$KIT-nolock"
    if out=$(sh "$ROOT/install.sh" --new-project --target "$WORK/$KIT-nolock" 2>&1); then
        fail '--new-project sin lock no falla'
    elif printf '%s\n' "$out" | grep -qF 'no tiene .ai/protocol.lock'; then
        ok 'sin lock, falla: el modo es para un proyecto con el protocolo instalado'
    else
        fail "sin lock, falla, pero sin decir por qué: $out"
    fi
    kit_copy "$WORK/$KIT-kit4"
    edit "$WORK/$KIT-kit4/stacks/$KIT/stack.json" 's/"version": ".*"/"version": "9.9.9"/'
    before=$(snapshot "$np")
    if out=$(sh "$WORK/$KIT-kit4/install.sh" --new-project --target "$np" 2>&1); then
        fail '--new-project con el kit en otra versión que el lock no falla'
    elif printf '%s\n' "$out" | grep -qF 'actualízalo antes con --upgrade' && [ "$(snapshot "$np")" = "$before" ]; then
        ok 'con el kit en otra versión que el lock, falla sin tocar nada y pide --upgrade'
    else
        fail "con el kit en otra versión que el lock, falla, pero no por eso o tocando algo: $out"
    fi
}

# ── La protección del protocolo (bin/check-protocol.sh), en un repositorio git ──
# g <args de git>: git en el repo de prueba, sin depender de la configuración de quien lo ejecuta.
g() { git -C "$REPO" -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }

# protect <rama> <archivo> <mensaje del commit> <pasa|falla> <qué se prueba> [texto que tiene que imprimir]: en una
# rama nueva desde main, un commit que cambia ese archivo; después, bin/check-protocol.sh como fuera de la CI.
protect() {
    if ! { g switch -q -c "$1" main && printf '\nCambio.\n' >> "$REPO/$2" && g add -A && g commit -q -m "$3"; }; then
        fail "protocolo: no se pudo preparar «$5»"; return
    fi
    out=$(GITHUB_HEAD_REF='' GITHUB_BASE_REF='' PROTOCOL_BASE='' sh "$REPO/bin/check-protocol.sh" 2>&1)
    rc=$?
    g switch -q main
    if { [ "$4" = pasa ] && [ "$rc" -eq 0 ]; } || { [ "$4" = falla ] && [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF -- "$6"; }; then
        ok "protocolo: $5"
    else
        fail "protocolo: $5 (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'
    fi
}

test_protocol() {
    printf '  ◆ protección del protocolo\n'
    command -v git > /dev/null 2>&1 || { fail 'protocolo: hace falta git para probar bin/check-protocol.sh'; return; }
    REPO="$WORK/$KIT-git"
    cp -R "$BASE" "$REPO"
    if ! { g init -q -b main && g add -A && g commit -q -m 'chore(protocol): install ai-protocol'; }; then
        fail 'protocolo: no se pudo crear el repositorio de prueba'; return
    fi
    protect phase/02-paquete/03 CLAUDE.md 'docs(demo): edit CLAUDE.md' falla \
        'una rama de fase que edita CLAUDE.md fuera de un commit (protocol) falla' 'toca CLAUDE.md'
    protect phase/02-paquete/04 CLAUDE.md 'chore(protocol): edit CLAUDE.md' pasa \
        'el mismo cambio en un commit chore(protocol) pasa'
    protect phase/02-paquete/05 bin/check-protocol.sh 'fix(demo): relax the guard' falla \
        'el propio bin/check-protocol.sh también está protegido' 'toca bin/check-protocol.sh'
    protect phase/02-paquete/06 .ai/project/verify.conf 'chore(phase-02-06): close' pasa \
        'un archivo «project» del lock (.ai/project/verify.conf) es del proyecto'
    protect feature/demo CLAUDE.md 'docs(docs): edit CLAUDE.md' pasa \
        'fuera de una rama de fase el protocolo no se mira'
    protect feature/scope CLAUDE.md 'feat(account): add the account feature' falla \
        'un ámbito sin registrar falla, en cualquier rama' '«account» no está registrado'
    protect feature/orders CLAUDE.md 'feat(orders): add orders' falla \
        'el ejemplo de la plantilla de COMMIT-SCOPES.md no registra «orders»' '«orders» no está registrado'
    # shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
    printf -- '- `account`: cuentas.\n' >> "$REPO/.ai/project/COMMIT-SCOPES.md"
    g commit -q -am 'docs(planning): register the account scope'
    protect feature/scope-ok CLAUDE.md 'feat(account): add the account feature' pasa \
        'el ámbito registrado en COMMIT-SCOPES.md pasa'
    protect feature/scope-phase CLAUDE.md 'fix(phase-02-03): close' pasa \
        'phase-<NN>-<FF> es siempre válido'
    test_e2e_warning
    test_worktree
}

# El aviso del e2e en la CI: un workflow que lanza «playwright test» en pull_request sin el filtro de la etiqueta.
test_e2e_warning() {
    mkdir -p "$REPO/.github/workflows"
    wf="$REPO/.github/workflows/e2e-demo.yml"
    printf 'on:\n  pull_request:\njobs:\n  e2e:\n    steps:\n      - run: npx playwright test\n' > "$wf"
    out=$(sh "$REPO/bin/check-protocol.sh" 2>&1)
    if printf '%s\n' "$out" | grep -qF 'sin el filtro de la etiqueta e2e'; then ok 'e2e: avisa de un playwright en cada PR'
    else fail 'e2e: no avisa de un playwright en cada PR'; fi
    printf '      - if: contains(github.event.pull_request.labels.*.name, '"'e2e'"')\n' >> "$wf"
    out=$(sh "$REPO/bin/check-protocol.sh" 2>&1)
    if printf '%s\n' "$out" | grep -qF 'sin el filtro de la etiqueta e2e'; then fail 'e2e: avisa aun con el filtro de la etiqueta'
    else ok 'e2e: con el filtro de la etiqueta no avisa'; fi
    rm -f "$wf"
}

# w <args de git>: git en el worktree de prueba, como g.
w() { git -C "$WT" -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }

# in_worktree <pasa|falla> <qué se prueba> [texto que tiene que imprimir]: bin/check-protocol.sh en el worktree.
in_worktree() {
    out=$(GITHUB_HEAD_REF='' GITHUB_BASE_REF='' PROTOCOL_BASE='' sh "$WT/bin/check-protocol.sh" 2>&1)
    rc=$?
    if { [ "$1" = pasa ] && [ "$rc" -eq 0 ]; } || { [ "$1" = falla ] && [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF -- "$3"; }; then
        ok "worktree: $2"
    else
        fail "worktree: $2 (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'
    fi
}

# Una fase en un git worktree, como los que crea Claude Code en el VPS (docs/modos.md §VPS): en .claude/worktrees/,
# desde origin/main. El main local del checkout principal se queda atrás: origin/main trae una fase ya fusionada con
# squash, en un commit que no es de ámbito protocol y tocó CLAUDE.md. La base tiene que ser origin/main.
test_worktree() {
    WT="$REPO/.claude/worktrees/demo"
    if ! { g switch -q -c merged main && printf '\nFase fusionada.\n' >> "$REPO/CLAUDE.md" \
           && g commit -q -am 'feat(demo): merged phase' && g update-ref refs/remotes/origin/main merged \
           && g switch -q main && g branch -q -D merged \
           && g worktree add -q -b phase/02-paquete/07 "$WT" origin/main; }; then
        fail 'worktree: no se pudo preparar'; return
    fi
    if out=$(sh "$WT/bin/check-docs.sh" --strict --all 2>&1); then ok 'worktree: el guardián pasa (--strict)'
    else fail 'worktree: el guardián no pasa'; printf '%s\n' "$out" | grep -E '✗|⚠' | sed 's/^/      /'; fi
    printf '\nCambio.\n' >> "$WT/.ai/project/verify.conf"
    w commit -q -am 'chore(phase-02-07): close'
    in_worktree pasa 'la protección compara con origin/main, no con el main local que va por detrás'
    printf '\nCambio.\n' >> "$WT/CLAUDE.md"
    w commit -q -am 'docs(demo): edit CLAUDE.md'
    in_worktree falla 'editar CLAUDE.md fuera de un commit (protocol) falla' 'toca CLAUDE.md'
    w commit -q --amend -m 'chore(protocol): edit CLAUDE.md'
    in_worktree pasa 'el mismo cambio en un commit chore(protocol) pasa'
}

# ── bin/protocol-feedback.sh, con un gh de mentira ──────────────────────────
# El gh del PATH apunta cada «issue create» en $GH_LOG y responde con la URL del issue siguiente, desde el 40. Las
# filas: tres por enviar (núcleo, stack y núcleo), una de proyecto, una ya enviada, una de stack con un «\|» en el
# texto y una de núcleo con un «|» suelto, sin escapar, antes de su propuesta.
# shellcheck disable=SC2016  # el stub y las filas se escriben tal cual
test_feedback() {
    printf '◆ bin/protocol-feedback.sh\n'
    d=$(fresh feedback) || { fail 'protocol-feedback: no hay una instalación limpia'; return; }
    stubs="$WORK/$KIT-gh"
    mkdir -p "$stubs"
    printf '%s\n' '#!/bin/sh' 'case "$1 $2" in' \
        '    "repo view") exit 0 ;;' \
        '    "issue create") n=$(($(wc -l < "$GH_LOG") + 40)); printf "%s\n" "$*" >> "$GH_LOG"' \
        '        echo "https://github.com/x/ai-protocol/issues/$n" ;;' \
        '    *) exit 1 ;;' \
        'esac' > "$stubs/gh"
    chmod +x "$stubs/gh"
    {
        printf '| 2 | %s | fase 01/01 | Una fricción. **Propuesta:** `cierre.md §Entrega`: otra. | núcleo | propuesta |\n' "$DATE"
        printf '| 3 | %s | persona — fase 01/01 | Del proyecto. | proyecto | propuesta |\n' "$DATE"
        printf '| 4 | %s | fase 01/01 | Ya enviada. | núcleo | enviada — ai-protocol#7 |\n' "$DATE"
        printf '| 5 | %s | fase 01/02 | Con a \\| b en el texto. | stack | propuesta |\n' "$DATE"
        printf '| 6 | %s | fase 01/03 | Un `grep -c a | grep b` imprime 1. **Propuesta:** medir `x | y` antes. | núcleo | propuesta |\n' "$DATE"
    } >> "$d/.ai/PROTOCOL.md"
    before=$(sha "$d/.ai/PROTOCOL.md")

    # Sin gh: imprime el texto de cada issue y no cambia nada.
    nogh="$WORK/$KIT-nogh"
    mkdir -p "$nogh"
    for u in awk sed cat mktemp rm dirname tail wc date tr; do ln -sf "$(command -v "$u")" "$nogh/$u"; done
    out=$(PATH="$nogh" "$(command -v sh)" "$d/bin/protocol-feedback.sh" 2>&1)
    if [ "$(sha "$d/.ai/PROTOCOL.md")" = "$before" ] && printf '%s\n' "$out" | grep -qF '[núcleo] Una fricción' \
       && printf '%s\n' "$out" | grep -qF "[$KIT] Con a | b en el texto" && printf '%s\n' "$out" | grep -qF 'nada enviado' \
       && printf '%s\n' "$out" | grep -qF 'imprime 1.' && printf '%s\n' "$out" | grep -qF 'medir `x | y` antes.'; then
        ok 'sin gh, imprime el texto de cada issue y .ai/PROTOCOL.md no cambia'
    else fail 'sin gh, no imprime los issues o cambia .ai/PROTOCOL.md:'; printf '%s\n' "$out" | sed 's/^/      /'; fi

    : > "$WORK/$KIT-gh.log"
    if out=$(PATH="$stubs:$PATH" GH_LOG="$WORK/$KIT-gh.log" sh "$d/bin/protocol-feedback.sh" 2>&1) \
       && [ "$(wc -l < "$WORK/$KIT-gh.log" | tr -d ' ')" -eq 3 ] \
       && grep -q '^| 2 | .* | núcleo | enviada — ai-protocol#40 |$' "$d/.ai/PROTOCOL.md" \
       && grep -q '^| 5 | .* | stack | enviada — ai-protocol#41 |$' "$d/.ai/PROTOCOL.md" \
       && grep -q '^| 6 | .* | núcleo | enviada — ai-protocol#42 |$' "$d/.ai/PROTOCOL.md" \
       && grep -q '^| 3 | .* | proyecto | propuesta |$' "$d/.ai/PROTOCOL.md" \
       && grep -q '^| 4 | .* | núcleo | enviada — ai-protocol#7 |$' "$d/.ai/PROTOCOL.md" \
       && grep -qF -- '--title [núcleo] Una fricción --body-file' "$WORK/$KIT-gh.log" \
       && grep -qF -- "--title [$KIT] Con a | b en el texto --body-file" "$WORK/$KIT-gh.log"; then
        ok 'un issue por fila de núcleo o stack sin enviar, que queda «enviada — ai-protocol#N»; las de proyecto y las enviadas, igual'
    else
        fail 'protocol-feedback no envía justo las filas de núcleo o stack en «propuesta»:'
        { printf '%s\n' "$out"; cat "$WORK/$KIT-gh.log"; grep '^| [0-9]' "$d/.ai/PROTOCOL.md"; } | sed 's/^/      /'
    fi
    if sh "$d/bin/check-docs.sh" --strict --all > /dev/null 2>&1; then ok 'después, el guardián pasa'
    else fail 'después de enviar, el guardián no pasa'; fi
    : > "$WORK/$KIT-gh.log"
    if PATH="$stubs:$PATH" GH_LOG="$WORK/$KIT-gh.log" sh "$d/bin/protocol-feedback.sh" 2>&1 | grep -qF 'nada que enviar' \
       && [ ! -s "$WORK/$KIT-gh.log" ]; then ok 'otra vez, no hay nada que enviar'
    else fail 'una segunda vuelta vuelve a enviar filas'; fi

    # --persona: un solo issue con lo que dice la persona al ver el PR, sin escribir ningún archivo.
    : > "$WORK/$KIT-gh.log"
    before=$(sha "$d/.ai/PROTOCOL.md")
    if out=$(PATH="$stubs:$PATH" GH_LOG="$WORK/$KIT-gh.log" sh "$d/bin/protocol-feedback.sh" --persona núcleo 01/02 'La pregunta del Paso A no dejaba elegir. Otra cosa.' 2>&1) \
       && [ "$(wc -l < "$WORK/$KIT-gh.log" | tr -d ' ')" -eq 1 ] \
       && grep -qF -- '--title [núcleo] La pregunta del Paso A no dejaba elegir --body-file' "$WORK/$KIT-gh.log" \
       && [ "$(sha "$d/.ai/PROTOCOL.md")" = "$before" ]; then
        ok '--persona abre un issue con lo que dice la persona y no cambia .ai/PROTOCOL.md'
    else fail '--persona no abre un solo issue o cambia .ai/PROTOCOL.md:'; { printf '%s\n' "$out"; cat "$WORK/$KIT-gh.log"; } | sed 's/^/      /'; fi
    : > "$WORK/$KIT-gh.log"
    if PATH="$stubs:$PATH" GH_LOG="$WORK/$KIT-gh.log" sh "$d/bin/protocol-feedback.sh" --persona todos 01/02 'x' > /dev/null 2>&1 \
       || PATH="$stubs:$PATH" GH_LOG="$WORK/$KIT-gh.log" sh "$d/bin/protocol-feedback.sh" --persona núcleo 01/02 > /dev/null 2>&1 \
       || [ -s "$WORK/$KIT-gh.log" ]; then fail '--persona acepta un alcance que no existe o un texto vacío'
    else ok '--persona exige el alcance (núcleo o stack), la fase y el texto'; fi
    out=$(PATH="$nogh" "$(command -v sh)" "$d/bin/protocol-feedback.sh" --persona stack 01/02 'Sin gh.' 2>&1)
    if [ "$(sha "$d/.ai/PROTOCOL.md")" = "$before" ] && printf '%s\n' "$out" | grep -qF "[$KIT] Sin gh" \
       && printf '%s\n' "$out" | grep -qF 'persona — fase 01/02'; then ok '--persona sin gh imprime el issue'
    else fail '--persona sin gh no imprime el issue:'; printf '%s\n' "$out" | sed 's/^/      /'; fi
}

# ── bin/protocol-upgrade.sh, con un origin local y un gh de mentira ─────────
# up_git <dir> <args de git>: git sin depender de la configuración de quien lo ejecuta.
up_git() { d=$1; shift; git -C "$d" -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }

# stub_bash <dir>: un bash de mentira en esa carpeta del PATH. `bash bin/verify.sh` (lo que corre bin/signoff.sh)
# imprime una línea y sale con $VERIFY_RC (0 por defecto); lo demás va a sh. Así se prueba la firma sin el toolchain
# del stack, y también en Alpine, que no trae bash.
# shellcheck disable=SC2016  # los $ del stub son literales
stub_bash() {
    printf '%s\n' '#!/bin/sh' \
        '[ "${1:-}" = bin/verify.sh ] && { echo "verify de mentira ${2:-}: ${VERIFY_RC:-0}"; exit "${VERIFY_RC:-0}"; }' \
        'exec sh "$@"' > "$1/bash"
    chmod +x "$1/bash"
}

# up_project <caso>: una copia de la instalación de prueba en un repo git, con un origin vacío que ya tiene su main.
# Lleva dos filas «enviada» en .ai/PROTOCOL.md: la #2 (ai-protocol#901), que resuelve el kit nuevo, y la #3, que no.
up_project() {
    p=$(fresh "up-$1") || return 1
    printf '| 2 | %s | fase 01/01 | Prueba. | núcleo | enviada — ai-protocol#901 |\n' "$DATE" >> "$p/.ai/PROTOCOL.md"
    printf '| 3 | %s | fase 01/01 | Otra. | stack | enviada — ai-protocol#90 |\n' "$DATE" >> "$p/.ai/PROTOCOL.md"
    git init -q --bare "$WORK/$KIT-up-$1.git" && git -C "$p" init -q && up_git "$p" checkout -q -b main \
        && up_git "$p" add -A && up_git "$p" commit -q -m init && up_git "$p" remote add origin "$WORK/$KIT-up-$1.git" \
        && up_git "$p" push -q -u origin main && printf '%s' "$p"
}

# upgrade <dir> <kit> [args]: bin/protocol-upgrade.sh en ese proyecto, con esa copia del kit y el gh de mentira.
# GH_CHECKS: 0 (CI en verde, por defecto), 1 (en rojo) o none (sin CI).
upgrade() {
    p=$1; k=$2; shift 2
    (cd "$p" && PATH="$WORK/$KIT-upgh:$PATH" GH_LOG="$WORK/$KIT-upgh.log" AI_PROTOCOL_DIR="$k" PROTOCOL_UPGRADE_CI_WAIT=1 \
        GIT_AUTHOR_NAME=kit GIT_AUTHOR_EMAIL=kit@example.invalid GIT_COMMITTER_NAME=kit GIT_COMMITTER_EMAIL=kit@example.invalid \
        GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=false \
        GIT_CONFIG_KEY_1=core.hooksPath GIT_CONFIG_VALUE_1=/dev/null sh bin/protocol-upgrade.sh "$@" 2>&1)
}

# worktree <dir>: «suma ruta» de cada archivo del proyecto, sin .git, que un git fetch ya cambia.
worktree() { ( cd "$1" && find . -path ./.git -prune -o -type f -print | sort | while read -r f; do printf '%s %s\n' "$(sha "$f")" "$f"; done ); }

# on_main <dir>: en main, al día con su origin.
on_main() {
    [ "$(git -C "$1" rev-parse --abbrev-ref HEAD)" = main ] \
        && [ "$(git -C "$1" rev-parse HEAD)" = "$(git -C "$1" rev-parse origin/main)" ]
}

# shellcheck disable=SC2016  # los $ de los stubs y las comillas invertidas son literales
test_upgrade() {
    printf '  ◆ bin/protocol-upgrade.sh\n'
    stack_v=$(sed -n 's/^ *"version": *"\(.*\)",*$/\1/p' "$ROOT/stacks/$KIT/stack.json")
    stack_v=${stack_v%-dev}
    mkdir -p "$WORK/$KIT-upgh"
    printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$GH_LOG"' 'case "$1 $2" in' \
        '    "pr create") echo "https://github.com/x/demo/pull/7" ;;' \
        '    "pr checks") [ "${GH_CHECKS:-0}" = none ] && { echo "no checks reported on the branch"; exit 1; }; exit "${GH_CHECKS:-0}" ;;' \
        '    "pr merge") b=$(git rev-parse --abbrev-ref HEAD); git push -q origin "$b:main" && git push -q origin --delete "$b" ;;' \
        '    *) exit 1 ;;' 'esac' > "$WORK/$KIT-upgh/gh"
    chmod +x "$WORK/$KIT-upgh/gh"
    # El upgrade firma su PR con bin/signoff.sh: el verify, de mentira; el status no se publica (el gh no sabe), y
    # la espera de la CI decide como siempre con GH_CHECKS.
    stub_bash "$WORK/$KIT-upgh"

    # El kit nuevo: una versión menor del núcleo cuyo CHANGELOG.md cita el #901, otro WORKFLOW.md y otro CLAUDE.md, y
    # su bin/protocol-upgrade.sh se distingue en lo que imprime. El mayor sube el stack a 9.0.0.
    k2="$WORK/$KIT-upkit2"
    kit_copy "$k2"
    edit "$k2/core/core.json" 's/"version": ".*"/"version": "3.99.0"/'
    awk_edit "$k2/core/CHANGELOG.md" "!d && /^## \\[/ { print \"## [3.99.0] — $DATE\\n\\n- Arreglo (#901).\\n\\n### Al actualizar un proyecto\\n\\n- Crea el script del proyecto.\\n\"; d = 1 } 1"
    printf '\nNovedad del kit.\n' >> "$k2/core/.ai/WORKFLOW.md"
    printf '\nNovedad del kit.\n' >> "$k2/core/CLAUDE.md"
    edit "$k2/core/bin/protocol-upgrade.sh" 's/^echo "◆ protocol-upgrade: /echo "◆ protocol-upgrade (kit nuevo): /'
    k3="$WORK/$KIT-upkit3"
    kit_copy "$k3"
    edit "$k3/stacks/$KIT/stack.json" 's/"version": ".*"/"version": "9.0.0"/'
    # Publicados, aunque el kit de verdad vaya con -dev mientras se trabaja en él.
    for f in "$k2/stacks/$KIT/stack.json" "$k3/core/core.json"; do edit "$f" 's/"version": "\(.*\)-dev"/"version": "\1"/'; done

    # Lo normal: versión menor, CI en verde.
    d=$(up_project merge) || { fail 'protocol-upgrade: no pude preparar el proyecto'; return; }
    : > "$WORK/$KIT-upgh.log"
    out=$(upgrade "$d" "$k2"); rc=$?
    first=$(awk '/^\|---/ { getline; print; exit }' "$d/.ai/archive/PROTOCOL.md")
    if [ "$rc" -eq 0 ] && on_main "$d" && grep -qx 'package core 3.99.0' "$d/.ai/protocol.lock" \
       && printf '%s\n' "$out" | grep -qF '◆ protocol-upgrade (kit nuevo): ' \
       && printf '%s\n' "$out" | grep -qF '◆ al actualizar un proyecto' \
       && printf '%s\n' "$out" | grep -qxF '  core 3.99.0:' && printf '%s\n' "$out" | grep -qxF '    - Crea el script del proyecto.' \
       && printf '%s\n' "$first" | grep -q "^| 2 | .* | núcleo | aplicada — kit core 3.99.0 + $KIT $stack_v |\$" \
       && ! grep -q '^| 2 |' "$d/.ai/PROTOCOL.md" && grep -q '^| 3 | .* | enviada — ai-protocol#90 |$' "$d/.ai/PROTOCOL.md" \
       && grep -q '^pr create ' "$WORK/$KIT-upgh.log" && grep -q '^pr merge ' "$WORK/$KIT-upgh.log" \
       && [ -z "$(git -C "$d" branch --list 'protocol/*')" ] && [ -z "$(git -C "$d" ls-remote --heads origin 'protocol/*')" ] \
       && sh "$d/bin/check-docs.sh" --strict --all > /dev/null 2>&1; then
        ok 'menor y con la CI en verde: lo hace la versión nueva del script, dice lo que pide «Al actualizar un proyecto», archiva la fila que resuelve, fusiona y deja main al día con origin'
    else
        fail "protocol-upgrade no fusionó el upgrade menor (salida $rc):"; { printf '%s\n' "$out"; cat "$WORK/$KIT-upgh.log"; } | sed 's/^/      /'
    fi
    out=$(upgrade "$d" "$k2"); rc=$?
    if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qF '✓ al día: core 3.99.0'; then ok 'otra vez: al día, sin hacer nada'
    else fail "una segunda vuelta no dice «al día» (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # Un proyecto que viene de antes de core 2.22.0: el upgrade fija EVIDENCE_FROM en su verify.conf (la regla de la
    # evidencia vale desde hoy), y uno que ya la tenía no lo recibe.
    if ! grep -q '^EVIDENCE_FROM=' "$d/.ai/project/verify.conf"; then ok 'un proyecto que ya traía core 2.22.0 no recibe EVIDENCE_FROM'
    else fail 'un proyecto que ya traía core 2.22.0 recibió EVIDENCE_FROM'; fi
    if ! grep -q '^CLOSE_FROM=' "$d/.ai/project/verify.conf"; then ok 'un proyecto que ya traía core 2.59.0 no recibe CLOSE_FROM'
    else fail 'un proyecto que ya traía core 2.59.0 recibió CLOSE_FROM'; fi
    d=$(up_project evidence) || return
    edit "$d/.ai/protocol.lock" 's/^package core .*/package core 2.21.0/'; up_git "$d" commit -qam old-core; up_git "$d" push -q
    : > "$WORK/$KIT-upgh.log"
    out=$(upgrade "$d" "$k2"); rc=$?
    vconf=$(git -C "$d" show "protocol/upgrade-core-3.99.0-$KIT-$stack_v:.ai/project/verify.conf" 2> /dev/null || cat "$d/.ai/project/verify.conf")
    if [ "$rc" -eq 0 ] && printf '%s\n' "$vconf" | grep -q "^EVIDENCE_FROM=$(date +%Y-%m-%d)\$" \
       && printf '%s\n' "$out" | grep -qF 'EVIDENCE_FROM='; then
        ok 'desde antes de core 2.22.0: el upgrade fija EVIDENCE_FROM en .ai/project/verify.conf'
    else fail "el upgrade no fijó EVIDENCE_FROM en un proyecto anterior a core 2.22.0 (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if printf '%s\n' "$vconf" | grep -q "^CLOSE_FROM=$(date +%Y-%m-%d)\$" && printf '%s\n' "$out" | grep -qF 'CLOSE_FROM='; then
        ok 'desde antes de core 2.59.0: el upgrade fija CLOSE_FROM en .ai/project/verify.conf'
    else fail 'el upgrade no fijó CLOSE_FROM en un proyecto anterior a core 2.59.0'; fi

    # Una versión mayor: el PR queda para la persona.
    d=$(up_project major) || return
    : > "$WORK/$KIT-upgh.log"
    out=$(upgrade "$d" "$k3"); rc=$?
    if [ "$rc" -eq 0 ] && on_main "$d" && printf '%s\n' "$out" | grep -qF 'PR abierto para revisar (versión mayor' \
       && ! grep -q '^pr merge' "$WORK/$KIT-upgh.log" && ! grep -q "package $KIT 9.0.0" "$d/.ai/protocol.lock" \
       && [ -n "$(git -C "$d" ls-remote --heads origin "protocol/upgrade-core-*-$KIT-9.0.0")" ]; then
        ok 'una versión mayor: abre el PR, no lo fusiona y vuelve a main'
    else fail "protocol-upgrade fusionó o no abrió el PR de una versión mayor (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # La CI en rojo, y un PR sin CI: no se fusiona y sale != 0.
    for c in 1 none; do
        d=$(up_project "ci-$c") || return
        : > "$WORK/$KIT-upgh.log"
        out=$(GH_CHECKS=$c upgrade "$d" "$k2"); rc=$?
        if [ "$rc" -ne 0 ] && on_main "$d" && ! grep -q '^pr merge' "$WORK/$KIT-upgh.log" \
           && printf '%s\n' "$out" | grep -qE 'la CI de .* falla|no tiene CI'; then
            if [ "$c" = 1 ]; then what='en rojo'; else what='que no existe'; fi
            ok "con la CI $what: no fusiona, lo dice, sale != 0 y vuelve a main"
        else fail "con GH_CHECKS=$c, protocol-upgrade fusionó o no lo dijo (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    done

    # Lo que para antes de tocar nada: --dry-run (sale 0), un conflicto, una fase a medias y el árbol sucio.
    for c in dry conflict busy dirty; do
        d=$(up_project "$c") || return
        case $c in
            conflict) printf '\nCambio del proyecto.\n' >> "$d/CLAUDE.md"; up_git "$d" commit -qam conflict; up_git "$d" push -q ;;
            busy)     edit "$d/.ai/STATE.md" 's/^| 02-paquete | 03 | LISTA_PARA_EJECUTAR | — |$/| 02-paquete | 03 | EN_CURSO | — |/'
                      up_git "$d" commit -qam busy; up_git "$d" push -q ;;
            dirty)    printf 'x\n' > "$d/suelto.txt" ;;
        esac
        before=$(worktree "$d"); head=$(git -C "$d" rev-parse HEAD)
        : > "$WORK/$KIT-upgh.log"
        if [ "$c" = dry ]; then out=$(upgrade "$d" "$k2" --dry-run); else out=$(upgrade "$d" "$k2"); fi
        rc=$?
        case $c in dry) want='y lo fusionaría con la CI en verde' ;; conflict) want='1 conflicto(s)' ;;
                   busy) want='hay fases a medias (02-paquete/03)' ;; dirty) want='el árbol no está limpio' ;; esac
        if [ "$c" = dry ]; then want_rc=0; else want_rc=1; fi
        if [ "$rc" -eq "$want_rc" ] && printf '%s\n' "$out" | grep -qF "$want" && [ "$(worktree "$d")" = "$before" ] \
           && [ "$(git -C "$d" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$d" branch --list 'protocol/*')" ] \
           && [ ! -s "$WORK/$KIT-upgh.log" ]; then
            ok "$c: «$want», sin tocar nada"
        else fail "$c: protocol-upgrade no paró como se espera (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    done
}

# ── bin/signoff.sh, con un origin local, un gh y un bash de mentira ─────────
# El gh apunta cada orden en $GH_LOG, responde x/demo a «repo view» y falla en «api» con GH_API=fail y en
# «workflow run» con GH_RUN=fail. El proyecto es up_project con la rama phase/x commiteada y empujada.
# signoff <dir>: bin/signoff.sh en ese proyecto, con los stubs.
signoff() {
    d=$1; shift
    (cd "$d" && PATH="$WORK/$KIT-sogh:$PATH" GH_LOG="$WORK/$KIT-sogh.log" sh bin/signoff.sh "$@" 2>&1)
}

# shellcheck disable=SC2016  # los $ del stub son literales
test_signoff() {
    printf '  ◆ bin/signoff.sh\n'
    mkdir -p "$WORK/$KIT-sogh"
    printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$GH_LOG"' 'case "$1 $2" in' \
        '    "repo view") echo x/demo ;;' \
        '    "api -X") [ "${GH_API:-ok}" = ok ] ;;' \
        '    "workflow run") [ "${GH_RUN:-ok}" = ok ] ;;' \
        '    *) exit 1 ;;' 'esac' > "$WORK/$KIT-sogh/gh"
    chmod +x "$WORK/$KIT-sogh/gh"
    stub_bash "$WORK/$KIT-sogh"

    d=$(up_project signoff) || { fail 'signoff: no pude preparar el proyecto'; return; }
    if ! { up_git "$d" switch -q -c phase/x && printf 'x\n' > "$d/x.txt" && up_git "$d" add x.txt \
           && up_git "$d" commit -q -m x; }; then
        fail 'signoff: no pude preparar la rama'; return
    fi
    log="$WORK/$KIT-sogh.log"

    # Sin la rama en origin, y luego con un commit sin empujar: no firma ni llama a gh.
    : > "$log"; out=$(signoff "$d"); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'no tiene rama en origin' && [ ! -s "$log" ]; then
        ok 'sin la rama en origin, no firma'
    else fail "sin la rama en origin, firmó o no lo dijo (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    up_git "$d" push -q -u origin phase/x
    printf 'y\n' >> "$d/x.txt"; up_git "$d" commit -q -am y
    : > "$log"; out=$(signoff "$d"); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'HEAD no es lo que hay en origin' && [ ! -s "$log" ]; then
        ok 'con un commit sin empujar, no firma'
    else fail "con un commit sin empujar, firmó o no lo dijo (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    up_git "$d" push -q
    printf 'z\n' > "$d/suelto.txt"
    : > "$log"; out=$(signoff "$d"); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'el árbol no está limpio' && [ ! -s "$log" ]; then
        ok 'con un archivo sin commitear, no firma'
    else fail "con un archivo sin commitear, firmó o no lo dijo (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    rm "$d/suelto.txt"
    sha=$(git -C "$d" rev-parse HEAD)

    # caso <VERIFY_RC> <GH_API> <GH_RUN> <salida> <en el log> <qué>
    caso() {
        : > "$log"
        out=$(VERIFY_RC=$1 GH_API=$2 GH_RUN=$3 signoff "$d"); rc=$?
        if [ "$rc" -eq "$4" ] && grep -qF -- "$5" "$log"; then ok "$6"
        else fail "$6: no (salida $rc)"; { printf '%s\n' "$out"; cat "$log"; } | sed 's/^/      /'; fi
    }
    caso 0 ok ok 0 "api -X POST repos/x/demo/statuses/$sha -f state=success -f context=verify" \
        'verify en verde: publica «verify» success en el commit empujado'
    : > "$log"; out=$(signoff "$d" --fast); rc=$?
    if [ "$rc" -eq 0 ] && grep -qF -- "statuses/$sha -f state=success -f context=verify -f description=bin/verify.sh --fast local" "$log"; then
        ok '--fast: firma el verify barato y lo dice en el status'
    else fail "--fast: no firmó como se espera (salida $rc):"; { printf '%s\n' "$out"; cat "$log"; } | sed 's/^/      /'; fi
    out=$(signoff "$d" --otra); rc=$?
    if [ "$rc" -eq 2 ]; then ok 'un argumento desconocido: sale 2'; else fail "un argumento desconocido salió $rc"; fi
    caso 1 ok ok 1 "api -X POST repos/x/demo/statuses/$sha -f state=failure -f context=verify" \
        'verify en rojo: publica «verify» failure y sale 1'
    caso 0 fail ok 0 'workflow run verify.yml --ref phase/x' \
        'sin poder publicar el status: lanza verify.yml en la CI sobre la rama'
    caso 0 fail fail 3 'workflow run verify.yml --ref phase/x' \
        'sin status ni CI: sale 3'
    if printf '%s\n' "$out" | grep -qF 'gh workflow run verify.yml --ref phase/x'; then ok 'y dice la orden que falta'
    else fail 'sin status ni CI, no dice la orden que falta'; fi

    # El sello (bin/verify-seal.sh): sin él, todo; con él, sólo lo que no son documentos invalida.
    seal() { (cd "$d" && sh bin/verify-seal.sh "$@" 2>&1); }
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 1 ] && [ "$out" = full ]; then ok 'sin sello, el alcance es todo'
    else fail "sin sello, el alcance no fue «full» (salida $rc): $out"; fi
    seal write; out=$(seal scope); rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "docs $(git -C "$d" rev-parse --short HEAD)" ]; then ok 'con el sello y sin cambios, sólo documentos'
    else fail "con el sello y sin cambios, el alcance fue «$out» (salida $rc)"; fi
    mkdir -p "$d/docs/x" "$d/evidence"
    printf 'n\n' > "$d/docs/x/n.md"; printf 'n\n' > "$d/evidence/e.txt"; printf 'n\n' >> "$d/README.md"
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 0 ]; then ok 'un documento nuevo, uno editado y evidencia no invalidan el sello'
    else fail "cambiar documentos invalidó el sello: $out"; fi
    printf 'c\n' > "$d/suelto.js"
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 1 ]; then ok 'un archivo no versionado fuera de los documentos invalida el sello'
    else fail 'un archivo suelto de código no invalidó el sello'; fi
    rm "$d/suelto.js"
    printf 'MIN_TESTS=1\n' >> "$d/.ai/project/verify.conf"
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 1 ]; then ok 'cambiar .ai/project/verify.conf (la baseline) invalida el sello'
    else fail 'cambiar verify.conf no invalidó el sello'; fi
    up_git "$d" checkout -q .ai/project/verify.conf
    printf 'q\n' >> "$d/x.txt"
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 1 ]; then ok 'cambiar un archivo de código invalida el sello'
    else fail 'cambiar código no invalidó el sello'; fi
    up_git "$d" checkout -q x.txt
    # El sello v2: con las métricas del verde, un umbral de verify.conf que ese verde cumple no lo invalida.
    conf="$d/.ai/project/verify.conf"
    cp "$conf" "$WORK/$KIT-conf"
    printf 'MAX_X=4\n' >> "$conf"
    seal write MIN_TESTS=5 MAX_X=3
    # umbral <líneas que se añaden a verify.conf> <salida esperada> <qué>
    umbral() {
        cp "$WORK/$KIT-conf" "$conf"; printf 'MAX_X=4\n%s' "$1" >> "$conf"
        out=$(seal scope); rc=$?
        if [ "$rc" -eq "$2" ]; then ok "$3"; else fail "$3: no ($out, salida $rc)"; fi
    }
    umbral ''                          0 'el sello con métricas vale con los umbrales de siempre'
    umbral 'MIN_TESTS=5   # sube'      0 'subir MIN_TESTS hasta los tests sellados no invalida el sello'
    umbral 'MIN_TESTS=6'               1 'MIN_TESTS por encima de los tests sellados invalida el sello'
    umbral 'MAX_X=3'                   0 'bajar un MAX_* hasta lo sellado no invalida el sello'
    umbral 'MAX_X=2'                   1 'un MAX_* por debajo de lo sellado invalida el sello'
    umbral 'CONTRACT_SPEC=otro.json'   1 'cambiar una línea de verify.conf que no es un umbral invalida el sello'
    umbral 'PEST_PARALLEL=1'           1 'activar PEST_PARALLEL en verify.conf invalida el sello: la suite corre otra vez'
    umbral 'MIN_TESTS=${Y:-5}'         1 'un umbral que no es un número literal invalida el sello'
    if [ "$(seal metrics)" = 'MIN_TESTS=5 MAX_X=3' ]; then ok 'metrics imprime las métricas del sello'
    else fail "metrics no imprime las métricas del sello: $(seal metrics)"; fi
    printf '%s HEAD\n' "$(seal tree)" > "$d/.git/verify-green"
    out=$(seal scope); rc=$?
    if [ "$rc" -eq 1 ]; then ok 'un sello del formato anterior no vale: el siguiente verify corre todo'
    else fail "un sello del formato anterior valió: $out"; fi
    cp "$WORK/$KIT-conf" "$conf"
    seal write
    # La firma de un commit que sólo trae documentos lo dice en el status.
    up_git "$d" add -A && up_git "$d" commit -q -m docs && up_git "$d" push -q
    sha=$(git -C "$d" rev-parse HEAD)
    : > "$log"; out=$(signoff "$d"); rc=$?
    if [ "$rc" -eq 0 ] && grep -qF -- "statuses/$sha" "$log" && grep -qF -- 'reutiliza el verde de' "$log"; then
        ok 'la firma de un commit sólo de documentos dice «reutiliza el verde»'
    else fail "la firma de un commit sólo de documentos no lo dijo (salida $rc):"; { printf '%s\n' "$out"; cat "$log"; } | sed 's/^/      /'; fi
}

# ── bin/verify.sh sin node_modules/: falla al empezar, no se queda esperando a un «npx» que pregunta ─────
test_verify_deps() {
    printf '  ◆ bin/verify.sh: --related y sin node_modules/\n'
    d=$(fresh nodeps) || { fail 'verify sin node_modules: no pude preparar el proyecto'; return; }
    # --related <rev>: un <rev> que no existe, o sin valor, sale 2 con el uso antes de hacer nada (la parte que corre los tests
    # relacionados —«nada que probar» con --related HEAD— necesita node_modules/ o vendor/: la CI de los e2e).
    t=''; command -v timeout > /dev/null 2>&1 && t='timeout 30'
    # shellcheck disable=SC2086  # $t es vacío o «timeout 30»
    out=$(cd "$d" && $t sh bin/verify.sh --related no-existe-ni-de-broma < /dev/null 2>&1); rc=$?
    # shellcheck disable=SC2086
    out2=$(cd "$d" && $t sh bin/verify.sh --related < /dev/null 2>&1); rc2=$?
    if [ "$rc" -eq 2 ] && [ "$rc2" -eq 2 ] && printf '%s\n' "$out" | grep -qF 'uso: bash bin/verify.sh'; then
        ok 'verify.sh --related con una revisión que no existe (o sin ella) sale 2 con el uso'
    else fail "verify.sh --related no-existe: salida $rc/$rc2: $out"; fi
    case "$KIT" in nextjs|expo) ;; *) return 0 ;; esac
    # related_gate (la función, extraída tal cual) con un npx de mentira: sin cambios, «nada que probar»; con un .ts, lo pasa a la herramienta.
    rg=$WORK/$KIT-related; mkdir -p "$rg" && cd "$rg" && git init -q -b main . \
        && git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false commit -q --allow-empty -m base \
        && sed -n '/^related_gate() {/,/^}/p' "$d/bin/verify.sh" > rg.sh
    npx() { printf 'npx %s\n' "$*"; }
    # shellcheck disable=SC2034  # RELATED lo lee related_gate
    RELATED=HEAD
    # shellcheck disable=SC1091  # rg.sh se genera arriba
    . ./rg.sh
    o1=$(related_gate)
    mkdir -p src && printf 'x\n' > src/a.ts && printf 'x\n' > README.md && git add -A \
        && git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false commit -q -m 'feat: a'
    # shellcheck disable=SC2034  # RELATED lo lee related_gate
    RELATED=HEAD~1; o2=$(related_gate)
    mkdir -p bin tests/bin && printf '#!/bin/sh\n' > bin/e2e-services.sh && printf 'x\n' > tests/bin/e2e-services.test.ts && git add -A \
        && git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false commit -q -m 'test: bin script'
    printf '# change\n' >> bin/e2e-services.sh && git add -A \
        && git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false commit -q -m 'fix: e2e-services'
    # shellcheck disable=SC2034  # RELATED lo lee related_gate
    RELATED=HEAD~1; o3=$(related_gate)
    unset -f npx; cd "$ROOT" || true
    if [ "$o1" = 'sin archivos de código: nada que probar' ] && printf '%s\n' "$o2" | grep -qE '^npx (--no-install jest --ci --passWithNoTests --findRelatedTests|vitest related) src/a\.ts( --run --reporter=dot --passWithNoTests)?$' \
        && ! printf '%s\n' "$o2" | grep -q README; then
        ok 'verify.sh --related: sin archivos de código, «nada que probar»; con un .ts, sólo ese archivo va a la herramienta de tests relacionados'
    else fail "verify.sh related_gate: «$o1» / «$o2»"; fi
    if printf '%s\n' "$o3" | grep -qE '^npx (--no-install jest --ci --passWithNoTests --runTestsByPath|vitest run) tests/bin/e2e-services\.test\.ts( --reporter=dot --passWithNoTests)?$'; then
        ok 'verify.sh --related: un cambio en bin/<script>.sh ejecuta tests/bin/<script>.test.*'
    else fail "verify.sh related_gate bin/: «$o3»"; fi
    rm -rf "$d/node_modules"
    # shellcheck disable=SC2086  # $t es vacío o «timeout 30»
    out=$(cd "$d" && $t sh bin/verify.sh --fast < /dev/null 2>&1); rc=$?
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'falta node_modules/'; then
        ok 'sin node_modules/, verify.sh falla al empezar y dice «npm ci»'
    else fail "sin node_modules/, verify.sh no falló al empezar (salida $rc):"; printf '%s\n' "$out" | tail -n 5 | sed 's/^/      /'; fi
    # shellcheck disable=SC2086
    out=$(cd "$d" && $t sh bin/contract.sh --check < /dev/null 2>&1); rc=$?
    if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then ok 'sin node_modules/, contract.sh --check falla sin descargar ni esperar'
    else fail "sin node_modules/, contract.sh --check no terminó (salida $rc)"; fi
}

# ── bin/sync-main.sh, con un origin local y un gh de mentira ───────────────
# sync_project <caso>: up_project con la rama phase/x commiteada y empujada, que es la del PR.
sync_project() {
    p=$(up_project "sync-$1") || return 1
    up_git "$p" switch -q -c phase/x && printf 'x\n' > "$p/x.txt" && up_git "$p" add x.txt \
        && up_git "$p" commit -q -m x && up_git "$p" push -q -u origin phase/x && printf '%s' "$p"
}

# sync <dir> [args]: bin/sync-main.sh en ese proyecto, con el gh de mentira. La punta del PR es la de origin/phase/x.
# GH_PR: merged (por defecto), open, closed o none (la rama no tiene PR). GH_MERGE_AT: la consulta del PR en la que
# se fusiona (1 por defecto: ya lo estaba). GH_CHECKS: la salida de «gh pr checks» (0 verde, 1 rojo, 8 en marcha).
sync() {
    p=$1; shift
    rm -f "$WORK/$KIT-syncgh.n"
    (cd "$p" && PATH="$WORK/$KIT-syncgh:$PATH" GH_LOG="$WORK/$KIT-syncgh.log" GH_N="$WORK/$KIT-syncgh.n" \
        GH_SHA=$(git rev-parse origin/phase/x) \
        SYNC_MAIN_POLL=0 sh bin/sync-main.sh "$@" 2>&1)
}

# shellcheck disable=SC2016  # los $ del stub son literales
test_sync() {
    printf '  ◆ bin/sync-main.sh\n'
    mkdir -p "$WORK/$KIT-syncgh"
    printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$GH_LOG"' 'case "$1 $2" in' \
        '    "pr view") [ "${GH_PR:-merged}" = none ] && exit 1' \
        '        n=$(( $(cat "$GH_N" 2> /dev/null || echo 0) + 1 )); echo "$n" > "$GH_N"; s=OPEN' \
        '        case ${GH_PR:-merged} in closed) s=CLOSED ;;' \
        '            merged) [ "$n" -ge "${GH_MERGE_AT:-1}" ] && git push -q origin "$GH_SHA:refs/heads/main" && s=MERGED ;; esac' \
        '        printf "number=7\nstate=%s\nbase=main\nhead=phase/x\nsha=%s\nurl=https://github.com/x/demo/pull/7\n" "$s" "$GH_SHA" ;;' \
        '    "pr checks") exit "${GH_CHECKS:-0}" ;;' \
        '    *) exit 1 ;;' 'esac' > "$WORK/$KIT-syncgh/gh"
    chmod +x "$WORK/$KIT-syncgh/gh"

    # Ya fusionado: a main, al día, sin la rama del PR. Y otra vez, ya en main: sólo la pone al día.
    d=$(sync_project merged) || { fail 'sync-main: no pude preparar el proyecto'; return; }
    out=$(sync "$d"); rc=$?
    if [ "$rc" -eq 0 ] && on_main "$d" && [ -f "$d/x.txt" ] && [ -z "$(git -C "$d" branch --list phase/x)" ] \
       && printf '%s\n' "$out" | grep -qF '✓ sync-main: main en ' && printf '%s\n' "$out" | grep -qF 'Fase activa: '; then
        ok 'con el PR fusionado: main al día con origin, sin la rama del PR, y dice la fase activa'
    else fail "sync-main no dejó main al día tras el merge (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    out=$(sync "$d"); rc=$?
    if [ "$rc" -eq 0 ] && on_main "$d"; then ok 'otra vez, ya en main: al día'
    else fail "en main, sync-main no terminó al día (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # --wait: espera a que la CI pase y la persona lo fusione.
    d=$(sync_project wait) || return
    out=$(GH_MERGE_AT=3 sync "$d" --wait 1); rc=$?
    if [ "$rc" -eq 0 ] && on_main "$d" && printf '%s\n' "$out" | grep -qF 'CI en verde: falta que lo fusiones'; then
        ok '--wait: espera a la CI y al merge, y deja main al día'
    else fail "con --wait, sync-main no esperó al merge (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # La rama local con un commit que el PR no llevó: main al día, pero la rama se queda.
    d=$(sync_project extra) || return
    up_git "$d" commit -q --allow-empty -m extra
    out=$(sync "$d"); rc=$?
    if [ "$rc" -eq 0 ] && on_main "$d" && [ -n "$(git -C "$d" branch --list phase/x)" ] \
       && printf '%s\n' "$out" | grep -qF 'tiene commits que el PR no llevó'; then
        ok 'una rama con commits que el PR no llevó: main al día y la rama se queda'
    else fail "sync-main borró una rama con commits sin fusionar (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # La base sacada en otro worktree (la nube): no se puede cambiar a ella; HEAD suelto en origin/main, sale 0.
    d=$(sync_project wt) || return
    git -C "$d" worktree add -q "$WORK/$KIT-sync-wt-main" main
    out=$(sync "$d"); rc=$?
    if [ "$rc" -eq 0 ] && [ "$(git -C "$d" rev-parse --abbrev-ref HEAD)" = HEAD ] \
       && [ "$(git -C "$d" rev-parse HEAD)" = "$(git -C "$d" rev-parse origin/main)" ] \
       && [ -z "$(git -C "$d" branch --list phase/x)" ] \
       && printf '%s\n' "$out" | grep -qF '✓ sync-main: main en ' && printf '%s\n' "$out" | grep -qF 'está sacada en'; then
        ok 'con la base sacada en otro worktree: HEAD suelto en origin/main, sin la rama del PR, sale 0'
    else fail "sync-main falló con la base en otro worktree (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    git -C "$d" worktree remove --force "$WORK/$KIT-sync-wt-main" 2> /dev/null

    # Una rama de worktree sin PR, limpia y ancestro de origin/main: se adelanta, sin cambiar de rama; sale 0.
    d=$(sync_project nopr) || return
    up_git "$d" switch -q main && up_git "$d" switch -q -c worktree-s
    up_git "$d" push -q origin phase/x:refs/heads/main 2> /dev/null
    out=$(GH_PR=none sync "$d"); rc=$?; unset GH_PR
    if [ "$rc" -eq 0 ] && [ "$(git -C "$d" rev-parse --abbrev-ref HEAD)" = worktree-s ] \
       && [ "$(git -C "$d" rev-parse HEAD)" = "$(git -C "$d" rev-parse origin/main)" ] \
       && printf '%s\n' "$out" | grep -qF 'sin PR: avanzada'; then
        ok 'una rama de worktree sin PR y limpia: se adelanta a origin/main, no cambia de rama, sale 0'
    else fail "sync-main no adelantó la rama de worktree sin PR (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    # Lo que no toca nada: sin fusionar (3), la CI en rojo esperando, cerrado sin fusionar, sin PR, cambios sin
    # commitear y un main local que no avanza en línea recta (1).
    for c in open red closed none dirty diverged; do
        d=$(sync_project "$c") || return
        export GH_PR=merged GH_CHECKS=0 GH_MERGE_AT=1
        args=''
        case $c in
            open)     GH_PR=open ;;
            red)      GH_PR=open GH_CHECKS=1 args=--wait ;;
            closed)   GH_PR=closed ;;
            none)     GH_PR=none ;;
            dirty)    printf 'y\n' >> "$d/x.txt" ;;
            diverged) up_git "$d" switch -q main; up_git "$d" commit -q --allow-empty -m local; up_git "$d" switch -q phase/x ;;
        esac
        before=$(worktree "$d"); head=$(git -C "$d" rev-parse HEAD)
        # shellcheck disable=SC2086  # args vacío o una palabra
        out=$(sync "$d" $args); rc=$?
        case $c in open) want='sigue sin fusionar'; want_rc=3 ;; red) want='la CI del PR #7 falla'; want_rc=1 ;;
                   closed) want='se cerró sin fusionar'; want_rc=1 ;; none) want='no tiene PR'; want_rc=1 ;;
                   dirty) want='cambios sin commitear'; want_rc=1 ;; diverged) want='no avanza en línea recta'; want_rc=1 ;; esac
        if [ "$rc" -eq "$want_rc" ] && printf '%s\n' "$out" | grep -qF "$want" && [ "$(worktree "$d")" = "$before" ] \
           && [ "$(git -C "$d" rev-parse HEAD)" = "$head" ] && [ -n "$(git -C "$d" branch --list phase/x)" ]; then
            ok "$c: «$want», sale $want_rc y no toca la rama"
        else fail "$c: sync-main no paró como se espera (salida $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
        unset GH_PR GH_CHECKS GH_MERGE_AT
    done
}

# ── bin/verify-lib.sh: los gates de un lote a la vez, su salida en orden, el log entero de uno en rojo ─────────
# Un repo con la librería, el sello y un bin/verify.sh de prueba: «a» espera la marca que deja «b» (en un lote en
# paralelo la encuentra; uno detrás de otro, no), «b» deja además una métrica, y «análisis» imprime 100 líneas y
# sale con $ROJO.
# shellcheck disable=SC2016  # el bin/verify.sh de prueba se escribe tal cual
test_verify_lib() {
    printf '◆ bin/verify-lib.sh\n'
    d="$WORK/verify-lib"
    mkdir -p "$d/bin" "$d/.ai/project"
    cp "$ROOT/core/bin/verify-lib.sh" "$ROOT/core/bin/verify-seal.sh" "$d/bin/"
    printf 'MIN_TESTS=0\n' > "$d/.ai/project/verify.conf"
    printf '%s\n' '#!/bin/sh' 'cd "$(dirname "$0")/.." || exit 1' '. ./.ai/project/verify.conf' '. ./bin/verify-lib.sh' \
        'verify_init "$@"' \
        'espera() { i=0; while [ ! -f "$TMPD/b.done" ] && [ "${ESPERA:-1}" = 1 ]; do i=$((i + 1)); [ "$i" -le 3 ] || { echo "b no llegó"; return 1; }; sleep 1; done; echo "a: hecho"; }' \
        'marca() { : > "$TMPD/b.done"; metric MIN_TESTS 7; echo "b: hecho"; }' \
        'largo() { n=1; while [ "$n" -le 100 ]; do echo "línea $n"; n=$((n + 1)); done; return "${ROJO:-0}"; }' \
        "run 'a' espera" "run 'b' marca" 'flush' "run 'análisis' largo" 'verify_finish' > "$d/bin/verify.sh"
    if ! { git -C "$d" init -q && up_git "$d" add -A && up_git "$d" commit -q -m init; }; then
        fail 'verify-lib: no pude preparar el repo'; return
    fi
    vl() { v=$1; shift; (cd "$v" && sh bin/verify.sh "$@" 2>&1); }
    # en_orden <salida> <gate…>: los «▸ <gate>» aparecen en ese orden.
    en_orden() {
        o=$1; shift; prev=0
        for g in "$@"; do
            at=$(printf '%s\n' "$o" | grep -nxF "▸ $g" | head -n 1 | cut -d: -f1)
            [ -n "$at" ] && [ "$at" -gt "$prev" ] || return 1
            prev=$at
        done
    }
    logs=$(cd "$d" && git rev-parse --absolute-git-dir)/verify-logs
    out=$(VERIFY_JOBS=2 ROJO=1 vl "$d"); rc=$?
    printf '%s\n' "$out" > "$WORK/verify-lib.out"
    if ! gate_fails "$WORK/verify-lib.out" a && ! gate_fails "$WORK/verify-lib.out" b && en_orden "$out" a b análisis; then
        ok 'los gates de un lote corren a la vez y se imprimen en el orden en que se lanzaron'
    else fail 'el lote no corrió en paralelo o no salió en orden:'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qx '  │ línea 15' && printf '%s\n' "$out" | grep -qx '  │ línea 76' \
       && printf '%s\n' "$out" | grep -qx '  │ línea 100' && ! printf '%s\n' "$out" | grep -qx '  │ línea 50' \
       && printf '%s\n' "$out" | grep -qxF "  │ log completo: $logs/analisis.log" \
       && [ "$(wc -l < "$logs/analisis.log")" -eq 100 ] && [ -z "$(git -C "$d" status --porcelain)" ]; then
        ok 'un gate en rojo: 15 + 25 líneas en la consola y el log entero en .git/verify-logs/, sin ensuciar git status'
    else fail 'un gate en rojo no dejó su log entero o la consola no lo compactó:'; printf '%s\n' "$out" | tail -n 12 | sed 's/^/      /'; fi
    if printf '%s\n' "$out" | sed -n '/^Gates en rojo:$/,$p' | grep -qxF '▸ análisis'; then ok 'el resumen del final nombra el gate en rojo'
    else fail 'el resumen del final no nombra el gate en rojo'; fi
    out=$(VERIFY_JOBS=2 vl "$d"); rc=$?
    if [ "$rc" -eq 0 ] && [ ! -e "$logs/analisis.log" ] && [ "$(cd "$d" && sh bin/verify-seal.sh metrics)" = 'MIN_TESTS=7' ]; then
        ok 'un verde completo vacía verify-logs/ y sella la métrica que dejó un gate en paralelo'
    else fail "el verde no vació verify-logs/ o no selló la métrica (salida $rc)"; printf '%s\n' "$out" | tail -n 5 | sed 's/^/      /'; fi
    out=$(VERIFY_JOBS=1 ESPERA=0 vl "$d" --all); rc=$?
    if [ "$rc" -eq 0 ] && en_orden "$out" a b análisis && ! printf '%s\n' "$out" | grep -q 'en paralelo'; then
        ok 'con VERIFY_JOBS=1, uno detrás de otro'
    else fail "con VERIFY_JOBS=1 no corrió uno detrás de otro (salida $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    wt="$WORK/verify-lib-wt"
    if up_git "$d" worktree add -q -b wt "$wt" 2> /dev/null; then
        out=$(VERIFY_JOBS=2 ROJO=1 vl "$wt")
        wlogs=$(cd "$wt" && git rev-parse --git-path verify-logs)
        if [ -f "$wlogs/analisis.log" ] && printf '%s\n' "$wlogs" | grep -q '/worktrees/' \
           && printf '%s\n' "$out" | grep -qxF "  │ log completo: $wlogs/analisis.log" && [ -z "$(git -C "$wt" status --porcelain)" ]; then
            ok 'en un git worktree, el log va a su propio directorio de git'
        else fail "en un git worktree, el log no fue a $wlogs"; printf '%s\n' "$out" | tail -n 5 | sed 's/^/      /'; fi
    else fail 'verify-lib: no pude crear el worktree'; fi
    # Lock por worktree (#375): rechaza un segundo verify.sh mientras otro corre en el mismo worktree y reclama un lock huérfano.
    lockd=$(cd "$d" && git rev-parse --absolute-git-dir)/verify.lock
    mkdir -p "$lockd" && printf '%s\n' "$$" > "$lockd/pid"
    out=$(VERIFY_JOBS=1 ESPERA=0 vl "$d" --all); rc=$?
    if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q 'ya hay otro bin/verify.sh en ejecución' && [ -d "$lockd" ]; then
        ok 'el lock por worktree rechaza un segundo verify.sh mientras otro sigue vivo y no borra su lock'
    else fail "el lock por worktree no rechazó una ejecución concurrente (salida $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if [ -d "$wt" ]; then
        out=$(VERIFY_JOBS=1 ESPERA=0 vl "$wt" --all); rc=$?
        if [ "$rc" -eq 0 ]; then ok 'un worktree distinto usa su propio lock y no queda bloqueado por otro worktree'
        else fail "un worktree distinto quedó bloqueado por el lock de otro (salida $rc)"; printf '%s\n' "$out" | tail -n 5 | sed 's/^/      /'; fi
    fi
    printf '999999\n' > "$lockd/pid"
    out=$(VERIFY_JOBS=1 ESPERA=0 vl "$d" --all); rc=$?
    if [ "$rc" -eq 0 ] && [ ! -d "$lockd" ]; then
        ok 'un lock huérfano (PID muerto) se reclama automáticamente y se limpia al salir'
    else fail "un lock huérfano no se reclamó o no se limpió (salida $rc)"; printf '%s\n' "$out" | tail -n 5 | sed 's/^/      /'; fi
}

# ── bin/verify.sh de laravel: la suite con Pest --parallel, opcional (PEST_PARALLEL, PEST_PROCESSES) ─────────
# tests_gate, extraído tal cual, con un Pest de mentira que imprime sus argumentos y el resumen de Pest: con
# --parallel, el mismo «Tests:» y debajo «ESC[1A  Parallel: N processes».
# shellcheck disable=SC2016  # el stub y la orden se escriben tal cual
test_pest_args() {
    [ "$KIT" = laravel ] || return 0
    printf '  ◆ bin/verify.sh: la suite con Pest --parallel\n'
    d="$WORK/$KIT-pest"
    mkdir -p "$d/vendor/bin"
    sed -n '/^tests_gate() {/,/^}/p' "$BASE/bin/verify.sh" > "$d/gate.sh"
    printf '%s\n' '#!/bin/sh' 'echo "ARGS: $*"' 'printf "\n  Tests:    2345 passed (6789 assertions)\n  Duration: 1.00s\n\n"' \
        'case " $* " in *" --parallel "*) printf "\033[1A  Parallel: 2 processes\n\n" ;; esac' > "$d/vendor/bin/pest"
    chmod +x "$d/vendor/bin/pest"
    # pest_gate <PEST_PARALLEL> <PEST_PROCESSES> <argumentos esperados> <qué>
    pest_gate() {
        out=$(cd "$d" && TMPD=$d MIN_TESTS=2345 PEST_PARALLEL=$1 PEST_PROCESSES=$2 \
            sh -c '. ./gate.sh; metric() { echo "métrica $1=$2"; }; tests_gate' 2>&1); rc=$?
        if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -qx "ARGS: $3" && printf '%s\n' "$out" | grep -qx 'tests: 2345 (mínimo 2345)' \
           && printf '%s\n' "$out" | grep -qx 'métrica MIN_TESTS=2345'; then ok "$4"
        else fail "$4: no (salida $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    }
    pest_gate 0 '' '--colors=never'                          'por defecto, la suite en serie, y su conteo es la métrica que se sella'
    pest_gate 1 '' '--colors=never --parallel'               'PEST_PARALLEL=1: pest --parallel, y el conteo se lee igual con «Parallel: N processes» debajo'
    pest_gate 0 3  '--colors=never --parallel --processes=3' 'PEST_PROCESSES=3: --parallel --processes=3'
}

# ── tests/structure.sh, frente a un fallo de cada chequeo ───────────────────
# breaks <caso> <texto que structure.sh tiene que imprimir>: en una copia limpia del repo, mete el defecto.
breaks() { case_job breaks_now "$@"; }
# shellcheck disable=SC2016  # las comillas invertidas son literales
breaks_now() {
    d="$WORK/structure-$1"
    kit_copy "$d"
    (
        cd "$d" || exit 1
        case "$1" in
            listado)   printf 'x\n' > stacks/laravel/extra.md ;;
            capas)     cp core/AGENTS.md stacks/nextjs/AGENTS.md
                       edit stacks/nextjs/stack.json 's#^  "files": \[$#  "files": [\n    "AGENTS.md",#' ;;
            gates)     edit stacks/nextjs/bin/verify.sh "s/^run 'tipos'/run 'types'/" ;;
            flush)     edit stacks/nextjs/bin/verify.sh '/^ *flush$/d' ;;
            stacks)    printf '\nVer `phpstan.neon`.\n' >> stacks/nextjs/.ai/RULES.md ;;
            nucleo)    printf '\nVer `docs/vendor/INDEX.md`.\n' >> core/CLAUDE.md ;;
            permisos)  edit stacks/nextjs/.claude/settings.json 's/"Bash(gh pr edit \*)", //' ;;
            worktree)  edit stacks/laravel/.claude/settings.json 's/"Bash(git worktree list\*)", //' ;;
            feedback)  edit stacks/laravel/.claude/settings.json 's/"Bash(sh bin\/protocol-feedback.sh\*)", //' ;;
            e2e)       edit stacks/nextjs/.claude/settings.json 's/"Bash(sh bin\/e2e-services.sh\*)", //' ;;
            signoff)   edit stacks/laravel/.claude/settings.json 's/"Bash(sh bin\/signoff.sh)", //' ;;
            status)    edit stacks/nextjs/.claude/settings.json 's/"Bash(gh api \*statuses\*)", //' ;;
            moved)     edit stacks/nextjs/stack.json 's#"vitest.config.ts vitest.config.mts"#"vitest.config.ts vitest.config.mjs"#' ;;
            hooks)     edit stacks/laravel/.claude/settings.json 's/"timeout": 5,/"timeout": 6,/' ;;
            hookwrap)  edit stacks/nextjs/.claude/settings.json 's/\[ ! -f \\"\$f\\" \] || sh \\"\$f\\" --resumen/sh \\"\$f\\" --resumen/' ;;
            hooksecr)  edit stacks/expo/.claude/settings.json 's/"Edit(\.\/credentials.json)", //' ;;
            hookdeny)  edit stacks/nextjs/.claude/settings.json 's/"Read(\.\/\.env)"/"Read(.\/.env*)"/' ;;
            plan-allow) edit stacks/laravel/.claude/settings.json 's/"Bash(sh bin\/check-plan.sh\*)", //' ;;
            plan-core) edit core/core.json '/"bin\/check-plan.sh",/d' ;;
            route-allow) edit stacks/laravel/.claude/settings.json 's/"Bash(sh bin\/review-route.sh\*)", //' ;;
            route-core) edit core/core.json '/"bin\/review-route.sh",/d' ;;
            route-cita) edit core/.claude/skills/review/SKILL.md 's/bin\/review-route\.sh/bin\/otro.sh/' ;;
            medidor-modelo) edit core/.claude/agents/medidor.md 's/^model: sonnet$/model: opus/' ;;
            medidor-agent) edit core/.claude/agents/medidor.md 's/^tools: Read, /tools: Agent, Read, /' ;;
            plan-explorer) edit core/.claude/skills/plan-phase/SKILL.md 's/`explorer`/`buscador`/g' ;;
            plan-ambito) edit core/.claude/skills/plan-phase/SKILL.md 's/Si \*\*estrena\*\* uno/si **estrena** un ámbito, su/' ;;
            route-contrato) edit core/.claude/skills/review/SKILL.md 's/sea cual sea el contrato de la fase/también en una fase `CAMBIO AUTORIZADO`/' ;;
            ruta-sin)  edit stacks/nextjs/.claude/rules/tests.md '/^paths:$/d' ;;
            ruta-tema) rm stacks/laravel/.claude/rules/rendimiento.md ;;
            ruta-imp)  printf '@../../.ai/rules/tests.md\n' >> stacks/expo/.claude/rules/tests.md ;;
            suelta)    edit core/.claude/skills/phase/cierre.md 's/^1\. `git push -u origin <rama de la fase>`/1. `git push -u origin <rama de la fase> \&\& gh pr view`/' ;;
        esac
    )
    if ! out=$(sh "$d/tests/structure.sh" 2>&1) && printf '%s\n' "$out" | grep -qF -- "$2"; then ok "$1: $2"
    else fail "$1: structure.sh no dijo «$2»"; printf '%s\n' "$out" | grep '✗' | sed 's/^/      /'; fi
}

# ── Los workflows que firman un PR publican su status: un workflow_dispatch no deja nada en el PR ─────────
# shellcheck disable=SC2016  # el ${{ }} es el de GitHub Actions, literal
test_ci_status() {
    printf '◆ workflows que dejan el check del PR\n'
    for pair in 'stacks/nextjs/.github/workflows/verify.yml verify' 'stacks/laravel/.github/workflows/verify.yml verify' \
                'stacks/expo/.github/workflows/verify.yml verify' \
                '.github/workflows/kit.yml kit'; do
        # shellcheck disable=SC2086  # «archivo contexto», partido a propósito
        set -- $pair
        if grep -q '^  statuses: write$' "$ROOT/$1" && grep -qF "github.event_name == 'workflow_dispatch'" "$ROOT/$1" \
           && grep -qF "context=$2" "$ROOT/$1" && grep -q 'if: \${{ always()' "$ROOT/$1"; then
            ok "$1: publica el status «$2» al acabar, también en rojo, sólo si lo lanzó la firma"
        else fail "$1: no publica el status «$2» del commit (statuses: write, always() y workflow_dispatch)"; fi
    done
}

test_structure() {
    printf '◆ tests/structure.sh\n'
    if sh "$ROOT/tests/structure.sh" > /dev/null 2>&1; then ok 'pasa sobre el repo'; else fail 'no pasa sobre el repo'; fi
    breaks listado 'stacks/laravel/extra.md no está en stack.json'
    breaks capas   'stacks/nextjs/AGENTS.md ya lo trae el núcleo'
    breaks gates   'corre el gate «types», que stack.json no declara'
    breaks flush   'stacks/nextjs/bin/verify.sh: el gate «docs» no tiene un flush detrás antes de verify_finish'
    breaks stacks  'cita «phpstan.neon», que es de otro stack'
    breaks nucleo  'cita «docs/vendor/INDEX.md», que no traen todos los stacks'
    breaks permisos 'stacks/nextjs/.claude/settings.json no permite «gh pr edit --body-file'
    breaks worktree 'stacks/laravel/.claude/settings.json no permite «git worktree list --porcelain», que pide core/.claude/skills/phase/SKILL.md'
    breaks feedback 'stacks/laravel/.claude/settings.json no permite «sh bin/protocol-feedback.sh», que pide core/.claude/skills/phase/cierre.md'
    breaks e2e      'stacks/nextjs/.claude/settings.json no permite «sh bin/e2e-services.sh up», que pide stacks/nextjs/.ai/rules/tests.md'
    breaks signoff  'stacks/laravel/.claude/settings.json no permite «sh bin/signoff.sh», que pide core/.claude/skills/phase/cierre.md'
    breaks status   'stacks/nextjs/.claude/settings.json no deniega publicar un status a mano'
    breaks moved    'stacks/nextjs/stack.json: «moved» renombra a «vitest.config.mjs», que no es una semilla del paquete'
    breaks hooks    'stacks/laravel/.claude/settings.json: el bloque «hooks» no es idéntico al de stacks/expo/.claude/settings.json'
    breaks hookwrap 'stacks/nextjs/.claude/settings.json: una orden de «hooks» no envuelve el script'
    breaks hooksecr 'stacks/expo/.claude/settings.json no deniega «Edit(./credentials.json)»'
    breaks hookdeny 'casa con .env.example'
    breaks suelta   '«git push -u origin phase/01-demo/01 && gh pr view» no va suelta'
    breaks plan-allow 'stacks/laravel/.claude/settings.json no permite «sh bin/check-plan.sh'
    breaks plan-core 'core/bin/check-plan.sh no está en core.json'
    breaks route-allow 'stacks/laravel/.claude/settings.json no permite «sh bin/review-route.sh'
    breaks route-core 'core/bin/review-route.sh no está en core.json'
    breaks route-cita 'no cita bin/review-route.sh'
    breaks medidor-modelo 'el medidor corre en Sonnet, no en «opus»'
    breaks medidor-agent 'tools incluye Agent'
    breaks plan-ambito 'manda registrar el ámbito en la primera fila sin decir que /plan-epic ya lo registró'
    breaks plan-explorer 'plan-phase/SKILL.md no manda las búsquedas o mediciones a `explorer`'
    breaks route-contrato '«CAMBIO AUTORIZADO» no decide el modelo del revisor'
    breaks ruta-sin  'stacks/nextjs/.claude/rules/tests.md: falta «paths:»'
    breaks ruta-tema 'stacks/laravel/.claude/rules/rendimiento.md: falta el puente de .ai/rules/rendimiento.md'
    breaks ruta-imp  'stacks/expo/.claude/rules/tests.md: el cuerpo lleva «@»'
    case_flush
}

# ── bin/check-plan.sh: el validador de planes, sobre la épica 02-paquete ──
# files_add <fase.md> <Crear|Modificar|Borrar> <ruta>: una viñeta más en esa subsección de «Archivos».
files_add() {
    awk_edit "$1" "/^### $2\$/ { s = 1 } s && /^-\$/ { print \"- \`$3\`\"; s = 0; next } { print }"
}
# crit_raw <fase.md> <línea>: como criterion, pero la línea llega a awk por el entorno, sin interpretar comillas ni barras.
crit_raw() { export L="$2"; awk_edit "$1" '/^## [0-9]+\. Restricciones/ { print ENVIRON["L"]; print "" } { print }'; }
# nt_raw <fase.md> <línea>: la viñeta vacía de «### No tocar», con esa línea tal cual (llega a awk por el entorno).
nt_raw() { export L="$2"; awk_edit "$1" '/^### No tocar$/ { s = 1 } s && /^-$/ { print ENVIRON["L"]; s = 0; next } { print }'; }
# both <fase.md> <línea de No tocar> <ruta>: la ruta en «Modificar» y esa línea en «No tocar».
both() { files_add "$1" Modificar "$3"; nt_raw "$1" "$2"; }
# row <fase.md> <texto>: la fila 1 de «Plan de commits».
row1() { awk_edit "$1" "/^\\| 1 \\|/ { print \"| 1 | \`$2\` |\"; next } { print }"; }
# ── bin/review-route.sh: qué del diff pide la segunda pasada del revisor en Opus ──
# shellcheck disable=SC2016  # las comillas invertidas son literales
test_review_route() {
    printf '  ◆ bin/review-route.sh\n'
    for sh_ in sh dash busybox; do
        [ "$sh_" = sh ] || command -v "$sh_" > /dev/null 2>&1 || continue
        [ "$sh_" != busybox ] || sh_='busybox sh'
        d="$WORK/route-$(printf '%s' "$sh_" | tr -d ' ')"
        mkdir -p "$d/bin" "$d/.ai/project" "$d/database/migrations" "$d/app/Services/Auth" "$d/app/Billing" "$d/docs" "$d/app/Comentado"
        cp "$ROOT/core/bin/review-route.sh" "$d/bin/"
        cd "$d" || return
        git init -q -b main .
        cat > .ai/project/SENSITIVE-ZONES.md <<'EOZ'
# Zonas sensibles

<!-- ejemplo
## Rutas
- `app/Comentado/**`
-->

## Rutas

- `app/Services/Auth/**` y `**/Billing/**`: la autenticación y los pagos
- `*Token*`

## Otra
- `docs/**`
EOZ
        echo base > README.md
        git add -A && git -c user.email=t@t -c user.name=t commit -qm base
        base=$(git rev-parse --short HEAD)
        rr() { $sh_ bin/review-route.sh "$@" 2>&1; }
        got=$(rr "$base"); [ -z "$got" ] && ok "$sh_: review-route: un diff vacío no imprime nada" || fail "$sh_: review-route: un diff vacío imprimió «$got»"
        echo a > README.md; echo a > docs/a.md; echo a > app/Comentado/c.php
        git add -A && git -c user.email=t@t -c user.name=t commit -qm docs
        got=$(rr "$base"); [ -z "$got" ] && ok "$sh_: review-route: lo que no casa (README, docs, un glob comentado, otra sección) no imprime nada" || fail "$sh_: review-route: imprimió «$got» sin ruta sensible"
        echo a > app/Services/Auth/X.php; echo a > app/Billing/P.php; echo a > app/PersonalAccessToken.php
        git add -A && git -c user.email=t@t -c user.name=t commit -qm auth
        got=$(rr "$base")
        if [ "$got" = "app/Billing/P.php
app/PersonalAccessToken.php
app/Services/Auth/X.php" ]; then ok "$sh_: review-route: imprime las rutas que casan (líder, encadenada con «y» y comodín *Token*)"
        else fail "$sh_: review-route: las rutas no son las esperadas («$got»)"; fi
        base2=$(git rev-parse --short HEAD)
        cat > database/migrations/2026_add.php <<'EOM'
<?php
return new class {
    public function up(): void { Schema::table('a', fn ($t) => $t->string('x')); }
    public function down(): void { Schema::dropIfExists('a'); }
};
EOM
        git add -A && git -c user.email=t@t -c user.name=t commit -qm add
        got=$(rr "$base2"); [ -z "$got" ] && ok "$sh_: review-route: una migración aditiva con dropIfExists en down() no es destructiva" || fail "$sh_: review-route: una migración aditiva imprimió «$got»"
        cat > database/migrations/2026_drop.php <<'EOM'
<?php
return new class {
    public function up(): void {
        Schema::table('a', function ($t) { $t->dropColumn('x'); });
    }
    public function down(): void { }
};
EOM
        git add -A && git -c user.email=t@t -c user.name=t commit -qm drop
        got=$(rr "$base2")
        [ "$got" = 'migración destructiva: database/migrations/2026_drop.php' ] && ok "$sh_: review-route: un dropColumn en up() es una migración destructiva" || fail "$sh_: review-route: un dropColumn en up() imprimió «$got»"
        rm .ai/project/SENSITIVE-ZONES.md
        got=$(rr "$base"); [ "$got" = 'migración destructiva: database/migrations/2026_drop.php' ] && ok "$sh_: review-route: sin la sección sólo quedan las migraciones destructivas" || fail "$sh_: review-route: sin zonas imprimió «$got»"
        got=$(rr); rc=$?; [ -z "$got" ] && [ "$rc" = 0 ] && ok "$sh_: review-route: sin <base> sale 0 sin imprimir" || fail "$sh_: review-route sin base: rc $rc, «$got»"
        cd "$ROOT" || return
    done
}
# shellcheck disable=SC2016  # las comillas invertidas son literales
test_check_plan() {
    printf '◆ bin/check-plan.sh\n'
    for sh_ in sh dash busybox; do
        [ "$sh_" = sh ] || command -v "$sh_" > /dev/null 2>&1 || continue
        [ "$sh_" != busybox ] || sh_='busybox sh'
        # cp <caso>: una copia limpia con las tres fases en orden (el ámbito de §9 relleno).
        cp_=$(fresh "plan-$(printf '%s' "$sh_" | tr -d ' ')")
        cd "$cp_" || return
        e=.ai/epics/02-paquete
        for f in 01 02 03; do row1 "$e"/phase-"$f".md 'feat(api): x'; done
        run() { # run <esperado> <qué se prueba> <texto que debe salir> <args…>
            want=$1; what=$2; txt=$3; shift 3
            out=$($sh_ bin/check-plan.sh "$@" 2>&1); rc=$?
            if [ "$rc" = "$want" ] && printf '%s\n' "$out" | grep -qF -- "$txt"; then ok "$sh_: $what"
            else fail "$sh_: $what (salió $rc, esperaba $want, y «$txt»)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
        }
        run 0 'la fase 03 limpia sale 0' '✓ check-plan' 02-paquete 03
        run 2 'sin la épica activa de STATE.md y sin argumentos, o con uno mal, sale 2' 'uso:' --bogus
        run 2 'una fase que no existe sale 2' 'no existe' 02-paquete 99
        cp "$e/phase-03.md" "$WORK/p03-$KIT.bak"
        bad_case() { # bad_case <qué> <texto> <edición…>: estropea la fase 03, comprueba el rojo y la restaura
            what=$1; txt=$2; shift 2
            "$@"
            run 1 "$what" "$txt" 02-paquete 03
            cp "$WORK/p03-$KIT.bak" "$e/phase-03.md"
        }
        bad_case 'P1: status= en un criterio' 'P1' crit_raw "$e"/phase-03.md '- [ ] `rc=0; status=$?; echo $status`'
        bad_case 'P2: doble backtick en un criterio' 'P2' crit_raw "$e"/phase-03.md '- [ ] ``grep -c `x` y``'
        bad_case 'P3: Crear de un archivo que existe' 'P3 ### Crear: bin/verify.sh ya existe' files_add "$e"/phase-03.md Crear bin/verify.sh
        bad_case 'P4: Modificar de un archivo que no existe' 'P4 ### Modificar: app/Nope.php no existe' files_add "$e"/phase-03.md Modificar app/Nope.php
        bad_case 'P4: la segunda ruta de una viñeta («`a` y `b`»)' 'P4 ### Modificar: app/Nope.php no existe' files_add "$e"/phase-03.md Modificar 'bin/verify.sh` y `app/Nope.php'
        bad_case 'P5: Borrar un archivo que un documento de .ai/ cita' 'P5 ### Borrar: bin/verify.sh sigue citado' files_add "$e"/phase-03.md Borrar bin/verify.sh
        bad_case 'P6: un ámbito sin registrar' 'P6 §9 fila 1: el ámbito «zzz»' row1 "$e"/phase-03.md 'feat(zzz): x'
        bad_case 'P9: la misma ruta en Modificar y en No tocar' 'P9 ### Modificar: .ai/project/COMMIT-SCOPES.md cae en «No tocar»' both "$e"/phase-03.md '- `.ai/project/COMMIT-SCOPES.md`: no cambia' .ai/project/COMMIT-SCOPES.md
        bad_case 'P9: una carpeta de No tocar que cubre un Modificar' 'P9 ### Modificar: .ai/project/COMMIT-SCOPES.md cae en «No tocar» (.ai/project/)' both "$e"/phase-03.md '- `.ai/project/`: no cambia' .ai/project/COMMIT-SCOPES.md
        bad_case 'P9: una ruta encadenada con «y»' 'P9 ### Modificar: .ai/project/COMMIT-SCOPES.md cae en «No tocar»' both "$e"/phase-03.md '- `docs/x.md` y `.ai/project/COMMIT-SCOPES.md`: no cambian' .ai/project/COMMIT-SCOPES.md
        row1 "$e"/phase-03.md 'feat(api): x'
        cp "$e"/phase-03.md "$WORK/p03-$KIT.bak"
        # Los que se aceptan. La fase 02 de la fixture está HECHA: aquí es la anterior pendiente.
        edit "$e"/phase-02.md 's/^> \*\*Estado:\*\* .*/> **Estado:** LISTA_PARA_EJECUTAR/'
        files_add "$e"/phase-02.md Crear app/Nuevo.php; files_add "$e"/phase-03.md Modificar app/Nuevo.php
        run 0 'Modificar de un archivo que crea una fase anterior pendiente' '✓' 02-paquete 03
        cp "$WORK/p03-$KIT.bak" "$e"/phase-03.md; files_add "$e"/phase-03.md Modificar 'bin/verify.sh`, `app/Nuevo.php'
        run 0 'la segunda ruta de una viñeta la crea una fase anterior pendiente' '✓' 02-paquete 03
        files_add "$e"/phase-01.md Crear bin/verify.sh
        run 0 'una fase HECHA con Crear existente' '✓ phase-01' 02-paquete 01
        cp "$WORK/p03-$KIT.bak" "$e"/phase-03.md
        cp "$e"/phase-03.md "$e"/phase-03b.md; row1 "$e"/phase-03b.md 'chore(phase-02-03b): x'
        run 0 'phase-03b y el ámbito phase-02-03b' '✓ phase-03b' 02-paquete 03b
        files_add "$e"/phase-03b.md Modificar .ai/project/COMMIT-SCOPES.md; row1 "$e"/phase-03b.md 'docs(zzz): register zzz in COMMIT-SCOPES'
        run 0 'un ámbito nuevo registrado en la fila 1' '✓ phase-03b' 02-paquete 03b
        rm "$e"/phase-03b.md
        # Un ámbito que registra una fase anterior pendiente vale para las siguientes (P6).
        cp "$e"/phase-02.md "$WORK/p02-$KIT.bak"
        files_add "$e"/phase-02.md Modificar .ai/project/COMMIT-SCOPES.md; row1 "$e"/phase-02.md 'docs(zzz): register zzz'; row1 "$e"/phase-03.md 'feat(zzz): x'
        run 0 'un ámbito que registra una fase anterior pendiente' '✓ phase-03' 02-paquete 03
        row1 "$e"/phase-03.md 'feat(yyy): x'
        run 1 'un ámbito que ninguna fase anterior registra' 'P6 §9 fila 1: el ámbito «yyy»' 02-paquete 03
        cp "$WORK/p02-$KIT.bak" "$e"/phase-02.md; cp "$WORK/p03-$KIT.bak" "$e"/phase-03.md
        # P9 no salta con «salvo» ni con una ruta a mitad de frase.
        both "$e"/phase-03.md '- `.ai/project/` salvo `COMMIT-SCOPES.md`: sólo ese cambia' .ai/project/COMMIT-SCOPES.md
        run 0 'P9: la viñeta con «salvo» no choca' '✓ phase-03' 02-paquete 03
        cp "$WORK/p03-$KIT.bak" "$e"/phase-03.md
        both "$e"/phase-03.md '- Todo lo que cita `.ai/project/COMMIT-SCOPES.md` sigue igual' .ai/project/COMMIT-SCOPES.md
        run 0 'P9: una ruta a mitad de frase no choca' '✓ phase-03' 02-paquete 03
        cp "$WORK/p03-$KIT.bak" "$e"/phase-03.md
        # Los avisos.
        crit_raw "$e"/phase-03.md '- [ ] `git push --force origin x`'
        crit_raw "$e"/phase-03.md '- [ ] `grep -c "^a$" f.txt`'
        crit_raw "$e"/phase-03.md '- [ ] `bash -c "git push -f \"origin\" x"`'
        run 0 'P7 es un aviso' '⚠' 02-paquete 03
        run 0 'P7: el deny de settings.json' 'P7 §5: «git push --force origin x»' 02-paquete 03
        run 0 'P8 es un aviso' 'P8 §5' 02-paquete 03
        run 0 'P7: una orden con comillas dobles y barra que guard-bash rechaza' 'guard-bash.sh rechaza «bash -c "git push -f \"origin\" x"»' 02-paquete 03
        mv bin/hooks/guard-bash.sh "$WORK/guard.bak"
        run 0 'sin guard-bash, no da la orden por buena en silencio' 'no se pudo evaluar con guard-bash' 02-paquete 03
        mv "$WORK/guard.bak" bin/hooks/guard-bash.sh
        run 1 'con --strict, los avisos fallan' '--strict' --strict 02-paquete 03
        cd "$ROOT" || return
    done
    # El arreglo de check-protocol.sh: una fase con letra (02b) es un ámbito válido.
    d=$(fresh protocol-letra); cd "$d" || return
    git init -q . 2> /dev/null; g_() { git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
    g_ add -A > /dev/null 2>&1; g_ commit -qm 'chore: base' > /dev/null 2>&1; g_ branch -M main > /dev/null 2>&1
    g_ checkout -qb phase/02-paquete/03b > /dev/null 2>&1; echo x > x.txt; g_ add x.txt; g_ commit -qm 'chore(phase-02-03b): arranque' > /dev/null 2>&1
    if sh bin/check-protocol.sh 2>&1 | grep -q 'los ámbitos de los 1 commit(s) .* están registrados'; then ok 'check-protocol.sh: «phase-02-03b» es un ámbito válido'
    else fail 'check-protocol.sh rechaza el ámbito de una fase con letra'; sh bin/check-protocol.sh 2>&1 | sed 's/^/      /'; fi
    cd "$ROOT" || return
}

# ── /run-epic: el contrato (check-plan P10, check-docs, check-protocol y close-phase --epic-run) ──
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
test_run_epic_contract() {
    printf '  ◆ /run-epic: check-plan P10, check-docs, check-protocol y close-phase --epic-run\n'
    erun() { awk_edit "$1" '/^> \*\*Estado:\*\*/ && !d { print "> **Ejecución:** run-epic"; d = 1 } { print }'; }
    # P10 sobre 02-paquete (fases: código, operación, ligera) y sobre una épica mínima que sí cumple.
    d=$(fresh rec-plan); cd "$d" || return
    e=.ai/epics/02-paquete
    for f in 01 02 03; do row1 "$e"/phase-"$f".md 'feat(api): x'; done
    erun "$e"/epic-plan.md
    # Una épica a medias: la 01 y la 02 están HECHA (cerradas con /phase): no se les exige nada, y
    # sólo la 03 cuenta para el tope.
    out=$(sh bin/check-plan.sh 02-paquete 2>&1); rc=$?
    if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qF '✓ epic-plan (run-epic: 1 fase(s), tope 8)'; then
        ok 'check-plan P10: una épica a medias (01 y 02 HECHA) pasa y cuenta sólo lo pendiente'
    else fail "check-plan P10: la épica a medias no pasa (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    # Core 3.0.0 (docs/plan-test-epic.md §Contrato nuevo): una fase en ESPERA_EVIDENCIA es error y dice cómo salir.
    cp "$e/phase-02.md" "$WORK/$KIT-p02.bak"; cp .ai/STATE.md "$WORK/$KIT-state.bak"
    edit "$e/phase-02.md" 's/^> \*\*Estado:\*\* .*/> **Estado:** ESPERA_EVIDENCIA/'
    edit .ai/STATE.md 's/^| 02-paquete | 02 | HECHA |/| 02-paquete | 02 | ESPERA_EVIDENCIA |/'
    out=$(sh bin/check-docs.sh --strict 2>&1); rc=$?
    if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qF 'ESPERA_EVIDENCIA, estado que se retiró en core 3.0.0. Para salir: pasa la fase a HECHA'; then
        ok 'check-docs: una fase en ESPERA_EVIDENCIA es error y dice cómo salir (HECHA, casilla de épica o BACKLOG)'
    else fail "check-docs no rechaza la ESPERA_EVIDENCIA con la salida (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    cp "$WORK/$KIT-state.bak" .ai/STATE.md
    # P10 rechaza las casillas [humano]/[entorno] de fase (una fase abierta; las HECHA no se miran).
    sed 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/; s/^- \[x\]/- [ ] [humano]/' "$e/phase-02.md" > "$WORK/$KIT-p02.tmp" && cp "$WORK/$KIT-p02.tmp" "$e/phase-02.md"
    out=$(sh bin/check-plan.sh 02-paquete 2>&1); rc=$?
    if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qF 'phase-02: casilla [humano]/[entorno] de fase; dejaron de existir en core 3.0.0'; then
        ok 'check-plan P10: una casilla [humano]/[entorno] de fase es error y remite a §Contrato nuevo'
    else fail "check-plan P10 no rechaza la casilla [humano]/[entorno] (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    cp "$WORK/$KIT-p02.bak" "$e/phase-02.md"
    out=$(EPIC_MAX_PHASES=0 sh bin/check-plan.sh 02-paquete 2>&1); rc=$?
    [ "$rc" = 0 ] && ok 'check-plan P10: un tope 0 inválido vuelve al de por defecto' || fail "check-plan P10: EPIC_MAX_PHASES=0 (salió $rc)"
    for f in 01 02; do edit "$e"/phase-"$f".md 's/^> \*\*Estado:\*\* .*/> **Estado:** LISTA_PARA_EJECUTAR/'; done
    out=$(sh bin/check-plan.sh 02-paquete 2>&1); rc=$?
    if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qF 'P10 phase-01 (intermedia de run-epic): §5 no lleva' \
       && printf '%s\n' "$out" | grep -qF 'P10 phase-03 es de código y va detrás de la cola'; then
        ok 'check-plan P10: una intermedia sin verify --fast y una fase de código tras la cola de operación fallan'
    else fail "check-plan P10 no detectó la intermedia ni la cola (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    m=.ai/epics/09-run; mkdir -p "$m"
    printf '# Épica 09\n\n> **Slug:** `09-run`\n> **Ejecución:** run-epic\n> **Estado:** SIN_EMPEZAR\n\n## Fases\n\n| Fase | Qué cubre | Depende de |\n|---|---|---|\n| 01 | a | — |\n| 02 | b | 01 |\n\n## Criterio de cierre\n\n- [ ] `bash bin/verify.sh` en verde\n' > "$m"/epic-plan.md
    printf '# Fase 01\n\n> **Estado:** LISTA_PARA_EJECUTAR\n> **Tipo:** código\n\n## 5. Criterios de éxito\n\n- [ ] `bash bin/verify.sh --fast` en verde\n- [ ] `sh bin/check-docs.sh` en verde\n\n---\n' > "$m"/phase-01.md
    printf '# Fase 02\n\n> **Estado:** LISTA_PARA_EJECUTAR\n> **Tipo:** código\n\n## 5. Criterios de éxito\n\n- [ ] `bash bin/verify.sh` en verde\n\n---\n' > "$m"/phase-02.md
    cp "$m"/phase-01.md "$WORK/rec01.bak"; cp "$m"/epic-plan.md "$WORK/rec-ep.bak"
    p10() { # p10 <esperado> <qué> <texto> [VAR=valor]
        w=$1; what=$2; txt=$3; shift 3
        out=$(env "$@" sh bin/check-plan.sh 09-run 2>&1); rc=$?
        if [ "$rc" = "$w" ] && printf '%s\n' "$out" | grep -qF -- "$txt"; then ok "check-plan P10: $what"
        else fail "check-plan P10: $what (salió $rc, esperaba $w, y «$txt»)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    }
    p10 0 'una épica run-epic que cumple' '✓ epic-plan (run-epic: 2 fase(s), tope 8)' X=1
    # A medias: la 01 (HECHA, sin --fast, escrita para /phase) no se mira y no cuenta para el tope.
    edit "$m"/phase-01.md 's/^> \*\*Estado:\*\* .*/> **Estado:** HECHA/; s/ --fast//'
    p10 0 'una fase HECHA con /phase no se valida ni cuenta' '✓ epic-plan (run-epic: 1 fase(s), tope 8)' X=1
    p10 0 'con tope 1, sólo cuenta la que queda' '✓ epic-plan (run-epic: 1 fase(s), tope 1)' EPIC_MAX_PHASES=1
    cp "$WORK/rec01.bak" "$m"/phase-01.md
    p10 1 'EPIC_MAX_PHASES por debajo de las fases' 'P10 épica run-epic con 2 fases por ejecutar: EPIC_MAX_PHASES es 1' EPIC_MAX_PHASES=1
    awk_edit "$m"/epic-plan.md '/^> \*\*Estado:\*\*/ { print "> **Rama base:** `epic/09-run`" } { print }'
    p10 1 'Rama base junto a Ejecución: run-epic' 'P10 épica run-epic con «Rama base»' X=1
    cp "$WORK/rec-ep.bak" "$m"/epic-plan.md
    edit "$m"/epic-plan.md 's/bash bin\/verify\.sh/echo x/'
    p10 1 'el Criterio de cierre sin el verify completo' 'no lleva la casilla de `bash bin/verify.sh` completo' X=1
    cp "$WORK/rec-ep.bak" "$m"/epic-plan.md
    edit "$m"/phase-01.md 's/ --fast//'
    p10 1 'una intermedia sin verify --fast' 'P10 phase-01 (intermedia de run-epic): §5 no lleva' X=1
    cp "$WORK/rec01.bak" "$m"/phase-01.md
    edit "$m"/phase-01.md 's/^> \*\*Tipo:\*\* .*/> **Tipo:** operación/'
    p10 1 'una fase de operación con una de código detrás' 'P10 phase-02 es de código y va detrás de la cola' X=1
    cp "$WORK/rec01.bak" "$m"/phase-01.md
    edit "$m"/phase-01.md 's/^- \[ \] `sh bin\/check-docs.sh` en verde$/- [ ] [humano] algo/'
    p10 1 'una casilla [humano] de fase se rechaza' 'P10 phase-01: casilla [humano]/[entorno] de fase; dejaron de existir en core 3.0.0' X=1
    cp "$WORK/rec01.bak" "$m"/phase-01.md
    edit "$m"/epic-plan.md '/Ejecución/d'
    p10 0 'sin Ejecución: run-epic no se aplica P10' '✓ phase-01' X=1
    cd "$ROOT" || return

    # check-docs: fases HECHA sin <FF>-verify.txt ni «Revisión»; la épica CERRADA exige epic-verify.txt y revisiones de tramo.
    d=$(fresh rec-docs); cd "$d" || return
    e=.ai/epics/01-demo
    erun "$e"/epic-plan.md
    out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
    if [ "$rc" != 0 ] && printf '%s\n' "$out" | grep -qF 'épica run-epic CERRADA sin evidence/epic-verify.txt' \
       && printf '%s\n' "$out" | grep -qF 'sin «## Revisiones de tramo» con al menos una revisión'; then
        ok 'check-docs: una épica run-epic CERRADA sin epic-verify.txt ni revisión de tramo falla'
    else fail "check-docs: la épica run-epic CERRADA sin evidencia no falló como se esperaba (salió $rc)"; printf '%s\n' "$out" | grep -v '^  ✓' | sed 's/^/      /'; fi
    mkdir -p "$e"/evidence; echo 'verify en verde' > "$e"/evidence/epic-verify.txt
    printf '\n- Verify completo: `.ai/epics/01-demo/evidence/epic-verify.txt`.\n\n## Revisiones de tramo\n\n**Revisión 1** · `abc1234..def5678`\n\n- [ ] **B1** un bloqueante\n' >> "$e"/epic-plan.md
    out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
    if [ "$rc" != 0 ] && printf '%s\n' "$out" | grep -qF '1 hallazgo(s) bloqueante(s) de «Revisiones de tramo»'; then ok 'check-docs: un bloqueante abierto en «Revisiones de tramo» impide cerrar'
    else fail "check-docs: el bloqueante de tramo no se detectó (salió $rc)"; printf '%s\n' "$out" | grep -v '^  ✓' | sed 's/^/      /'; fi
    edit "$e"/epic-plan.md 's/^- \[ \] \*\*B1\*\* un bloqueante$/- [x] **B1** un bloqueante — resuelto en abc1234/'
    out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
    if [ "$rc" = 0 ]; then ok 'check-docs: la épica run-epic CERRADA con epic-verify.txt y una revisión de tramo sin bloqueantes pasa'
    else fail "check-docs: la épica run-epic completa falla (salió $rc)"; printf '%s\n' "$out" | grep -v '^  ✓' | sed 's/^/      /'; fi
    # Las fases HECHA de run-epic no necesitan «Revisión» (una sin revisiones ni bloqueantes pasa) ni <FF>-verify.txt.
    awk_edit "$e"/phase-01.md '/^\*\*Revisión [0-9]/ && !d { print "- [ ] **B1** bloqueante abierto"; d = 1 } { print }'
    if grep -q 'B1\*\* bloqueante abierto' "$e"/phase-01.md; then
        out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
        if [ "$rc" = 0 ]; then ok 'check-docs: una fase HECHA de run-epic no exige «Revisión» propia'
        else fail "check-docs: la «Revisión» de una fase run-epic se sigue exigiendo (salió $rc)"; printf '%s\n' "$out" | grep -v '^  ✓' | sed 's/^/      /'; fi
        echo x > "$e"/evidence/01-pr.md
        out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
        if [ "$rc" != 0 ] && printf '%s\n' "$out" | grep -qF 'sin resolver'; then ok 'check-docs: una fase cerrada con /phase (con su 01-pr.md) en una épica run-epic sigue las reglas de siempre'
        else fail "check-docs: una fase con 01-pr.md dejó de exigir su revisión (salió $rc)"; fi
        rm -f "$e"/evidence/01-pr.md
        edit "$e"/epic-plan.md '/Ejecución/d'
        out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
        if [ "$rc" != 0 ] && printf '%s\n' "$out" | grep -qF 'sin resolver'; then ok 'check-docs: la misma fase sin run-epic sí falla (el flujo por fases no cambia)'
        else fail "check-docs: sin run-epic, el bloqueante de la fase no falló (salió $rc)"; fi
    else fail 'check-docs: la fase 01-demo/01 no tiene una «Revisión» donde probar la exención'; fi
    cd "$ROOT" || return

    # check-protocol: en epic/<slug> run-epic la base es main y vale el ámbito epic-NN.
    d=$(fresh rec-proto); cd "$d" || return
    git init -q . 2> /dev/null; g_() { git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
    erun .ai/epics/02-paquete/epic-plan.md
    g_ add -A > /dev/null 2>&1; g_ commit -qm 'chore: base' > /dev/null 2>&1; g_ branch -M main > /dev/null 2>&1
    g_ checkout -qb epic/02-paquete > /dev/null 2>&1; echo x > x.txt; g_ add x.txt
    g_ commit -qm 'chore(epic-02): start' > /dev/null 2>&1
    out=$(sh bin/check-protocol.sh 2>&1); rc=$?
    if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qF 'contra main, ninguno toca el protocolo' && printf '%s\n' "$out" | grep -qF 'ámbitos de los 1 commit(s)'; then
        ok 'check-protocol: epic/<slug> run-epic compara contra main y acepta el ámbito epic-02'
    else fail "check-protocol: epic/<slug> run-epic (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    echo y >> CLAUDE.md; g_ add CLAUDE.md; g_ commit -qm 'feat(api): toca el kit' > /dev/null 2>&1
    out=$(sh bin/check-protocol.sh 2>&1); rc=$?
    if [ "$rc" != 0 ] && printf '%s\n' "$out" | grep -qF 'toca CLAUDE.md'; then ok 'check-protocol: en run-epic, tocar el kit fuera de (protocol) falla'
    else fail "check-protocol: run-epic dejó pasar un cambio del kit (salió $rc)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    cd "$ROOT" || return

    # close-phase --epic-run: sin <FF>-pr.md; con la última fase, epic-pr.md.
    d=$(fresh rec-close); cd "$d" || return
    f=.ai/epics/02-paquete/phase-03.md
    erun .ai/epics/02-paquete/epic-plan.md
    edit "$f" 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/'
    edit .ai/STATE.md 's/^| 02-paquete | 03 | LISTA_PARA_EJECUTAR | — |/| 02-paquete | 03 | EN_CURSO | — |/'
    awk_edit "$f" '/^### (Qué se hizo|Lo que la siguiente fase necesita saber)/ { print; print ""; print "Texto de prueba."; next } { print }'
    CLOSE_DATE=2026-02-03 sh bin/close-phase.sh HECHA --epic-run > "$WORK/rec-close.log" 2>&1
    if grep -qx '> \*\*Estado:\*\* HECHA' "$f" && grep -qx '| 02-paquete | 03 | HECHA | 2026-02-03 |' .ai/STATE.md \
       && [ ! -e .ai/epics/02-paquete/evidence/03-pr.md ] && [ -f .ai/epics/02-paquete/evidence/epic-pr.md ] \
       && grep -q 'épica entera, /run-epic' .ai/epics/02-paquete/evidence/epic-pr.md && grep -q '^\*\*Fase 03\*\*' .ai/epics/02-paquete/evidence/epic-pr.md; then
        ok 'close-phase --epic-run: cierra la última fase sin <FF>-pr.md y deja epic-pr.md con un resumen por fase'
    else fail 'close-phase --epic-run no dejó el estado, sin 03-pr.md y con epic-pr.md'; sed 's/^/      /' "$WORK/rec-close.log"; ls .ai/epics/02-paquete/evidence | sed 's/^/      /'; fi
    # Una fase intermedia: ni pr.md ni epic-pr.md.
    d=$(fresh rec-close2); cd "$d" || return
    erun .ai/epics/02-paquete/epic-plan.md
    edit .ai/STATE.md 's/^- \*\*Fase activa:\*\* .*/- **Fase activa:** 03/'
    edit .ai/epics/02-paquete/phase-03.md 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/'
    edit .ai/STATE.md 's/^| 02-paquete | 03 | LISTA_PARA_EJECUTAR | — |/| 02-paquete | 03 | EN_CURSO | — |/'
    edit .ai/STATE.md 's/^| 02-paquete | 02 | HECHA | \(.*\)|$/| 02-paquete | 02 | EN_CURSO | \1|/'
    CLOSE_DATE=2026-02-03 sh bin/close-phase.sh HECHA --epic-run > "$WORK/rec-close.log" 2>&1
    if [ ! -e .ai/epics/02-paquete/evidence/03-pr.md ] && [ ! -e .ai/epics/02-paquete/evidence/epic-pr.md ]; then ok 'close-phase --epic-run: con otra fase de la épica pendiente no hay ni <FF>-pr.md ni epic-pr.md'
    else fail 'close-phase --epic-run generó un PR con fases pendientes'; sed 's/^/      /' "$WORK/rec-close.log"; fi
    cd "$ROOT" || return
}

# ── /run-epic: piloto sintético de 3 fases (repo temporal, payloads JSON de los hooks, sin claude -p) ──
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
test_run_epic_pilot() {
    printf '  ◆ /run-epic: piloto sintético de 3 fases (una rama, relevo, reanudación, epic-perf.txt y árbol limpio)\n'
    command -v git > /dev/null 2>&1 || { fail 'piloto run-epic: hace falta git'; return; }
    d=$(fresh rec-pilot); cd "$d" || return
    HKR=$d; H=$d/bin/hooks; e=.ai/epics/02-paquete
    g_() { git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
    # Las tres fases, sin empezar y con sus casillas marcadas (el piloto no ejecuta los criterios: prueba el flujo).
    awk_edit "$e"/epic-plan.md '/^> \*\*Estado:\*\*/ && !d { print "> **Ejecución:** run-epic"; d = 1 } { print }'
    for f in 01 02 03; do
        edit "$e"/phase-"$f".md 's/^> \*\*Estado:\*\* .*/> **Estado:** LISTA_PARA_EJECUTAR/; s/^- \[ \]/- [x]/'
        edit .ai/STATE.md "s/^| 02-paquete | $f | [A-Z_]* | [^|]*|/| 02-paquete | $f | LISTA_PARA_EJECUTAR | — |/"
    done
    edit .ai/STATE.md 's/^- \*\*Fase activa:\*\* .*/- **Fase activa:** 01/; s#^- \*\*Archivo de la fase:\*\* .*#- **Archivo de la fase:** `.ai/epics/02-paquete/phase-01.md`#'
    git init -q -b main . 2> /dev/null; g_ add -A > /dev/null 2>&1; g_ commit -qm 'chore: base' > /dev/null 2>&1 || { fail 'piloto run-epic: no se pudo preparar el repo'; cd "$ROOT" || true; return; }
    RT=$(g_ rev-parse --git-path phase-runtime); case $RT in /*) ;; *) RT=$d/$RT ;; esac
    pre() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Bash","tool_use_id":"%s","tool_input":{"command":"%s"}}' "$SID" "$d" "$1" "$(hk_esc "$2")" | sh "$H/guard-bash.sh" > /dev/null 2>&1; }
    post() { printf '{"session_id":"%s","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"x"},"tool_response":{"stdout":"ok"},"tool_use_id":"%s"}' "$SID" "$d" "$1" | sh "$H/budget-tracker.sh" > /dev/null 2>&1; }
    n=0
    # cm <mensaje>: el commit con sus eventos de hook (Pre y Post de Bash).
    cm() { n=$((n + 1)); pre "t$n" "git commit -m \"$1\""; g_ add -A > /dev/null 2>&1; g_ commit -qm "$1" > /dev/null 2>&1 || { fail "piloto run-epic: no se pudo commitear «$1»"; }; post "t$n"; }
    # fase <FF> <siguiente|->: las filas de §9 (un commit con el ámbito de dominio), el cierre y el commit de cierre.
    fase() {
        echo "fila de la fase $1" > "src-$1.txt"; cm "feat(api): fila de la fase $1"
        n=$((n + 1)); pre "t$n" 'bash bin/verify.sh --fast'; post "t$n"
        CLOSE_DATE=2026-12-02 sh bin/close-phase.sh HECHA --epic-run -m "fase $1" > "$WORK/pilot-close.log" 2>&1 || { fail "piloto run-epic: close-phase de la fase $1"; sed 's/^/      /' "$WORK/pilot-close.log"; }
        if [ "$2" != - ]; then
            edit "$e"/phase-"$2".md 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/'
            edit .ai/STATE.md "s/^| 02-paquete | $2 | LISTA_PARA_EJECUTAR | — |/| 02-paquete | $2 | EN_CURSO | — |/"
        fi
        sh bin/check-docs.sh --strict > "$WORK/pilot-docs.log" 2>&1 || { fail "piloto run-epic: check-docs --strict tras cerrar la fase $1"; grep -v '^  ✓' "$WORK/pilot-docs.log" | sed 's/^/      /'; }
        cm "chore(phase-02-$1): close"
    }
    SID=s1
    g_ switch -q -c epic/02-paquete origin/main 2> /dev/null || g_ switch -q -c epic/02-paquete
    edit "$e"/epic-plan.md 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/'
    edit "$e"/phase-01.md 's/^> \*\*Estado:\*\* .*/> **Estado:** EN_CURSO/'
    edit .ai/STATE.md 's/^| 02-paquete | 01 | LISTA_PARA_EJECUTAR | — |/| 02-paquete | 01 | EN_CURSO | — |/'
    cm 'chore(epic-02): start'
    fase 01 02
    # La válvula: con EPIC_RELAY_TOOLS=3 y tres llamadas de la sesión, toca relevar (y el evento relay queda en el log).
    gate=$(EPIC_RELAY_TOOLS=3 sh bin/perf-log.sh gate 02-paquete 2>&1)
    case $gate in RELEVO*) ok 'piloto run-epic: tras la fase 01, el gate pide el relevo' ;; *) fail "piloto run-epic: el gate dijo «$gate»" ;; esac
    case $gate in *'checkpoint (push) y sigue'*) ok 'piloto run-epic: el RELEVO del gate es un checkpoint que sigue' ;; *) fail "piloto run-epic: el texto del gate dijo «$gate»" ;; esac
    printf '\n## Relevo\n\n- **Último revisado:** abc1234\n- **Checkpoint:** 2026-12-02 — fase 01; llamadas\n' >> "$e"/epic-plan.md
    cm 'chore(epic-02): checkpoint'
    # Si la sesión se cae: reanuda en la misma rama, sin repetir la fase 01.
    sleep 1; SID=s2
    n=$((n + 1)); pre "t$n" 'sh bin/check-docs.sh --strict'; post "t$n"
    printf -- '- **Reanudada:** 2026-12-02\n' >> "$e"/epic-plan.md
    cm 'chore(epic-02): resume'
    gate=$(sh bin/perf-log.sh gate 02-paquete 2>&1)
    case $gate in SEGUIR*) ok 'piloto run-epic: en la sesión nueva el gate dice SEGUIR' ;; *) fail "piloto run-epic: el gate de la sesión nueva dijo «$gate»" ;; esac
    fase 02 03
    awk_edit "$e"/phase-03.md '/^### (Qué se hizo|Lo que la siguiente fase necesita saber|Ver en staging)/ { print; print ""; print ($0 ~ /staging/ ? "—" : "Texto de prueba."); next } { print }'
    fase 03 -
    # Cierre único: verify completo, revisión de tramo, criterio de cierre, épica CERRADA, epic-perf.txt.
    mkdir -p "$e"/evidence; echo 'bash bin/verify.sh: VERDE' > "$e"/evidence/epic-verify.txt
    printf '\n- Verify completo: `.ai/epics/02-paquete/evidence/epic-verify.txt`.\n\n## Revisiones de tramo\n\n**Revisión 1 · 2026-12-02 · `abc1234..def5678`:** 0 bloqueante(s), 0 no bloqueante(s).\n' >> "$e"/epic-plan.md
    edit "$e"/epic-plan.md 's/^> \*\*Estado:\*\* EN_CURSO/> **Estado:** CERRADA/; s/^- \[ \]/- [x]/'
    sh bin/perf-log.sh report --final 02-paquete > "$e"/evidence/epic-perf.txt 2>&1
    sh bin/archive-memory.sh > /dev/null 2>&1
    cm 'chore(epic-02): close'
    if [ "$(g_ branch --list | grep -vc ' main$')" = 1 ] && [ "$(g_ branch --show-current)" = epic/02-paquete ]; then ok 'piloto run-epic: una sola rama de trabajo (epic/02-paquete) para las 3 fases'
    else fail 'piloto run-epic: hay más de una rama de trabajo'; g_ branch | sed 's/^/      /'; fi
    [ -z "$(g_ status --porcelain)" ] && ok 'piloto run-epic: git status limpio (el log vive fuera del árbol)' || { fail 'piloto run-epic: git status sucio'; g_ status --short | sed 's/^/      /'; }
    if [ ! -e "$e"/evidence/01-pr.md ] && [ ! -e "$e"/evidence/02-pr.md ] && [ ! -e "$e"/evidence/03-pr.md ] && [ -f "$e"/evidence/epic-pr.md ] \
       && grep -q '^\*\*Fase 01\*\*' "$e"/evidence/epic-pr.md && grep -q '^\*\*Fase 03\*\*' "$e"/evidence/epic-pr.md; then ok 'piloto run-epic: sin <FF>-pr.md y un epic-pr.md con las tres fases'
    else fail 'piloto run-epic: los PR de fase o epic-pr.md no son los esperados'; ls "$e"/evidence | sed 's/^/      /'; fi
    if [ "$(g_ log --format=%s | grep -c '^chore(phase-02-0[123]): close$')" = 3 ] && [ "$(g_ log --format=%s | grep -c '^chore(epic-02): start$')" = 1 ] \
       && [ "$(g_ log --format=%s | grep -c '^chore(epic-02): resume$')" = 1 ]; then ok 'piloto run-epic: cada fase se cierra una sola vez y la reanudación no repite el arranque'
    else fail 'piloto run-epic: los commits de cierre, arranque y reanudación no son los esperados'; g_ log --format=%s | sed 's/^/      /'; fi
    if grep -q '^# Desempeño de 02-paquete' "$e"/evidence/epic-perf.txt && grep -q '02-01' "$e"/evidence/epic-perf.txt && grep -q '02-03' "$e"/evidence/epic-perf.txt \
       && grep -qi 'relay\|relevo' "$e"/evidence/epic-perf.txt && grep -q 'bin/verify.sh --fast' "$e"/evidence/epic-perf.txt; then ok 'piloto run-epic: epic-perf.txt con las fases, los scripts y el relevo'
    else fail 'piloto run-epic: epic-perf.txt incompleto'; sed 's/^/      /' "$e"/evidence/epic-perf.txt; fi
    out=$(sh bin/check-docs.sh --strict --all 2>&1); rc=$?
    if [ "$rc" = 0 ]; then ok 'piloto run-epic: la épica CERRADA pasa check-docs --strict (sin <FF>-verify.txt ni «Revisión» por fase)'
    else fail "piloto run-epic: check-docs --strict --all falla al final (salió $rc)"; printf '%s\n' "$out" | grep -v '^  ✓' | sed 's/^/      /'; fi
    if sh bin/check-protocol.sh > "$WORK/pilot-proto.log" 2>&1; then ok 'piloto run-epic: check-protocol pasa (base main, ámbito epic-02)'
    else fail 'piloto run-epic: check-protocol falla'; sed 's/^/      /' "$WORK/pilot-proto.log"; fi
    cd "$ROOT" || return
}

# ── nextjs: las reglas que exige layers_gate de bin/verify.sh son las de eslint.layers.mjs, y al revés ──
# shellcheck disable=SC2016  # las comillas invertidas son literales
test_nextjs_gate_rules() {
    printf '◆ nextjs: layers_gate frente a eslint.layers.mjs\n'
    gate=$(awk '/^layers_gate\(\)/ { f = 1 } f && /const kit = \[/ { k = 1 } k { print } k && /\];/ { exit }' "$ROOT/stacks/nextjs/bin/verify.sh" | grep -oE '"[a-z0-9@/-]+"' | tr -d '"' | grep -v '^kit$')
    [ -n "$gate" ] || { fail 'no encuentro la lista «kit» de layers_gate en stacks/nextjs/bin/verify.sh'; return; }
    miss=''
    for r in $gate; do
        case $r in
            jsx-a11y/*) grep -qF "\"${r#jsx-a11y/}\"" "$ROOT/stacks/nextjs/eslint.layers.mjs" || miss="$miss $r" ;;
            *) grep -qF "\"$r\":" "$ROOT/stacks/nextjs/eslint.layers.mjs" || miss="$miss $r" ;;
        esac
    done
    # Al revés: cada regla que declara eslint.layers.mjs (salvo las jsx-a11y, que son una lista) la exige el gate.
    for r in $(grep -oE '"(no-[a-z-]+|boundaries/dependencies|react/[a-z-]+)": *(\[|2)' "$ROOT/stacks/nextjs/eslint.layers.mjs" | grep -oE '^"[a-z/-]+"' | tr -d '"' | sort -u); do
        printf '%s\n' "$gate" | grep -qxF "$r" || miss="$miss $r(sin gate)"
    done
    if [ -z "$miss" ]; then ok 'las reglas de layers_gate y las de eslint.layers.mjs coinciden'
    else fail "layers_gate y eslint.layers.mjs no coinciden en:$miss"; fi
}

# ── Los hooks de Claude Code (core/bin/hooks/), con payloads JSON sintéticos ──
# hk_json <orden|ruta> <campo> [agent_type] [session]: un payload como el que manda Claude Code.
hk_esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }'; }
# hk <guard> <rc esperado> <qué se prueba> <payload> [texto de stderr]
hk() {
    out=$(printf '%s' "$4" | sh "$ROOT/core/bin/hooks/$1.sh" 2>&1 > /dev/null); rc=$?
    if [ "$rc" -eq "$2" ] && { [ -z "${5:-}" ] || printf '%s\n' "$out" | grep -qF -- "$5"; }; then ok "hooks: $3"
    else fail "hooks: $3 (salió $rc, quería $2)"; printf '%s\n' "$out" | sed 's/^/      /'; fi
}
# hkw <archivo> [agent]: payload de Edit; hkb <orden> [agent]: payload de Bash (cwd = $HKR).
hkw() { printf '{"session_id":"s1","cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"a"}}' "$HKR" "$(hk_esc "$1")"; }
hkb() { printf '{"session_id":"s1","cwd":"%s"%s,"tool_name":"Bash","tool_input":{"command":"%s"}}' "$HKR" "${2:+,\"agent_type\":\"$2\"}" "$(hk_esc "$1")"; }

test_hooks() {
    printf '  ◆ hooks de Claude Code (bin/hooks)\n'
    command -v git > /dev/null 2>&1 || { fail 'hooks: hace falta git'; return; }
    HKR="$WORK/hooks-repo"; REPO=$HKR; H=$ROOT/core/bin/hooks
    mkdir -p "$HKR/.ai/epics/02-paquete" "$HKR/src" "$WORK/hooks-sib" "$WORK/hooks-nogit" && cd "$HKR" || return
    git init -q -b main . && printf 'file kit aaa CLAUDE.md\nfile kit aaa .claude/settings.json\nfile seed aaa .ai/STATE.md\n' > .ai/protocol.lock
    printf -- '- **Épica activa:** 02-paquete\n- **Fase activa:** 03\n- **Archivo de la fase:** `.ai/epics/02-paquete/phase-03.md`\n' > .ai/STATE.md
    cat > .ai/epics/02-paquete/phase-03.md <<'EOP'
# Fase 03

> **Estado:** EN_CURSO

### Entregables

- `src/a.ts`

### No tocar

<!-- ejemplo: `src/oculto.ts`
     y otro: `src/oculto2.ts` -->
- `src/legacy/` — no cambiar; `signOut` se usa fuera
- `config/app.json`
- `src/gen/*.ts`
- prosa sin ruta
- Los 7 archivos de `app/` que leen `x.y`: una ruta a mitad de frase es prosa
- `lib/a.php` y `lib/b.php`, `lib/c.php`: rutas encadenadas al líder
- El resto de `docs/x.md`: sólo cambia la nota

### Otro

- `src/libre.ts`

## 9. Plan de commits

| # | Commit |
|---|---|
| 1 | `feat(x): uno` |
| 2 | `feat(x): dos` |

## 10. Revisión
EOP
    echo x > CLAUDE.md
    g add -A && g commit -q -m 'chore: base' || { fail 'hooks: no se pudo preparar el repo'; cd "$ROOT" || true; return; }
    : > "$WORK/hooks-sib/.env"

    # guard-write
    hk guard-write 2 '.env' "$(hkw "$HKR/.env")" 'es un secreto'
    hk guard-write 2 '../hermano/.env' "$(hkw "$WORK/hooks-sib/.env")" 'es un secreto'
    hk guard-write 2 '.env.local' "$(hkw "$HKR/.env.local")"
    hk guard-write 2 'llave .pem' "$(hkw "$HKR/certs/a.pem")"
    hk guard-write 0 '.env.example' "$(hkw "$HKR/.env.example")"
    hk guard-write 0 '.env.testing' "$(hkw "$HKR/.env.testing")"
    hk guard-write 0 'archivo kit en main' "$(hkw "$HKR/CLAUDE.md")"
    g switch -q -c phase/02-paquete/03
    hk guard-write 2 'archivo kit en una fase' "$(hkw "$HKR/CLAUDE.md")" 'es del kit'
    hk guard-write 2 'ruta relativa al cwd del payload' "$(hkw CLAUDE.md)" 'es del kit'
    hk guard-write 2 'ruta con ..' "$(hkw "$HKR/src/../CLAUDE.md")" 'es del kit'
    hk guard-write 2 '.ai/protocol.lock' "$(hkw "$HKR/.ai/protocol.lock")"
    hk guard-write 2 'No tocar: exacto' "$(hkw "$HKR/config/app.json")" 'No tocar'
    hk guard-write 2 'No tocar: prefijo dir/' "$(hkw "$HKR/src/legacy/nuevo/x.ts")" 'No tocar'
    hk guard-write 2 'No tocar: glob' "$(hkw "$HKR/src/gen/a.ts")"
    hk guard-write 0 'No tocar: la prosa de alrededor no cuenta' "$(hkw "$HKR/signOut")"
    hk guard-write 0 'No tocar: un comentario HTML (varias líneas) no cuenta' "$(hkw "$HKR/src/oculto2.ts")"
    hk guard-write 0 'una ruta libre de la fase' "$(hkw "$HKR/src/libre.ts")"
    hk guard-write 0 'No tocar: una carpeta a mitad de frase no la bloquea' "$(hkw "$HKR/app/ValueObjects/Brand.php")"
    hk guard-write 0 'No tocar: un archivo a mitad de frase no se bloquea' "$(hkw "$HKR/docs/x.md")"
    hk guard-write 2 'No tocar: la ruta líder de una cadena' "$(hkw "$HKR/lib/a.php")" 'No tocar'
    hk guard-write 2 'No tocar: la segunda ruta encadenada con «y»' "$(hkw "$HKR/lib/b.php")" 'No tocar'
    hk guard-write 2 'No tocar: la tercera ruta encadenada con coma' "$(hkw "$HKR/lib/c.php")" 'No tocar'
    hk guard-write 0 'fuera del repo' "$(hkw "$WORK/hooks-nogit/a.txt")"
    hk guard-write 2 'NotebookEdit' "$(printf '{"cwd":"%s","tool_input":{"notebook_path":"%s/config/app.json"}}' "$HKR" "$HKR")"
    hk guard-write 0 'payload vacío' ''
    hk guard-write 0 'payload roto' '{{{ no es json'
    hk guard-write 0 'JSON en varias líneas' "$(printf '{\n "cwd": "%s",\n "tool_input": {\n  "file_path": "%s/src/libre.ts"\n }\n}\n' "$HKR" "$HKR")"
    hk guard-write 2 'JSON en varias líneas (kit)' "$(printf '{\n "cwd": "%s",\n "tool_input": {\n  "file_path": "%s/CLAUDE.md"\n }\n}\n' "$HKR" "$HKR")"

    # guard-bash
    g switch -q main
    hk guard-bash 2 'cat ../x/.env' "$(hkb 'cat ../x/.env')" 'secreto'
    hk guard-bash 2 'grep K .env' "$(hkb 'grep K .env')"
    hk guard-bash 2 'node -e readFileSync(".env")' "$(hkb "node -e 'require(\"fs\").readFileSync(\".env\")'")"
    hk guard-bash 2 'cp .env a /tmp' "$(hkb 'cp /home/x/base-api/.env /tmp/e')"
    hk guard-bash 0 'ls .env' "$(hkb 'ls .env')"
    hk guard-bash 0 'jq con el selector .key sobre un JSON no es un secreto' "$(hkb "jq -r '.paths | to_entries[] | .key as \$p | .value' docs/contract/openapi.json")"
    hk guard-bash 2 'cat server.key' "$(hkb 'cat server.key')" 'secreto'
    hk guard-bash 2 'cat ~/.ssh/id_rsa' "$(hkb 'cat ~/.ssh/id_rsa')"
    hk guard-bash 2 'jq sobre el .env de un repo hermano' "$(hkb 'jq . ../base-web/.env')"
    hk guard-bash 2 'sed sobre una llave .pem' "$(hkb 'sed -n 1,5p api.pem')"
    hk guard-bash 0 'test -f .env' "$(hkb 'test -f .env && echo si')"
    hk guard-bash 0 'git check-ignore .env' "$(hkb 'git check-ignore .env')"
    hk guard-bash 0 'cat .env.example' "$(hkb 'cat .env.example')"
    hk guard-bash 0 'process.env e import.meta.env' "$(hkb "node -e 'console.log(process.env.X, import.meta.env.Y, a.key + b)'")"
    hk guard-bash 0 'jq .a product.key.json' "$(hkb 'jq .a product.key.json')"
    hk guard-bash 0 'cat .envrc' "$(hkb 'cat .envrc')"
    hk guard-bash 0 'git commit -m "... .env ... push --force"' "$(hkb 'git commit -m "no leas .env; evita push --force"')"
    hk guard-bash 0 'heredoc con push --force' "$(hkb "cat <<'EOF' | sh -c true
git push --force
EOF")"
    hk guard-bash 2 'git commit -m x && cat .env' "$(hkb 'git commit -m "x" && cat .env')"
    hk guard-bash 2 'bash -c "git push -f origin main"' "$(hkb 'bash -c "git push -f origin main"')" 'esconde'
    hk guard-bash 2 'bash -c migrate:fresh' "$(hkb 'bash -c "php artisan migrate:fresh"')"
    hk guard-bash 2 'node -e execSync eas build' "$(hkb "node -e 'execSync(\"npx eas-cli build\")'")"
    hk guard-bash 2 'sh -c "git reset --hard"' "$(hkb 'sh -c "git reset --hard HEAD~1"')"
    hk guard-bash 0 'bash -c con un prefijo de variables' "$(hkb 'bash -c "CI=1 npm run test"')"
    hk guard-bash 0 'orden normal' "$(hkb 'git status --short')"
    hk guard-bash 0 'payload vacío' ''
    g switch -q phase/02-paquete/03
    hk guard-bash 2 'fase: copyFileSync a CLAUDE.md' "$(hkb "node -e 'fs.copyFileSync(\"a\",\"CLAUDE.md\")'")" 'es del kit'
    hk guard-bash 2 'fase: echo x >CLAUDE.md' "$(hkb 'echo x >CLAUDE.md')"
    hk guard-bash 2 'fase: echo x >> CLAUDE.md' "$(hkb 'echo x >> CLAUDE.md')"
    hk guard-bash 2 'fase: writeFileSync de CLAUDE.md' "$(hkb "node -e 'fs.writeFileSync(\"CLAUDE.md\",\"\")'")"
    hk guard-bash 2 'fase: writeFileSync en No tocar' "$(hkb "node -e 'fs.writeFileSync(\"src/legacy/a.ts\",\"\")'")" 'No tocar'
    hk guard-bash 0 'fase: escribir una ruta que la prosa de No tocar nombra a mitad de frase' "$(hkb "node -e 'fs.writeFileSync(\"app/Brand.php\",\"\")'")"
    hk guard-bash 2 'fase: sed -i en No tocar' "$(hkb 'sed -i s/a/b/ config/app.json')"
    hk guard-bash 2 'fase: tee -a CLAUDE.md' "$(hkb 'echo a | tee -a CLAUDE.md')"
    hk guard-bash 0 'fase: bash bin/verify.sh 2>&1 | tail' "$(hkb 'bash bin/verify.sh 2>&1 | tail')"
    hk guard-bash 0 'fase: writeFileSync de una ruta libre' "$(hkb "node -e 'fs.writeFileSync(\"src/libre.ts\",\"\")'")"
    hk guard-bash 0 'fase: copiar un archivo del kit a /tmp' "$(hkb "node -e 'fs.copyFileSync(\"CLAUDE.md\",\"/tmp/x\")'")"
    g switch -q main
    # subagentes de sólo lectura
    hk guard-bash 2 'reviewer: git commit' "$(hkb 'git commit -m x' reviewer)" 'solo lee'
    hk guard-bash 0 'reviewer: git show x > /tmp/a' "$(hkb 'git show x > /tmp/a' reviewer)"
    hk guard-bash 0 "reviewer: awk 'length>120' f" "$(hkb "awk 'length>120' f" reviewer)"
    hk guard-bash 0 'reviewer: 2>&1 y >/dev/null' "$(hkb 'git diff 2>&1 >/dev/null | head' reviewer)"
    hk guard-bash 2 'reviewer: redirección a un archivo del repo' "$(hkb 'git show x > out.ts' reviewer)"
    hk guard-bash 2 'reviewer: rm' "$(hkb 'git log | rm -f a' reviewer)"
    hk guard-bash 2 'reviewer: bash bin/verify.sh' "$(hkb 'bash bin/verify.sh --fast' reviewer)"
    hk guard-bash 2 'explorer: npx' "$(hkb 'npx eslint a.ts' explorer)"
    hk guard-bash 2 'agent_type con espacio de nombres (equipo:reviewer)' "$(hkb 'git push origin x' equipo:reviewer)"
    hk guard-bash 0 'el mismo git commit sin agent_type' "$(hkb 'git commit -m x')"
    hk guard-bash 0 'Explore (el de Claude Code) no se toca' "$(hkb 'git commit -m x' Explore)"
    # phase-runner (ejecutor de run-epic): escribe y commitea como la sesión, pero los guards de escritura le siguen valiendo
    hk guard-bash 0 'phase-runner: git commit' "$(hkb 'git commit -m x' phase-runner)"
    hk guard-bash 0 'phase-runner (con espacio de nombres): bash bin/verify.sh --fast' "$(hkb 'bash bin/verify.sh --fast' kit:phase-runner)"
    hk guard-bash 2 'phase-runner: sigue sin leer un secreto' "$(hkb 'cat .env' phase-runner)" 'secreto'
    g switch -q phase/02-paquete/03
    hkwa() { printf '{"session_id":"s1","cwd":"%s","agent_type":"phase-runner","tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"a"}}' "$HKR" "$(hk_esc "$1")"; }
    hk guard-write 0 'phase-runner: una ruta libre de la fase' "$(hkwa "$HKR/src/libre.ts")"
    hk guard-write 2 'phase-runner: «No tocar» sigue protegido' "$(hkwa "$HKR/config/app.json")" 'No tocar'
    hk guard-write 2 'phase-runner: el kit sigue protegido' "$(hkwa "$HKR/CLAUDE.md")" 'es del kit'
    g switch -q main

    # budget-tracker
    g switch -q phase/02-paquete/03
    RT=$(g rev-parse --git-path phase-runtime); case $RT in /*) ;; *) RT=$HKR/$RT ;; esac; mkdir -p "$RT"
    bt() { # <semilla n> <rama> <tope> <texto que tiene que imprimir (o «-» = nada)> <qué> [payload]
        printf '%s %s %s 0 0\n' "$2" "$1" "$3" > "$RT/budget-s1"
        o=$(printf '%s' "${6:-{\"session_id\":\"s1\",\"cwd\":\"$HKR\",\"tool_name\":\"Read\"\}}" | sh "$H/budget-tracker.sh" 2>&1)
        if { [ "$4" = - ] && [ -z "$o" ]; } || { [ "$4" != - ] && printf '%s' "$o" | grep -qF -- "$4"; }; then ok "hooks: budget-tracker: $5"
        else fail "hooks: budget-tracker: $5 (imprimió «$o»)"; fi
    }
    bt 111 phase/02-paquete/03 150 'Llevas 112/150' 'al 75 % avisa'
    bt 100 phase/02-paquete/03 150 - 'en 101 no avisa'
    bt 149 phase/02-paquete/03 150 'Tope de la fase' 'al tope avisa'
    bt 59 phase/02-paquete/03 80 'Llevas 60/80' 'ligero (tope 80) avisa al 75 %'
    bt 111 phase/otra/01 150 - 'otra rama: reinicia el contador (sin aviso)'
    printf '{"session_id":"s1","cwd":"%s","agent_id":"a1"}' "$HKR" > "$WORK/hooks-agent.json"
    bt 111 phase/02-paquete/03 150 - 'con agent_id no cuenta' "$(cat "$WORK/hooks-agent.json")"
    bt 111 phase/02-paquete/03 150 'Llevas 112/150' 'un agent_id dentro de tool_response no lo falsea' \
        "$(printf '{"session_id":"s1","cwd":"%s","tool_name":"Bash","tool_response":{"stdout":"{\\"agent_id\\":\\"x\\"}","agent_id":"x"}}' "$HKR")"
    # El contexto (cada 5 llamadas, con la última «usage» del transcript) y los topes configurables.
    ctx_tp() { printf '{"type":"assistant","message":{"usage":{"input_tokens":2,"cache_read_input_tokens":%s,"cache_creation_input_tokens":0,"output_tokens":9}}}\n' "$1" > "$WORK/hooks-tp.jsonl"; }
    ctx_pl=$(printf '{"session_id":"s1","cwd":"%s","tool_name":"Read","transcript_path":"%s/hooks-tp.jsonl"}' "$HKR" "$WORK")
    ctx_tp 160000
    bt 4 phase/02-paquete/03 150 - 'con 160k de contexto no avisa (el umbral es 185k)' "$ctx_pl"
    ctx_tp 190000
    bt 4 phase/02-paquete/03 150 'El contexto ya pasa de 185k' 'con 190k de contexto avisa' "$ctx_pl"
    ctx_tp 160000
    BUDGET_MAX_CONTEXT=100000; export BUDGET_MAX_CONTEXT
    bt 4 phase/02-paquete/03 150 'El contexto ya pasa de 100k' 'BUDGET_MAX_CONTEXT del entorno baja el umbral' "$ctx_pl"
    unset BUDGET_MAX_CONTEXT
    mkdir -p "$HKR/.ai/project"
    printf 'BUDGET_MAX_CONTEXT=${BUDGET_MAX_CONTEXT:-120000}\n' > "$HKR/.ai/project/verify.conf"
    bt 4 phase/02-paquete/03 150 'El contexto ya pasa de 120k' 'BUDGET_MAX_CONTEXT de verify.conf baja el umbral' "$ctx_pl"
    BUDGET_MAX_CONTEXT=170000; export BUDGET_MAX_CONTEXT
    bt 4 phase/02-paquete/03 150 - 'el entorno gana a verify.conf' "$ctx_pl"
    unset BUDGET_MAX_CONTEXT
    printf 'BUDGET_MAX_CONTEXT=abc\n' > "$HKR/.ai/project/verify.conf"
    bt 4 phase/02-paquete/03 150 - 'un valor no numérico en verify.conf vuelve al defecto' "$ctx_pl"
    printf 'BUDGET_MAX_TOOLS=4\n' > "$HKR/.ai/project/verify.conf"
    rm -f "$RT/budget-s1"; bt_o=''
    for _ in 1 2 3; do bt_o=$(printf '{"session_id":"s1","cwd":"%s","tool_name":"Read"}' "$HKR" | sh "$H/budget-tracker.sh" 2>&1); done
    if printf '%s' "$bt_o" | grep -qF 'Llevas 3/4'; then ok 'hooks: budget-tracker: BUDGET_MAX_TOOLS de verify.conf mueve el tope de llamadas'
    else fail "hooks: budget-tracker: BUDGET_MAX_TOOLS de verify.conf (imprimió «$bt_o»)"; fi
    printf 'BUDGET_MAX_TOOLS_LIGHT=4\n' > "$HKR/.ai/project/verify.conf"
    cp .ai/epics/02-paquete/phase-03.md "$WORK/hooks-ph.bak"
    sed 's/^> \*\*Estado:\*\* EN_CURSO/&\n> **Modo:** ligero/' "$WORK/hooks-ph.bak" > .ai/epics/02-paquete/phase-03.md
    rm -f "$RT/budget-s1"; bt_o=''
    for _ in 1 2 3; do bt_o=$(printf '{"session_id":"s1","cwd":"%s","tool_name":"Read"}' "$HKR" | sh "$H/budget-tracker.sh" 2>&1); done
    if printf '%s' "$bt_o" | grep -qF 'Llevas 3/4'; then ok 'hooks: budget-tracker: BUDGET_MAX_TOOLS_LIGHT mueve el tope de una fase ligera'
    else fail "hooks: budget-tracker: BUDGET_MAX_TOOLS_LIGHT (imprimió «$bt_o»)"; fi
    cp "$WORK/hooks-ph.bak" .ai/epics/02-paquete/phase-03.md; rm -rf "$HKR/.ai/project"; rm -f "$RT/budget-s1"
    g switch -q main
    bt 111 phase/02-paquete/03 150 - 'fuera de una fase no imprime'
    if [ -z "$(g status --porcelain)" ]; then ok 'hooks: budget-tracker no ensucia git status'; else fail 'hooks: budget-tracker ensucia git status'; fi

    # phase-brief
    g switch -q phase/02-paquete/03
    g commit -q --allow-empty -m 'feat(x): uno'
    out=$(printf '{"cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh" --resumen)
    n=$(printf '%s\n' "$out" | wc -l)
    if [ "$n" -lt 25 ]; then ok 'hooks: phase-brief: menos de 25 líneas'; else fail "hooks: phase-brief: $n líneas"; fi
    if printf '%s\n' "$out" | grep -qF '§9 pendientes (1 de 2)' && printf '%s\n' "$out" | grep -qF 'feat(x): dos' \
        && ! printf '%s\n' "$out" | grep -qF '  1 `feat(x): uno`'; then ok 'hooks: phase-brief: lista las filas de §9 pendientes según los commits'
    else fail 'hooks: phase-brief: las filas pendientes no son las que dicen los commits'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    printf '%s\n' "$out" | grep -qF 'Conserva literalmente' && ok 'hooks: phase-brief --resumen antepone la consigna' || fail 'hooks: phase-brief --resumen sin consigna'
    g switch -q main
    [ -z "$(printf '{"cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh")" ] && ok 'hooks: phase-brief: en main no imprime nada' || fail 'hooks: phase-brief imprime en main'

    # El envoltorio de settings.json con el script ausente: rc 0, no el 2 de «sh ruta-que-no-existe».
    # shellcheck disable=SC2016  # el envoltorio se prueba tal cual, con el $f sin expandir
    w='f="$CLAUDE_PROJECT_DIR/bin/hooks/guard-write.sh"; [ ! -f "$f" ] || sh "$f"'
    CLAUDE_PROJECT_DIR="$WORK/hooks-nogit" sh -c "$w" < /dev/null; rc=$?
    [ "$rc" -eq 0 ] && ok 'hooks: el envoltorio con el script ausente sale 0' || fail "hooks: el envoltorio con el script ausente sale $rc"

    # Latencia: 20 invocaciones de cada guard.
    t0=$(date +%s); i=0; pw=$(hkw "$HKR/src/libre.ts"); pb=$(hkb 'git status --short')
    while [ "$i" -lt 20 ]; do printf '%s' "$pw" | sh "$H/guard-write.sh"; printf '%s' "$pb" | sh "$H/guard-bash.sh"; i=$((i + 1)); done
    dt=$(($(date +%s) - t0))
    [ "$dt" -le 8 ] && ok "hooks: 40 invocaciones en ${dt}s (≤ 8 s con la CI cargada; solas, ~0,5 s)" || fail "hooks: 40 invocaciones tardan ${dt}s (más de 8 s)"
    cd "$ROOT" || true
}

# ── Los hooks en una rama epic/<slug> de /run-epic (core/bin/hooks/lib.sh: in_epic_run) ──
test_hooks_epic() {
    printf '  ◆ hooks de Claude Code en /run-epic (epic/<slug>)\n'
    command -v git > /dev/null 2>&1 || { fail 'hooks run-epic: hace falta git'; return; }
    HKR="$WORK/hooks-epic"; REPO=$HKR; H=$ROOT/core/bin/hooks
    mkdir -p "$HKR/.ai/epics/03-run" "$HKR/.ai/epics/04-base" && cd "$HKR" || return
    git init -q -b main . && printf 'file kit aaa CLAUDE.md\nfile seed aaa .ai/STATE.md\n' > .ai/protocol.lock
    printf -- '- **Épica activa:** 03-run\n- **Fase activa:** 01\n- **Archivo de la fase:** `.ai/epics/03-run/phase-01.md`\n' > .ai/STATE.md
    printf '# Épica\n\n> **Ejecución:** run-epic\n' > .ai/epics/03-run/epic-plan.md
    printf '# Épica base\n\n> **Rama base:** `epic/04-base`\n' > .ai/epics/04-base/epic-plan.md
    printf '# Fase 01\n\n> **Estado:** EN_CURSO\n\n### No tocar\n\n- `src/legacy/`\n\n## 9. Plan de commits\n' > .ai/epics/03-run/phase-01.md
    printf '# Fase 02\n\n> **Estado:** LISTA_PARA_EJECUTAR\n\n### No tocar\n\n- `src/otra/`\n' > .ai/epics/03-run/phase-02.md
    echo x > CLAUDE.md
    g add -A && g commit -q -m 'chore: base' || { fail 'hooks run-epic: no se pudo preparar el repo'; cd "$ROOT" || true; return; }

    g switch -q -c epic/03-run
    hk guard-write 2 'epic run-epic: archivo kit' "$(hkw "$HKR/CLAUDE.md")" 'es del kit'
    hk guard-write 2 'epic run-epic: No tocar de la fase activa' "$(hkw "$HKR/src/legacy/a.ts")" 'No tocar'
    hk guard-write 0 'epic run-epic: No tocar de otra fase no cuenta' "$(hkw "$HKR/src/otra/a.ts")"
    hk guard-write 0 'epic run-epic: una ruta libre' "$(hkw "$HKR/src/libre.ts")"
    hk guard-write 2 'epic run-epic: los secretos siguen' "$(hkw "$HKR/.env")" 'es un secreto'
    hk guard-bash 2 'epic run-epic: echo >CLAUDE.md' "$(hkb 'echo x >CLAUDE.md')" 'es del kit'
    hk guard-bash 2 'epic run-epic: tee en No tocar' "$(hkb 'echo a | tee src/legacy/a.ts')" 'No tocar'
    hk guard-bash 0 'epic run-epic: escribir una ruta libre' "$(hkb 'echo a > src/libre.ts')"
    hk guard-bash 2 'epic run-epic: el deny crítico dentro de bash -c sigue' "$(hkb 'bash -c "git push -f origin main"')" 'esconde'
    g switch -q -c epic/04-base main
    hk guard-write 0 'epic sin run-epic (rama base): no protege el kit' "$(hkw "$HKR/CLAUDE.md")"
    hk guard-bash 0 'epic sin run-epic (rama base): no protege el kit en bash' "$(hkb 'echo x >CLAUDE.md')"
    hk guard-write 2 'epic sin run-epic: el secreto sigue siendo secreto' "$(hkw "$HKR/.env")"
    g switch -q -c phase/03-run/01 main
    hk guard-write 2 'phase/*/*: idéntico (kit)' "$(hkw "$HKR/CLAUDE.md")" 'es del kit'
    g switch -q main

    # in_epic_run / phase_file, directos
    r=$(cd "$HKR" && g switch -q epic/03-run && sh -c '. "$1/lib.sh" < /dev/null; repo_info "$2"; if in_epic_run; then echo run; fi; if in_phase; then echo phase; fi; phase_file; echo "${R_PH#"$R_TOP"/}"' x "$H" "$HKR")
    [ "$r" = "run
.ai/epics/03-run/phase-01.md" ] && ok 'hooks run-epic: in_epic_run sí, in_phase no, phase_file = el de STATE.md' || fail "hooks run-epic: in_epic_run/phase_file dieron «$r»"
    r=$(cd "$HKR" && g switch -q epic/04-base && sh -c '. "$1/lib.sh" < /dev/null; repo_info "$2"; if in_epic_run; then echo run; fi' x "$H" "$HKR")
    [ -z "$r" ] && ok 'hooks run-epic: una epic/ sin «Ejecución: run-epic» no es run-epic' || fail "hooks run-epic: epic/04-base dio «$r»"
    # la elegibilidad no mira STATE.md
    g switch -q epic/03-run; printf -- '- **Archivo de la fase:** —\n' > .ai/STATE.md
    hk guard-write 2 'epic run-epic sin fase activa en STATE.md: el kit sigue protegido' "$(hkw "$HKR/CLAUDE.md")" 'es del kit'
    hk guard-write 0 'epic run-epic sin fase activa: sin No tocar' "$(hkw "$HKR/src/legacy/a.ts")"
    g checkout -q -- .ai/STATE.md

    # budget-tracker: cuenta por sesión en epic/<slug> run-epic, y no cuenta en la que no lo es
    RT=$(g rev-parse --git-path phase-runtime); case $RT in /*) ;; *) RT=$HKR/$RT ;; esac; mkdir -p "$RT"
    bp() { printf '{"session_id":"%s","cwd":"%s","tool_name":"Read"}' "$1" "$HKR"; }
    printf 'BUDGET_MAX_TOOLS=4\n' > /dev/null; mkdir -p .ai/project; printf 'BUDGET_MAX_TOOLS=4\nPERF_LOG=0\n' > .ai/project/verify.conf
    for _ in 1 2 3; do o=$(bp s1 | sh "$H/budget-tracker.sh" 2>&1); done
    printf '%s' "$o" | grep -qF 'Llevas 3/4 llamadas en la sesión de /run-epic' && ok 'hooks run-epic: budget-tracker cuenta y avisa al 75 %' || fail "hooks run-epic: budget-tracker imprimió «$o»"
    o=$(bp s2 | sh "$H/budget-tracker.sh" 2>&1)
    [ -z "$o" ] && [ "$(cut -d' ' -f2 "$RT/budget-s2")" = 1 ] && ok 'hooks run-epic: el contador se reinicia con la sesión' || fail "hooks run-epic: la sesión s2 no empezó en 1 («$o»)"
    o=$(bp s1 | sh "$H/budget-tracker.sh" 2>&1)
    printf '%s' "$o" | grep -qF 'Tope de la sesión de /run-epic' && ok 'hooks run-epic: al tope pide cerrar la fase y relevar' || fail "hooks run-epic: al tope imprimió «$o»"
    rm -f "$RT"/budget-* 
    g switch -q epic/04-base; o=$(bp s3 | sh "$H/budget-tracker.sh" 2>&1)
    [ -z "$o" ] && [ ! -e "$RT/budget-s3" ] && ok 'hooks run-epic: budget-tracker no cuenta en una epic/ sin run-epic' || fail 'hooks run-epic: budget-tracker cuenta en una epic/ sin run-epic'

    # phase-brief
    g switch -q epic/03-run
    out=$(printf '{"cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh" --resumen)
    if printf '%s\n' "$out" | grep -qF 'Estado de /run-epic (rama epic/03-run)' && printf '%s\n' "$out" | grep -qF '03-run/01 (fase activa de la épica)' \
        && printf '%s\n' "$out" | grep -qF 'base main' && [ "$(printf '%s\n' "$out" | wc -l)" -lt 25 ]; then ok 'hooks run-epic: phase-brief imprime el resumen de la épica'
    else fail 'hooks run-epic: phase-brief sin el resumen esperado'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    g switch -q epic/04-base
    [ -z "$(printf '{"cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh")" ] && ok 'hooks run-epic: phase-brief no imprime en una epic/ sin run-epic' || fail 'hooks run-epic: phase-brief imprime en una epic/ sin run-epic'
    g switch -q main
    cd "$ROOT" || true
}

# ── El log de desempeño: eventos de los hooks, bin/perf-log.sh, SubagentStop, permisos y latencia ──
test_perf_log() {
    printf '  ◆ log de desempeño (bin/perf-log.sh y los eventos de los hooks)\n'
    command -v git > /dev/null 2>&1 || { fail 'perf-log: hace falta git'; return; }
    HKR="$WORK/perf-repo"; REPO=$HKR; H=$ROOT/core/bin/hooks; PL=$ROOT/core/bin/perf-log.sh
    mkdir -p "$HKR/.ai/epics/05-perf" "$HKR/.ai/project" && cd "$HKR" || return
    git init -q -b main . && printf 'file kit aaa CLAUDE.md\n' > .ai/protocol.lock
    printf -- '- **Épica activa:** 05-perf\n- **Fase activa:** 01\n' > .ai/STATE.md
    printf '# Épica\n\n> **Ejecución:** run-epic\n' > .ai/epics/05-perf/epic-plan.md
    echo x > CLAUDE.md
    g add -A && g commit -q -m 'chore: base' || { fail 'perf-log: no se pudo preparar el repo'; cd "$ROOT" || true; return; }
    RT=$(g rev-parse --git-path phase-runtime); case $RT in /*) ;; *) RT=$HKR/$RT ;; esac
    TSV=$RT/perf-epic_05-perf.tsv
    # pre <id> <orden>: guard-bash (PreToolUse); post <id> [evento] [herramienta]: budget-tracker (PostToolUse)
    pre() { printf '{"session_id":"sp","cwd":"%s","tool_name":"Bash","tool_use_id":"%s","tool_input":{"command":"%s"}}' "$HKR" "$1" "$(hk_esc "$2")" | sh "$H/guard-bash.sh" > /dev/null 2>&1; }
    post() { printf '{"session_id":"sp","cwd":"%s","hook_event_name":"%s","tool_name":"%s","tool_input":{"command":"x"},"tool_response":{"stdout":"tool_use_id"},"tool_use_id":"%s"}' "$HKR" "${2:-PostToolUse}" "${3:-Bash}" "$1" | sh "$H/budget-tracker.sh" > /dev/null 2>&1; }
    n_ev() { if [ -f "$TSV" ]; then awk -F '\t' -v e="$1" '$2 == e { n++ } END { print n + 0 }' "$TSV"; else echo 0; fi; }

    g switch -q -c epic/05-perf
    pre toolu_A 'bash bin/verify.sh --fast'; pre toolu_B 'sh bin/check-docs.sh --strict'
    if [ -f "$RT/t0-toolu_A" ] && [ -f "$RT/t0-toolu_B" ]; then ok 'perf-log: PreToolUse deja un t0 por tool_use_id (dos órdenes a la vez)'; else fail 'perf-log: no hay t0 por tool_use_id'; fi
    sleep 2   # el t0 es la fecha de modificación del archivo (resolución de 1 s)
    post toolu_B; post toolu_A PostToolUseFailure
    if [ ! -e "$RT/t0-toolu_A" ] && [ ! -e "$RT/t0-toolu_B" ] \
        && awk -F '\t' '$2 == "script" && $4 == "bin/verify.sh --fast" && $5 >= 2 && $5 <= 5 && $6 == 1 { a = 1 } $2 == "script" && $4 == "bin/check-docs.sh --strict" && $6 == 0 { b = 1 } END { exit !(a && b) }' "$TSV"; then
        ok 'perf-log: PostToolUse cierra cada script con su duración y rc (el fallo, rc 1) y borra el t0'
    else fail 'perf-log: eventos script mal formados'; sed 's/^/      /' "$TSV" 2> /dev/null; fi
    pre toolu_C 'git commit -m "feat(billing): add totals"'; post toolu_C
    pre toolu_D "git add -A && git commit -m \"\$(cat <<'EOF'
fix(auth)!: x
EOF
)\""; post toolu_D
    if awk -F '\t' '$2 == "commit" && $4 == "feat(billing)" { a = 1 } $2 == "commit" && $4 == "fix(auth)!" { b = 1 } END { exit !(a && b) }' "$TSV"; then
        ok 'perf-log: el evento commit registra tipo(ámbito) tal cual, también con heredoc'
    else fail 'perf-log: evento commit mal formado'; sed 's/^/      /' "$TSV"; fi
    pre toolu_E 'git status --short'
    [ ! -e "$RT/t0-toolu_E" ] && ok 'perf-log: una orden que no es script ni commit no deja t0' || fail 'perf-log: una orden cualquiera dejó t0'
    tsv_n=$(wc -l < "$TSV")   # lo que A1/A2 añaden al log se quita luego: el test de report cuenta eventos
    # A1: el t0 de un script sólo con una orden real (posición de orden), tras quitar los heredocs
    pre_a() { printf '{"session_id":"sp","cwd":"%s","agent_id":"ag1","agent_type":"%s","tool_name":"Bash","tool_use_id":"%s","tool_input":{"command":"%s"}}' "$HKR" "$2" "$1" "$(hk_esc "$3")" | sh "$H/guard-bash.sh" > /dev/null 2>&1; }
    t0name() { [ -f "$RT/t0-$1" ] && awk -F '\t' '{ print $1 "|" $2 }' "$RT/t0-$1"; }
    pre toolu_H1 "cat > x.md <<'EOF'
llama a \`sh bin/contract.sh\` luego
EOF"
    pre toolu_H2 "python3 - <<'E'
print('sh bin/x.sh')
E"
    [ ! -e "$RT/t0-toolu_H1" ] && [ ! -e "$RT/t0-toolu_H2" ] && ok 'perf-log: un heredoc con «sh bin/x.sh» dentro no deja t0' || fail 'perf-log: el cuerpo de un heredoc dejó t0'
    pre toolu_H3 'git commit -m "fix(x): corre sh bin/verify.sh antes"'
    [ "$(t0name toolu_H3)" = 'commit|fix(x)' ] && ok 'perf-log: un git commit con «sh bin/…» en el mensaje deja t0 de tipo commit' || fail "perf-log: commit con sh bin/ en el mensaje: $(t0name toolu_H3)"
    pre toolu_H4 'bash bin/verify.sh --fast 2>&1 | tail -5'
    [ "$(t0name toolu_H4)" = 'script|bin/verify.sh --fast' ] && ok 'perf-log: los argumentos se cortan en la redirección' || fail "perf-log: argumentos con redirección: $(t0name toolu_H4)"
    pre toolu_H5 'cd x && sh bin/check-docs.sh --strict'
    [ "$(t0name toolu_H5)" = 'script|bin/check-docs.sh --strict' ] && ok 'perf-log: «cd x && sh bin/…» cuenta como orden' || fail "perf-log: cd && script: $(t0name toolu_H5)"
    pre toolu_H6 'echo hola sh bin/verify.sh'; pre toolu_H7 'cat x; timeout 30 sh bin/verify.sh --fast'
    [ ! -e "$RT/t0-toolu_H6" ] && [ "$(t0name toolu_H7)" = 'script|bin/verify.sh --fast' ] && ok 'perf-log: fuera de posición de orden no hay t0; tras «timeout n» sí' || fail 'perf-log: posición de orden mal resuelta'
    pre_a toolu_H8 phase-runner 'sh bin/verify.sh --fast'; pre_a toolu_H9 reviewer 'sh bin/verify.sh --fast'; pre_a toolu_H10 'kit:phase-runner' 'sh bin/verify.sh --fast'
    [ -e "$RT/t0-toolu_H8" ] && [ ! -e "$RT/t0-toolu_H9" ] && [ -e "$RT/t0-toolu_H10" ] && ok 'perf-log: phase-runner (también con espacio de nombres) deja t0 y reviewer no' || fail 'perf-log: t0 del subagente mal resuelto'
    rm -f "$RT"/t0-toolu_H*
    # A2: el PostToolUse del phase-runner sólo cierra el t0, sin tocar el contador de la sesión
    post_a() { printf '{"session_id":"sp","cwd":"%s","hook_event_name":"PostToolUse","agent_id":"ag1","agent_type":"%s","tool_name":"Bash","tool_input":{"command":"x"},"tool_response":{"stdout":"x"},"tool_use_id":"%s"}' "$HKR" "$2" "$1" | sh "$H/budget-tracker.sh" > /dev/null 2>&1; }
    nsc=$(n_ev script); bsum=$(cksum "$RT/budget-sp" 2> /dev/null)
    pre_a toolu_R1 phase-runner 'sh bin/verify.sh --fast'; sleep 1; post_a toolu_R1 phase-runner
    pre_a toolu_R2 reviewer 'sh bin/verify.sh --fast'; post_a toolu_R2 reviewer
    if [ "$(n_ev script)" = "$((nsc + 1))" ] && [ ! -e "$RT/t0-toolu_R1" ] && [ "$(cksum "$RT/budget-sp" 2> /dev/null)" = "$bsum" ] \
        && [ ! -e "$RT/budget-ag1" ] && awk -F '\t' '$2 == "script" && $4 == "bin/verify.sh --fast" && $5 >= 1 { a = 1 } END { exit !a }' "$TSV"; then
        ok 'perf-log: el PostToolUse de phase-runner cierra su t0 (evento script con duración) y no toca el contador'
    else fail 'perf-log: el PostToolUse del phase-runner no cerró bien'; tail -3 "$TSV" | sed 's/^/      /'; fi
    head -n "$tsv_n" "$TSV" > "$TSV.x" && mv "$TSV.x" "$TSV"
    # ask, budget y ctx
    post toolu_F PostToolUse AskUserQuestion
    [ "$(n_ev ask)" = 1 ] && ok 'perf-log: AskUserQuestion registra un evento ask' || fail 'perf-log: sin evento ask'
    printf 'BUDGET_MAX_TOOLS=4\n' > .ai/project/verify.conf; rm -f "$RT"/budget-sp
    for _ in 1 2 3; do post toolu_G PostToolUse Read; done
    [ "$(n_ev budget)" = 1 ] && awk -F '\t' '$2 == "budget" && $4 == "3/4" && $5 == 75 { a = 1 } END { exit !a }' "$TSV" && ok 'perf-log: el aviso del 75 % registra un evento budget (3/4, 75)' || fail "perf-log: eventos budget: $(n_ev budget)"
    rm -f "$RT"/budget-sp
    printf '{"message":{"usage":{"input_tokens":10,"cache_read_input_tokens":90000,"cache_creation_input_tokens":0}}}\n' > "$WORK/perf-tr.jsonl"
    printf 'epic/05-perf 4 150 0 0 0 1\n' > "$RT/budget-sp"
    printf '{"session_id":"sp","cwd":"%s","tool_name":"Read","transcript_path":"%s"}' "$HKR" "$WORK/perf-tr.jsonl" | sh "$H/budget-tracker.sh" > /dev/null 2>&1
    read -r _b _n _t _c _e ltok _p < "$RT/budget-sp"
    if awk -F '\t' '$2 == "ctx" && $4 == 90010 && $5 == 5 { a = 1 } END { exit !a }' "$TSV" && [ "$ltok" = 90010 ]; then
        ok 'perf-log: cada 5 llamadas, evento ctx y el último contexto queda en el estado de la sesión'
    else fail 'perf-log: sin evento ctx'; fi
    # compact (PreCompact → phase-brief --resumen)
    printf '{"session_id":"sp","cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh" --resumen > /dev/null
    printf '{"session_id":"sp","cwd":"%s"}' "$HKR" | sh "$H/phase-brief.sh" > /dev/null
    [ "$(n_ev compact)" = 1 ] && ok 'perf-log: PreCompact registra compact (SessionStart no)' || fail "perf-log: eventos compact: $(n_ev compact)"
    # SubagentStop
    printf '{"timestamp":"2026-12-02T10:00:00.000Z","message":{"model":"claude-sonnet-5-5"}}\n{"timestamp":"2026-12-02T10:01:10.500Z","message":{"usage":{"input_tokens":5,"cache_read_input_tokens":90000,"cache_creation_input_tokens":10,"output_tokens":300}}}\n{"timestamp":"2026-12-02T10:01:11.000Z","message":{"usage":{"input_tokens":5,"output_tokens":120}}}\n' > "$WORK/perf-agent.jsonl"
    printf '{"session_id":"sp","cwd":"%s","agent_type":"reviewer","agent_transcript_path":"%s"}' "$HKR" "$WORK/perf-agent.jsonl" | sh "$H/subagent-stop.sh"; rc=$?
    printf '{"session_id":"sp","cwd":"%s","agent_type":"explorer","agent_transcript_path":"/no/existe"}' "$HKR" | sh "$H/subagent-stop.sh"
    if [ "$rc" = 0 ] && awk -F '\t' '$2 == "agent" && $4 == "reviewer" && $5 == "claude-sonnet-5-5" && $6 == "71/420/90015" { a = 1 } $2 == "agent" && $4 == "explorer" && $6 == "?/?/?" { b = 1 } END { exit !(a && b) }' "$TSV"; then
        ok 'perf-log: SubagentStop anota agent_type, modelo, duración, tokens y contexto máximo (con «?» si falta el transcript)'
    else fail 'perf-log: evento agent mal formado'; sed 's/^/      /' "$TSV"; fi
    # el árbol sigue limpio (verify.conf lo creó el test)
    [ -z "$(g status --porcelain | grep -v '^?? .ai/project/')" ] && ok 'perf-log: el log vive fuera del árbol (git status limpio)' || fail 'perf-log: ensucia git status'
    # PERF_LOG=0: ni t0 ni eventos
    n0=$(wc -l < "$TSV"); rm -f "$RT"/budget-sp
    printf 'PERF_LOG=${PERF_LOG:-0}\n' > .ai/project/verify.conf
    pre toolu_H 'bash bin/verify.sh --fast'; post toolu_H; post toolu_I PostToolUse AskUserQuestion
    [ ! -e "$RT/t0-toolu_H" ] && [ "$(wc -l < "$TSV")" = "$n0" ] && ok 'perf-log: PERF_LOG=0 en verify.conf apaga el log' || fail 'perf-log: PERF_LOG=0 de verify.conf no apaga'
    rm -f "$RT"/budget-sp
    n0=$(wc -l < "$TSV"); : > .ai/project/verify.conf
    export PERF_LOG=0; pre toolu_J 'bash bin/verify.sh --fast'; post toolu_J; post toolu_J2 PostToolUse AskUserQuestion; unset PERF_LOG
    [ "$(wc -l < "$TSV")" = "$n0" ] && ok 'perf-log: PERF_LOG=0 del entorno apaga el log' || fail 'perf-log: PERF_LOG=0 del entorno no apaga'
    # en main y sin run-epic no se anota; en phase/*/* sí
    rm -f "$RT"/budget-sp; g switch -q main
    pre toolu_K 'bash bin/verify.sh --fast'; [ ! -e "$RT/t0-toolu_K" ] && ok 'perf-log: en main no deja t0' || fail 'perf-log: dejó t0 en main'
    g switch -q -c epic/06-base; pre toolu_L 'bash bin/verify.sh --fast'
    [ ! -e "$RT/t0-toolu_L" ] && ok 'perf-log: en una epic/ sin run-epic no deja t0' || fail 'perf-log: dejó t0 en una epic/ sin run-epic'
    g switch -q -c phase/05-perf/01 main
    pre toolu_M 'bash bin/verify.sh --fast'; post toolu_M
    awk -F '\t' '$2 == "script" { n++ } END { exit !(n == 1) }' "$RT/perf-phase_05-perf_01.tsv" 2> /dev/null && ok 'perf-log: los eventos se emiten también en phase/*/*' || fail 'perf-log: sin eventos en phase/*/*'
    g switch -q main
    # barrido: t0 huérfano de más de un día y perf de más de 14 días
    touch -t 202001010000 "$RT/t0-viejo" "$RT/perf-viejo.tsv"; : > "$RT/t0-reciente"; rm -f "$RT"/budget-sp
    g switch -q epic/05-perf; post toolu_N PostToolUse Read
    [ ! -e "$RT/t0-viejo" ] && [ ! -e "$RT/perf-viejo.tsv" ] && [ -e "$RT/t0-reciente" ] && ok 'perf-log: el barrido borra t0 de >1 día y perf de >14 días, y deja lo reciente' || fail 'perf-log: el barrido no limpió bien'

    # gate
    rm -f "$RT"/budget-*; printf 'epic/05-perf 130 150 0 0 100000 1\n' > "$RT/budget-sp"
    o=$(sh "$PL" gate 05-perf); printf '%s' "$o" | grep -q '^RELEVO.*llamadas 130 ≥ 120' && ok 'perf-log gate: RELEVO por llamadas' || fail "perf-log gate dio «$o»"
    awk -F '\t' '$2 == "relay" { n++ } END { exit !n }' "$TSV" && ok 'perf-log gate: anota el evento relay' || fail 'perf-log gate: sin evento relay'
    printf 'epic/05-perf 20 150 0 0 150000 1\n' > "$RT/budget-sp"
    o=$(sh "$PL" gate 05-perf); printf '%s' "$o" | grep -q '^RELEVO.*contexto 150000' && ok 'perf-log gate: RELEVO por contexto' || fail "perf-log gate dio «$o»"
    printf 'epic/05-perf 20 150 0 0 100000 1\n' > "$RT/budget-sp"
    o=$(sh "$PL" gate 05-perf); printf '%s' "$o" | grep -q '^SEGUIR' && ok 'perf-log gate: SEGUIR bajo los umbrales' || fail "perf-log gate dio «$o»"
    o=$(EPIC_RELAY_TOOLS=10 sh "$PL" gate 05-perf); printf '%s' "$o" | grep -q '^RELEVO' && ok 'perf-log gate: EPIC_RELAY_TOOLS del entorno baja el umbral' || fail "perf-log gate (entorno) dio «$o»"
    printf 'EPIC_RELAY_CONTEXT=${EPIC_RELAY_CONTEXT:-90000}\n' > .ai/project/verify.conf
    o=$(sh "$PL" gate 05-perf); printf '%s' "$o" | grep -q '^RELEVO' && ok 'perf-log gate: EPIC_RELAY_CONTEXT de verify.conf mueve el umbral' || fail "perf-log gate (verify.conf) dio «$o»"
    : > .ai/project/verify.conf
    sh "$PL" gate > /dev/null 2>&1; [ $? = 2 ] && ok 'perf-log: sin slug sale 2' || fail 'perf-log: sin slug no sale 2'

    # report: start, trabajo, close; con fechas fijadas
    t=$(date +%s); gc() { GIT_AUTHOR_DATE="$1 +0000" GIT_COMMITTER_DATE="$1 +0000" git -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false commit -q --allow-empty -m "$2"; }
    gc $((t - 600)) 'chore(epic-05): start'; gc $((t - 500)) 'feat(billing): totals'; gc $((t - 300)) 'chore(phase-05-01): close'
    gc $((t - 200)) 'chore(epic-05): resume'; gc $((t - 100)) 'chore(phase-05-02): close'
    {
        printf '%s\tctx\tsp\t60000\t5\t-\n%s\tctx\tsp\t90000\t10\t-\n' "$((t - 550))" "$((t - 310))"
        printf '%s\tagent\tsp\tphase-runner\tclaude-sonnet-5-5\t120/5000/150000\n' "$((t - 290))"
        printf '%s\tagent\tsp\tphase-runner\tclaude-sonnet-5-5\t10/50/10000\n' "$((t - 270))"
        printf '%s\tagent\tsp\tphase-runner\tclaude-sonnet-5-5\t10/800/40000\n' "$((t - 170))"
        printf '%s\tagent\tsp\treviewer\tm\t10/20\n' "$((t - 280))"
    } >> "$TSV"
    rep=$(sh "$PL" report 05-perf)
    if printf '%s\n' "$rep" | grep -q '^| 05-01 | .*| 5m00s | 2 | 2m00s/5000/150000 |$' \
        && printf '%s\n' "$rep" | grep -q '^| 05-02 | .*| 1m40s | 1 | 0m10s/800/40000 |$' \
        && printf '%s\n' "$rep" | grep -q '^| phase-runner | 3 | claude-sonnet-5-5 | 2m20s | 5850 | 150000 |$' \
        && printf '%s\n' "$rep" | grep -q '^| reviewer | 1 | m | 0m10s | 20 | — |$' \
        && printf '%s\n' "$rep" | grep -q 'del mayor ejecutor: 150000 tokens' \
        && printf '%s\n' "$rep" | grep -q '^| bin/verify.sh --fast | 1 | 0m0[2-5]s | 0m0[2-5]s | 1 |$' && printf '%s\n' "$rep" | grep -q '^| reviewer | 1 | claude-sonnet-5-5 | 1m11s | 420 | 90015 |$' \
        && printf '%s\n' "$rep" | grep -q 'relevos: 4'; then ok 'perf-log report: fases entre start/resume y close, atribución de phase-runner por inicio real, scripts, agentes y eventos'
    else fail 'perf-log report: tabla inesperada'; printf '%s\n' "$rep" | sed 's/^/      /'; fi
    # un «close fix» no es una fase; y otra épica cerrada en main no entra en el reporte de la 02
    gc $((t - 50)) 'chore(phase-05-02): close fix'
    rep=$(sh "$PL" report 05-perf)
    [ "$(printf '%s\n' "$rep" | grep -c '^| 05-0')" = 2 ] && ok 'perf-log report: «close fix» no crea una fila de fase' || { fail 'perf-log report: «close fix» creó una fila'; printf '%s\n' "$rep" | sed 's/^/      /'; }
    g switch -q main; gc $((t - 5000)) 'chore(epic-01): start'; gc $((t - 4900)) 'chore(phase-01-01): close'; gc $((t - 4800)) 'chore(phase-01-02): close'
    g switch -q -c epic/02-otra; gc $((t - 400)) 'chore(epic-02): start'; gc $((t - 300)) 'chore(phase-02-01): close'
    rep=$(sh "$PL" report --final 02-otra)
    if printf '%s\n' "$rep" | grep -q '^| 02-01 ' && ! printf '%s\n' "$rep" | grep -q '^| 01-0'; then ok 'perf-log report: sólo lista las fases de la épica (no las de otra, cerrada en main)'
    else fail 'perf-log report: mezcla fases de otra épica'; printf '%s\n' "$rep" | sed 's/^/      /'; fi
    g switch -q epic/05-perf
    rep=$(sh "$PL" report --tramo 05-perf)
    if printf '%s\n' "$rep" | grep -q ', tramo)' && printf '%s\n' "$rep" | grep -q '^| 05-02 ' && ! printf '%s\n' "$rep" | grep -q '^| 05-01 '; then ok 'perf-log report --tramo: sólo desde el último resume'
    else fail 'perf-log report --tramo: ventana inesperada'; printf '%s\n' "$rep" | sed 's/^/      /'; fi
    [ -z "$(g status --porcelain | grep -v '^?? .ai/project/')" ] && ok 'perf-log: el reporte no ensucia el árbol' || fail 'perf-log: el reporte ensucia el árbol'

    # settings.json de los tres stacks: push a epic/* permitido; a main (y variantes) sigue denegado; una sola regla de perf-log
    for s in laravel nextjs expo; do
        sj=$ROOT/stacks/$s/.claude/settings.json
        allow=$(awk '/"deny": *\[/ { exit } { print }' "$sj" | grep -o '"Bash([^"]*)"' | sed 's/^"Bash(//; s/)"$//')
        deny=$(awk '/"deny": *\[/ { f = 1 } f { print }' "$sj" | grep -o '"Bash([^"]*)"' | sed 's/^"Bash(//; s/)"$//')
        hit() { # <lista> <orden>: ¿alguna regla de la lista la casa?
            printf '%s\n' "$1" | while IFS= read -r r; do
                [ -n "$r" ] || continue
                # shellcheck disable=SC2254  # la regla es el patrón
                case "$2" in $r) echo y; break ;; esac
            done | grep -q y; }
        if hit "$allow" 'git push origin epic/04-demo' && hit "$allow" 'git push -u origin epic/04-demo'; then ok "perf-log: $s permite git push [-u] origin epic/*"; else fail "perf-log: $s no permite el push a epic/*"; fi
        bad=''
        for c in 'git push origin main' 'git push -u origin main' 'git push origin HEAD:main' 'git push origin epic/04-demo:main' 'git push -f origin epic/04-demo' \
            'git push origin epic/04-demo --force' 'git push origin +epic/04-demo' 'git push origin --delete epic/04-demo'; do
            hit "$deny" "$c" || bad="$bad «$c»"
        done
        [ -z "$bad" ] && ok "perf-log: $s sigue denegando los push a main, forzados, con «:» o borrados, aun junto a epic/*" || fail "perf-log: $s no deniega:$bad"
        if hit "$allow" 'git push origin main'; then fail "perf-log: $s permite git push origin main"; else ok "perf-log: $s no permite git push origin main"; fi
        [ "$(printf '%s\n' "$allow" | grep -c 'perf-log')" = 1 ] && ok "perf-log: $s tiene una sola regla allow para perf-log.sh" || fail "perf-log: $s: reglas de perf-log.sh distintas de 1"
        if hit "$allow" 'sh bin/perf-log.sh gate 04-demo' && hit "$allow" 'sh bin/perf-log.sh report --tramo 04-demo'; then ok "perf-log: $s permite gate y report"; else fail "perf-log: $s no permite gate o report"; fi
        grep -q '"SubagentStop"' "$sj" && ok "perf-log: $s registra SubagentStop" || fail "perf-log: $s sin SubagentStop"
    done

    # Latencia: el coste del log por llamada de hook, con el log encendido frente a PERF_LOG=0. Se alternan las dos
    # variantes llamada a llamada (así la deriva de la máquina cae en ambas) y se promedian 40 pares, alternando el orden; hasta 2 rondas:
    # sólo falla si las dos pasan de 3 ms.
    g switch -q epic/05-perf; : > .ai/project/verify.conf
    rd1=$(printf '{"session_id":"sl1","cwd":"%s","tool_name":"Read"}' "$HKR"); rd0=$(printf '{"session_id":"sl0","cwd":"%s","tool_name":"Read"}' "$HKR")
    pb=$(printf '{"session_id":"sl","cwd":"%s","tool_name":"Bash","tool_use_id":"toolu_L1","tool_input":{"command":"bash bin/verify.sh --fast"}}' "$HKR")
    pairs() { # <hook> <payload ON> <payload OFF>: centésimas de ms de más por llamada con el log (vacío sin date +%N)
        a=$(date +%s%N); case $a in *N*) echo ''; return ;; esac
        on=0; off=0; i=0
        while [ "$i" -lt 20 ]; do
            if [ $((i % 2)) -eq 0 ]; then
                a=$(date +%s%N); printf '%s' "$2" | PERF_LOG=1 sh "$H/$1.sh" > /dev/null 2>&1; b=$(date +%s%N); on=$((on + b - a))
                a=$(date +%s%N); printf '%s' "$3" | PERF_LOG=0 sh "$H/$1.sh" > /dev/null 2>&1; b=$(date +%s%N); off=$((off + b - a))
            else
                a=$(date +%s%N); printf '%s' "$3" | PERF_LOG=0 sh "$H/$1.sh" > /dev/null 2>&1; b=$(date +%s%N); off=$((off + b - a))
                a=$(date +%s%N); printf '%s' "$2" | PERF_LOG=1 sh "$H/$1.sh" > /dev/null 2>&1; b=$(date +%s%N); on=$((on + b - a))
            fi
            i=$((i + 1))
        done
        echo $(((on - off) / 20 / 10000))
    }
    if [ -n "$(pairs budget-tracker "$rd1" "$rd0")" ]; then
        lat_case() { # <hook> <payload ON> <payload OFF> <qué>: antes de afirmar nada, mide el ruido (OFF contra OFF)
            noise=$(pairs "$1" "$3" "$3"); d=$(pairs "$1" "$2" "$3")
            case $noise in -*) noise=${noise#-} ;; esac
            printf '      latencia: %s, %s: +%s centésimas de ms por llamada con el log (ruido de la máquina: %s)\n' "$1" "$4" "$d" "$noise"
            if [ "$noise" -gt 150 ]; then ok "perf-log: latencia de $1 no medible ahora (ruido de ${noise} centésimas de ms > 150): se mide a solas"
            elif [ "$d" -le 300 ]; then ok "perf-log: el log añade ≤ 3 ms a $1 en $4"
            else fail "perf-log: el log añade $d centésimas de ms a $1 en $4 (más de 300, con ruido de $noise)"; fi
        }
        lat_case budget-tracker "$rd1" "$rd0" 'una llamada corriente (Read)'
        lat_case guard-bash "$pb" "$pb" 'un script de bin/ (la única orden que escribe un t0)'
    else ok 'perf-log: sin date +%N (busybox) no se mide la latencia aquí'; fi
    g switch -q main; cd "$ROOT" || true
}

# ── docs/vps/doctor.sh, con un PATH de stubs ────────────────────────────────
# El PATH sólo tiene stubs de las herramientas del VPS, que responden como un VPS preparado (STUB_NODE cambia la
# versión de Node), y las utilidades que usa el script.
# shellcheck disable=SC2016  # el stub se escribe tal cual
test_doctor() {
    printf '◆ docs/vps/doctor.sh\n'
    stubs="$WORK/doctor-path"
    mkdir -p "$stubs"
    printf '%s\n' '#!/bin/sh' 'case "${0##*/} $*" in' \
        "    'php -r'*) printf 8.4.1 ;;" \
        "    'php -m') echo pdo_pgsql ;;" \
        '    "node --version") echo "${STUB_NODE:-v22.3.0}" ;;' \
        "    'claude auth status') echo '{\"loggedIn\": true, \"authMethod\": \"claude.ai\"}' ;;" \
        "    'psql '*) echo '1|f' ;;" \
        'esac' > "$stubs/stub"
    chmod +x "$stubs/stub"
    for c in git gh claude tmux gitleaks php composer node npm psql; do ln -s stub "$stubs/$c"; done
    for u in sed grep id; do ln -s "$(command -v "$u")" "$stubs/$u"; done
    shell=$(command -v sh)
    doctor() { PATH="$stubs" STUB_NODE=${STUB_NODE:-} "$shell" "$ROOT/docs/vps/doctor.sh" "$@" 2>&1; }

    if out=$(doctor) && printf '%s\n' "$out" | grep -qF 'no falta nada'; then ok 'con todo, no falta nada'
    else fail 'con todo, dice que falta algo:'; printf '%s\n' "$out" | grep '✗' | sed 's/^/      /'; fi
    rm "$stubs/gitleaks"
    if ! out=$(doctor) && printf '%s\n' "$out" | grep -qF 'gitleaks: falta'; then ok 'sin gitleaks en el PATH, lo reporta'
    else fail 'sin gitleaks en el PATH, no lo reporta'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    ln -s stub "$stubs/gitleaks"
    if ! out=$(STUB_NODE=v20.1.0 doctor) && printf '%s\n' "$out" | grep -qF 'node v20.1.0: hace falta 22'; then
        ok 'con Node 20, pide 22'
    else fail 'con Node 20, no pide 22'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    echo 'APP_KEY=x' > "$WORK/staging.env"
    if ! out=$(doctor --env "$WORK/staging.env") && printf '%s\n' "$out" | grep -qF "puede leer $WORK/staging.env"; then
        ok 'un .env de staging que el usuario de los agentes puede leer falla'
    else fail 'un .env de staging legible no falla'; printf '%s\n' "$out" | sed 's/^/      /'; fi
}

# ── docs/vps/rc-reaper.sh y bin/end-session.sh, con procesos de mentira ────
# Un «servidor» (sh) con un hijo por caso; cada hijo tiene abierto su directorio tasks, como una sesión de verdad.
test_reaper() {
    printf '◆ docs/vps/rc-reaper.sh\n'
    r="$WORK/reaper"; t="$r/tmp"; h="$r/home"
    mkdir -p "$h/projects/p" "$h/session-close"
    now=$(date +%s)
    spawn() { # <id> <minutos de inactividad>
        mkdir -p "$t/p/$1/tasks"; : > "$h/projects/p/$1.jsonl"
        touch -d "@$((now - $2 * 60))" "$h/projects/p/$1.jsonl"
    }
    spawn marcada-vieja 10; spawn marcada-reciente 1; spawn libre-1h 60; spawn libre-80h $((80 * 60))
    spawn marcada-con-hijo 10; spawn marcada-otro-pid 10; spawn sin-transcript 0; rm -f "$h/projects/p/sin-transcript.jsonl"
    (
        for id in marcada-vieja marcada-reciente libre-1h libre-80h marcada-otro-pid sin-transcript; do
            sh -c "exec 9<'$t/p/$id/tasks'; exec sleep 600" &
        done
        sh -c "exec 9<'$t/p/marcada-con-hijo/tasks'; sleep 600 & wait" &
        wait
    ) > /dev/null 2>&1 &
    server=$!
    sleep 1
    pid_of() {
        for c in $(pgrep -P "$server"); do
            for fd in "/proc/$c"/fd/*; do
                case $(readlink "$fd" 2> /dev/null) in */"$1"/tasks) echo "$c"; return ;; esac
            done
        done
    }
    for id in marcada-vieja marcada-reciente marcada-con-hijo; do printf '%s\n' "$(pid_of "$id")" > "$h/session-close/$id"; done
    printf '1\n' > "$h/session-close/marcada-otro-pid"
    reap() { RC_PARENTS=$server RC_TMP=$t RC_HOME=$h RC_MEMKB=8000000 sh "$ROOT/docs/vps/rc-reaper.sh" "$@" 2>&1; }

    out=$(reap --dry-run)
    if [ "$(printf '%s\n' "$out" | grep -c '^rc-reaper:')" = 2 ] && printf '%s\n' "$out" | grep -q 'marcada-vieja marca' \
       && printf '%s\n' "$out" | grep -q 'libre-80h inactividad'; then
        ok '--dry-run lista sólo la marcada con el turno terminado y la de 80 h sin marca'
    else fail '--dry-run no listó lo esperado:'; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if kill -0 "$(pid_of marcada-vieja)" 2> /dev/null; then ok '--dry-run no mata nada'; else fail '--dry-run mató una sesión'; fi

    out=$(RC_MEMKB=500000 reap --dry-run)
    if printf '%s\n' "$out" | grep -q 'libre-80h' && ! printf '%s\n' "$out" | grep -q 'libre-1h'; then
        ok 'con poca RAM el umbral baja a 24 h, y una de 1 h sigue a salvo'
    else fail 'con poca RAM no listó lo esperado'; fi

    victim=$(pid_of marcada-vieja)
    reap > /dev/null
    sleep 1
    if ! kill -0 "$victim" 2> /dev/null && [ -n "$(pid_of marcada-reciente)" ] && [ -n "$(pid_of libre-1h)" ] \
       && [ -n "$(pid_of marcada-con-hijo)" ] && [ -n "$(pid_of marcada-otro-pid)" ] && [ -n "$(pid_of sin-transcript)" ] \
       && [ -z "$(pid_of libre-80h)" ] && [ ! -e "$h/session-close/marcada-vieja" ]; then
        ok 'cierra las dos y borra su marca; respeta reciente, 1 h, con hijos, pid ajeno y sin transcript'
    else fail 'rc-reaper cerró o dejó vivas sesiones que no debía'; fi
    for c in $(pgrep -P "$server"); do pkill -P "$c" 2> /dev/null; kill "$c" 2> /dev/null; done
    kill "$server" 2> /dev/null

    out=$(HOME="$r/h2" CLAUDE_PID=4242 CLAUDE_CODE_SESSION_ID=abc-1 sh "$ROOT/core/bin/end-session.sh" probando)
    if [ "$(sed -n 1p "$r/h2/.claude/session-close/abc-1")" = 4242 ] && [ "$(sed -n 3p "$r/h2/.claude/session-close/abc-1")" = probando ]; then
        ok 'end-session escribe la marca con el pid y el motivo'
    else fail 'end-session no escribió la marca'; fi
    if out=$(env -u CLAUDE_PID -u CLAUDE_CODE_SESSION_ID HOME="$r/h3" sh "$ROOT/core/bin/end-session.sh") && [ ! -e "$r/h3" ]; then
        ok 'end-session sin variables de Claude Code no hace nada'
    else fail 'end-session sin variables escribió algo o falló'; fi
}

# ── docs/vps/: los scripts del staging ──────────────────────────────────────
# Lo que se puede probar sin un VPS: cómo rechazan un uso malo y que las plantillas sólo usan marcadores que los
# scripts sustituyen. El resto lo prueba un VPS de verdad (o un contenedor con systemd) al instalarlo.
test_staging() {
    printf '◆ docs/vps/ (staging)\n'
    shell=$(command -v sh)
    for s in bootstrap staging-newapp staging-deploy staging-rmapp dev-setup admin-setup; do
        if "$shell" -n "$ROOT/docs/vps/$s.sh" 2> /dev/null; then ok "$s.sh: sintaxis"; else fail "$s.sh: no parsea"; fi
    done
    # shellcheck disable=SC2016
    if bad=$(grep -oh '@@[A-Z_]*@@' "$ROOT"/docs/vps/templates/* | sort -u | grep -vxE '@@(APP|DOMAIN|PORT|PHP)@@'); [ -z "$bad" ]; then
        ok 'las plantillas sólo usan @@APP@@, @@DOMAIN@@, @@PORT@@ y @@PHP@@'
    else fail "una plantilla usa un marcador que ningún script sustituye: $bad"; fi
    missing=''
    sed -n 's/^ *render \([a-z.-]*\) .*/\1/p' "$ROOT/docs/vps/staging-newapp.sh" > "$WORK/renders"
    while read -r t; do
        [ -f "$ROOT/docs/vps/templates/$t" ] || missing="$missing $t"
    done < "$WORK/renders"
    if [ -z "$missing" ]; then ok 'cada plantilla que renderiza staging-newapp existe'; else fail "falta la plantilla:$missing"; fi

    code=0; "$shell" "$ROOT/docs/vps/staging-deploy.sh" 'Mala_App' > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'staging-deploy rechaza un nombre de app no válido'; else fail "staging-deploy con un nombre malo sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/staging-deploy.sh" mi-app todo > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'staging-deploy rechaza un ámbito que no es api, web ni all'; else fail "staging-deploy con un ámbito malo sale con $code, no con 2"; fi
    code=0; STAGING_CONF_DIR="$WORK/sin-staging" "$shell" "$ROOT/docs/vps/staging-deploy.sh" mi-app > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 1 ]; then ok 'staging-deploy de una app que no existe falla'; else fail "staging-deploy de una app que no existe sale con $code, no con 1"; fi
    code=0; "$shell" "$ROOT/docs/vps/staging-newapp.sh" 'Mala_App' --api org/repo > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'staging-newapp rechaza un nombre de app no válido'; else fail "staging-newapp con un nombre malo sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/staging-rmapp.sh" 'Mala_App' > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'staging-rmapp rechaza un nombre de app no válido'; else fail "staging-rmapp con un nombre malo sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/dev-setup.sh" > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'dev-setup sin carpeta se rechaza'; else fail "dev-setup sin carpeta sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/dev-setup.sh" "$WORK/no-existe" > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'dev-setup rechaza una carpeta que no existe'; else fail "dev-setup con una carpeta que no existe sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/dev-setup.sh" --db 'Mala-Base' "$WORK" > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'dev-setup rechaza un nombre de base no válido'; else fail "dev-setup con un nombre de base malo sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/admin-setup.sh" > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'admin-setup sin usuario se rechaza'; else fail "admin-setup sin usuario sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/admin-setup.sh" root > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'admin-setup no crea un administrador llamado root, agentes ni staging'; else fail "admin-setup root sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/admin-setup.sh" 'Mal Nombre' > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'admin-setup rechaza un nombre de usuario no válido'; else fail "admin-setup con un nombre malo sale con $code, no con 2"; fi
    code=0; "$shell" "$ROOT/docs/vps/bootstrap.sh" > /dev/null 2>&1 || code=$?
    if [ "$code" -eq 2 ]; then ok 'bootstrap sin --domain se rechaza'; else fail "bootstrap sin --domain sale con $code, no con 2"; fi
}

# ── docs/guia.md: cada ruta que cita existe ─────────────────────────────────
# guide_paths <guía>: lo que cita, una ruta por línea. «enlace <ruta>», el destino relativo de un enlace; «ruta
# <ruta>», una palabra del código (en línea o en un bloque) que acaba en / o en una extensión de archivo del kit. Lo
# que lleva <…>, * o {…} es un patrón, lo que empieza por / es una skill y `.md` sola es una extensión: no son rutas.
guide_paths() {
    awk '
        function words(s,   n, i, w, a) {
            n = split(s, a, /[ \t]+/)
            for (i = 1; i <= n; i++) {
                w = a[i]; sub(/^[("«]+/, "", w); sub(/[,;:.)»]+$/, "", w)
                if (w ~ /[<>*{}]|:\/\/|^\/|^\.[a-z]+$/) continue
                if (w ~ /\/$/ || w ~ /\.(md|sh|json|yml|conf|lock|mjs|ts|php|neon|service|txt)$/) print "ruta " w
            }
        }
        /^```/ { f = !f; next }
        f { words($0); next }
        {
            s = $0
            while (match(s, /`[^`]+`/)) { words(substr(s, RSTART + 1, RLENGTH - 2)); s = substr(s, RSTART + RLENGTH) }
            s = $0
            while (match(s, /\]\([^)]+\)/)) {
                l = substr(s, RSTART + 2, RLENGTH - 3); s = substr(s, RSTART + RLENGTH)
                sub(/#.*/, "", l)
                if (l != "" && l !~ /:\/\//) print "enlace " l
            }
        }' "$1"
}

# guide_missing <guía> <carpeta de sus enlaces> <raíz…>: lo que cita la guía y no existe. Un enlace, desde su
# carpeta; una ruta, en alguna de las raíces (el kit y las instalaciones), y ai-protocol/ es el kit.
guide_missing() {
    gm_guide=$1 gm_dir=$2
    shift 2
    guide_paths "$gm_guide" | while read -r kind p; do
        if [ "$kind" = enlace ]; then
            [ -e "$gm_dir/$p" ] && continue
        else
            q=${p#../}; q=${q#ai-protocol/}
            for r in "$@"; do [ -e "$r/$q" ] && continue 2; done
        fi
        printf '%s\n' "$p"
    done
}

# Las rutas de la guía, frente al kit y a las instalaciones de prueba de los dos stacks, que tienen la épica del
# ejemplo; si este run sólo instaló uno, instala el otro. Y al revés: una ruta que no existe se reporta.
# shellcheck disable=SC2016  # las comillas invertidas son literales
test_guide() {
    printf '◆ docs/guia.md\n'
    # Instalaciones propias: este bloque corre a la vez que los de cada stack, que usan $WORK/<stack>.
    for k in laravel nextjs; do
        case "$k" in laravel) SIBLING=frontend ;; nextjs) SIBLING=backend ;; esac
        install "$k" "$WORK/guide-$k" || { fail "no se pudo instalar $k para comprobar la guía"; return; }
    done
    n=$(guide_paths "$ROOT/docs/guia.md" | sort -u | grep -c .)
    missing=$(guide_missing "$ROOT/docs/guia.md" "$ROOT/docs" "$ROOT" "$WORK/guide-laravel" "$WORK/guide-nextjs" | sort -u)
    if [ -z "$missing" ]; then ok "las $n rutas y scripts que cita existen en el kit o en una instalación"
    else fail 'cita rutas que no existen:'; printf '%s\n' "$missing" | sed 's/^/      /'; fi
    cp "$ROOT/docs/guia.md" "$WORK/guia-rota.md"
    printf '\nVer `bin/no-existe.sh` y [esto](no-existe.md).\n' >> "$WORK/guia-rota.md"
    missing=$(guide_missing "$WORK/guia-rota.md" "$ROOT/docs" "$ROOT" "$WORK/guide-laravel" "$WORK/guide-nextjs" | tr '\n' ' ')
    if [ "$missing" = 'bin/no-existe.sh no-existe.md ' ]; then ok 'una ruta o un enlace que no existen se reportan'
    else fail "con una ruta y un enlace que no existen, reporta «$missing»"; fi
}

# ── La carpeta de proyecto (install.sh --workspace) ─────────────────────────
# Sin stack ni lock: la plantilla workspace/ en una carpeta temporal, con git.
test_workspace() {
    printf '◆ carpeta de proyecto (install.sh --workspace)\n'
    ws="$WORK/workspace"
    ws_run() { sh "$ROOT/install.sh" --workspace --target "$ws" --repos api,web "$@" 2>&1; }

    out=$(ws_run --dry-run); rc=$?
    if [ "$rc" -eq 0 ] && [ ! -e "$ws" ] && printf '%s\n' "$out" | grep -qE '\+ ROADMAP\.md +copiado'; then
        ok '--dry-run dice qué haría y no escribe nada'
    else fail "--dry-run salió $rc o escribió algo:"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    out=$(ws_run); rc=$?
    if [ "$rc" -eq 0 ] && [ -f "$ws/CLAUDE.md" ] && [ -f "$ws/ROADMAP.md" ] && [ -f "$ws/reference/README.md" ] \
       && [ -d "$ws/.git" ] && [ "$(git -C "$ws" symbolic-ref --short HEAD)" = main ] && [ -z "$(git -C "$ws" log --oneline 2>/dev/null)" ]; then
        ok 'crea CLAUDE.md, ROADMAP.md y reference/, y un repo git en main sin commits'
    else fail "no crea la plantilla o el repo git (salió $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi
    if grep -qxF '/api/' "$ws/.gitignore" && grep -qxF '/web/' "$ws/.gitignore" && grep -qxF '/worktrees/' "$ws/.gitignore"; then
        ok 'el .gitignore ignora cada repo de --repos y worktrees/'
    else fail 'el .gitignore no ignora api, web y worktrees'; fi
    if mkdir "$ws/api" "$ws/web" && : > "$ws/api/x" && [ -z "$(git -C "$ws" status --porcelain -- api web)" ]; then
        ok 'git ignora lo que hay dentro de los repos'
    else fail 'git no ignora lo que hay dentro de api/ y web/'; fi
    if grep -qx '> \*\*Generado con ai-protocol core '"$(sed -n 's/^ *"version": *"\(.*\)",*$/\1/p' "$ROOT/core/core.json" | head -n 1)"' .*' "$ws/ROADMAP.md" \
       && ! grep -q '@KIT_VERSION@' "$ws/ROADMAP.md" && [ "$(printf '%s\n' "$out" | grep -c 'RELLENAR')" -ge 1 ]; then
        ok 'ROADMAP.md dice con qué versión del núcleo se generó, y el instalador lista los {{RELLENAR}}'
    else fail 'ROADMAP.md no trae la versión del núcleo o el instalador no lista los {{RELLENAR}}'; fi

    printf 'Mío.\n' >> "$ws/CLAUDE.md"
    rm -rf "$ws/api" "$ws/web"
    before=$(snapshot "$ws" | grep -v '^[0-9a-f]* \./\.git/')
    out=$(ws_run); rc=$?
    if [ "$rc" -eq 0 ] && [ "$(snapshot "$ws" | grep -v '^[0-9a-f]* \./\.git/')" = "$before" ] \
       && printf '%s\n' "$out" | grep -qE '! CLAUDE\.md +ya existe' && tail -n 1 "$ws/CLAUDE.md" | grep -qx 'Mío.'; then
        ok 'una segunda ejecución no cambia nada ni pisa un archivo editado, y lo avisa'
    else fail "la segunda ejecución cambió algo o pisó un archivo (salió $rc):"; printf '%s\n' "$out" | sed 's/^/      /'; fi

    if out=$(sh "$ROOT/install.sh" --workspace --target "$WORK/ws-sin-repos" 2>&1); then
        fail '--workspace sin --repos no falla'
    elif printf '%s\n' "$out" | grep -qF -- '--workspace' && [ ! -e "$WORK/ws-sin-repos" ]; then
        ok 'sin --repos falla con el uso y sin escribir nada'
    else fail "sin --repos falla, pero sin el uso o escribiendo algo: $out"; fi
    if sh "$ROOT/install.sh" --workspace --target "$WORK/ws-ruta" --repos ../api > /dev/null 2>&1 \
       || sh "$ROOT/install.sh" --stack laravel --target "$WORK/ws-ruta" --repos api > /dev/null 2>&1; then
        fail 'un repo con ruta, o --repos fuera de --workspace, no falla'
    else ok 'un repo con ruta, y --repos fuera de --workspace, se rechazan'; fi

    lines=$(wc -l < "$ROOT/workspace/CLAUDE.md")
    if [ "$lines" -le 40 ]; then ok "el CLAUDE.md de la plantilla tiene $lines líneas (tope 40)"
    else fail "el CLAUDE.md de la plantilla tiene $lines líneas; el tope es 40"; fi
    if hits=$(grep -rliE 'carpeta de proyecto|workspace|ROADMAP\.md' "$ROOT/core" "$ROOT/stacks") && [ -n "$hits" ]; then
        fail "un archivo de core/ o stacks/ cita la carpeta de proyecto: $hits"
    else ok 'ningún archivo de core/ ni de stacks/ cita la carpeta de proyecto'; fi
}

# ── Por kit ─────────────────────────────────────────────────────────────────
# run_kit <kit>: todo lo que se prueba de un stack.
run_kit() {
    KIT=$1
    case "$KIT" in
        laravel) SIBLING=frontend ;;
        nextjs)  SIBLING=backend ;;
        expo)    SIBLING=backend ;;
        *) printf '✗ kit desconocido: %s\n' "$KIT"; FAIL=1; return ;;
    esac
    printf '◆ %s\n' "$KIT"
    BASE="$WORK/$KIT"
    install "$KIT" "$BASE" || { fail "install.sh --stack $KIT no termina en 0"; return; }
    ok "install.sh --stack $KIT termina en 0"

    if ! out=$(sh "$BASE/bin/check-docs.sh" --strict --all 2>&1); then
        printf '  ✗ la instalación con la épica de prueba no pasa el guardián:\n'
        printf '%s\n' "$out" | sed 's/^/      /'
        FAIL=1
        return
    fi
    printf '  ✓ la instalación con la épica de prueba pasa el guardián (--strict)\n'
    if sh "$BASE/bin/measure-context.sh" --detail | grep -q '^ *[0-9]*  @phase-context  (enteros, DOMAIN.md + BACKLOG.md + project/README.md: [0-9]*)$'; then
        printf '  ✓ bin/measure-context.sh mide la instalación, con --detail y la salida de bin/phase-context.sh\n'
    else
        printf '  ✗ bin/measure-context.sh falla sobre la instalación\n'; FAIL=1
    fi

    if [ "$(sh "$BASE/bin/handoff.sh" 01-demo 01 2>&1)" = 'Fase de prueba.' ] \
       && ! sh "$BASE/bin/handoff.sh" 02-paquete 03 > /dev/null 2>&1; then
        ok 'bin/handoff.sh imprime lo que dejó una fase cerrada, y falla con una sin cerrar'
    else
        fail 'bin/handoff.sh no imprime sólo «Lo que la siguiente fase necesita saber»'
    fi
    st=$(sh "$BASE/bin/session-tokens.sh" "$ROOT/tests/fixtures/session-tokens/sesion.jsonl" 2>&1)
    # Sin python3 (la imagen de Alpine de la CI sólo trae git), el script lo dice y sale 0: es lo que se comprueba.
    if ! command -v python3 > /dev/null 2>&1; then
        if [ "$st" = 'sin transcript: falta python3; no hay total de tokens.' ]; then
            ok 'bin/session-tokens.sh sin python3: lo dice en lugar de fallar'
        else
            fail "bin/session-tokens.sh sin python3 no lo dijo: $st"
        fi
    elif printf '%s\n' "$st" | grep -q '^Tokens de la sesión: 3,195$' \
       && printf '%s\n' "$st" | grep -q 'agent-reviewer  *10 ' && printf '%s\n' "$st" | grep -q '2,055  sesión · claude-sonnet-5-5 · Read' \
       && sh "$BASE/bin/session-tokens.sh" "$WORK/no-existe.jsonl" | grep -q '^sin transcript'; then
        ok 'bin/session-tokens.sh deduplica por mensaje, suma el subagente, nombra la herramienta y sin transcript sale 0'
        tk=$ROOT/tests/fixtures/session-tokens/sesion.jsonl
        ev=$BASE/.ai/epics/02-paquete/evidence/09-tokens.txt
        if printf '%s\n' "$st" | grep -q '^  lectura de caché: 96\.2 % · contexto máximo por turno: 2,005 · turnos: 2 de la sesión, 1 de subagentes$' \
           && printf '%s\n' "$st" | grep -qx '  Read 1' \
           && sh "$BASE/bin/session-tokens.sh" --summary "$tk" | head -n 1 | grep -q '^Tokens de la sesión: 3,195 · lectura de caché 96\.2 %'; then
            ok 'bin/session-tokens.sh: la lectura de caché, el contexto máximo por turno, las llamadas por herramienta y --summary'
        else fail "bin/session-tokens.sh no da la lectura de caché, el pico, las herramientas o el resumen: $st"; fi
        sh "$BASE/bin/session-tokens.sh" --out .ai/epics/02-paquete/evidence/09-tokens.txt "$tk" > "$WORK/$KIT-tk.out" 2>&1
        sh "$BASE/bin/session-tokens.sh" --out .ai/epics/02-paquete/evidence/09-tokens.txt "$tk" > /dev/null 2>&1
        if [ "$(grep -c '^=== sesión sesion · ' "$ev")" = 1 ] && grep -qx 'Tokens de la sesión: 3,195' "$ev" \
           && grep -q '^Tokens de la sesión: 3,195 · ' "$WORK/$KIT-tk.out" && grep -q '→ .*09-tokens\.txt$' "$WORK/$KIT-tk.out"; then
            ok '--out escribe el informe en evidence/, imprime el resumen, y repetirlo en la sesión no lo duplica'
        else fail '--out no dejó un solo bloque de la sesión o no imprimió el resumen:'; sed 's/^/      /' "$WORK/$KIT-tk.out"; fi
        # La sesión de CLAUDE_CODE_SESSION_ID, aunque haya otro transcript más reciente (otra sesión, otro worktree).
        mkdir -p "$WORK/tr" && cp "$tk" "$WORK/tr/s1.jsonl" && touch -t 202001010000 "$WORK/tr/s1.jsonl" && : > "$WORK/tr/s2.jsonl"
        if CLAUDE_PROJECT_DIR_TRANSCRIPTS=$WORK/tr CLAUDE_CODE_SESSION_ID=s1 sh "$BASE/bin/session-tokens.sh" | grep -qx 'Tokens de la sesión: 3,185' \
           && CLAUDE_CODE_SESSION_ID='' CLAUDE_PROJECT_DIR_TRANSCRIPTS=$WORK/tr sh "$BASE/bin/session-tokens.sh" | grep -qx 'Tokens de la sesión: 0'; then
            ok 'sin argumento, el transcript de CLAUDE_CODE_SESSION_ID; sin ella, el más reciente'
        else fail 'bin/session-tokens.sh no eligió el transcript de CLAUDE_CODE_SESSION_ID'; fi
        # Fuera del directorio del proyecto (otra ruta, otro nombre de carpeta): se busca por el id en todos; sin él, dice dónde.
        mkdir -p "$WORK/cfg/projects/otra-ruta" && cp "$tk" "$WORK/cfg/projects/otra-ruta/s3.jsonl"
        if CLAUDE_CONFIG_DIR=$WORK/cfg CLAUDE_PROJECT_DIR_TRANSCRIPTS=$WORK/tr CLAUDE_CODE_SESSION_ID=s3 sh "$BASE/bin/session-tokens.sh" | grep -qx 'Tokens de la sesión: 3,185' \
           && CLAUDE_CONFIG_DIR=$WORK/cfg CLAUDE_PROJECT_DIR_TRANSCRIPTS=$WORK/tr CLAUDE_CODE_SESSION_ID=s9 sh "$BASE/bin/session-tokens.sh" | grep -q '^sin transcript: .*s9\.jsonl'; then
            ok 'el transcript de CLAUDE_CODE_SESSION_ID en otra carpeta de proyectos; sin él, dice dónde buscó'
        else fail 'bin/session-tokens.sh no buscó CLAUDE_CODE_SESSION_ID en las demás carpetas de proyectos'; fi
    else
        fail 'bin/session-tokens.sh no da 3,195 tokens en el fixture de tests/fixtures/session-tokens/'
    fi
    # --epic: todas las sesiones del log de desempeño (suma, tipo de origen, aviso sin log). Sólo con python3 y git.
    if command -v python3 > /dev/null 2>&1 && command -v git > /dev/null 2>&1; then
        EP=$WORK/$KIT-epic; ft=$ROOT/tests/fixtures/session-tokens/epic
        mkdir -p "$EP/bin" "$EP/.ai/epics/03-demo/evidence" "$EP/tr" && cp "$BASE/bin/session-tokens.sh" "$EP/bin/" && cp -R "$ft"/s-a "$ft"/s-b "$ft"/s-a.jsonl "$ft"/s-b.jsonl "$EP/tr/"
        git -C "$EP" init -q -b main . && RTE=$(git -C "$EP" rev-parse --absolute-git-dir)/phase-runtime && mkdir -p "$RTE"
        ept() { (cd "$EP" && CLAUDE_PROJECT_DIR_TRANSCRIPTS=$EP/tr CLAUDE_CODE_SESSION_ID=s-b sh bin/session-tokens.sh "$@" 2>&1); }
        ept --epic 03-demo > "$EP/sin-log.out"
        printf '1\tscript\ts-a\tbin/x.sh\t1\t0\n2\tctx\ts-b\t5\t5\t-\n3\tctx\ts-a\t5\t5\t-\n4\tctx\tnosesion\t5\t5\t-\n' > "$RTE/perf-epic_03-demo.tsv"
        eo=$(ept --epic 03-demo); eo_sum=$(ept --epic 03-demo --summary)
        ept --epic 03-demo --out .ai/epics/03-demo/evidence/epic-tokens.txt > "$EP/out.sum"
        a=$(cd "$EP" && sh bin/session-tokens.sh tr/s-a.jsonl | head -n 1); b=$(cd "$EP" && sh bin/session-tokens.sh tr/s-b.jsonl | head -n 1)
        # s-a = 1,130 + 555 (phase-runner); s-b = 10 + 10 (reviewer); total = 1,705
        if [ "$a" = 'Tokens de la sesión: 1,685' ] && [ "$b" = 'Tokens de la sesión: 20' ] \
            && printf '%s\n' "$eo" | grep -qx '=== épica 03-demo · 2 sesiones ===' && printf '%s\n' "$eo" | grep -qx 'Tokens de la épica: 1,705' \
            && printf '%s\n' "$eo" | grep -q '^  phase-runner  *555 ' && printf '%s\n' "$eo" | grep -q '^  reviewer  *10 ' && printf '%s\n' "$eo" | grep -q '^  sesión  *1,140 ' \
            && printf '%s\n' "$eo" | grep -q '^  s-a · 2026-12-02T10:00:00.000Z → 2026-12-02T10:01:00.000Z · ' && [ "$(printf '%s\n' "$eo" | grep -c '^=== sesión ')" = 2 ] \
            && printf '%s\n' "$eo_sum" | grep -q '^Tokens de la épica: 1,705 · 2 sesiones · ' \
            && grep -q '^Tokens de la épica: 1,705 · 2 sesiones' "$EP/out.sum" && grep -q '→ .*epic-tokens\.txt$' "$EP/out.sum" && [ "$(grep -c '^=== ' "$EP/.ai/epics/03-demo/evidence/epic-tokens.txt")" = 3 ]; then
            ok 'bin/session-tokens.sh --epic: suma las sesiones del log (y sus subagentes), por tipo de origen, con sus horas; --out escribe todo'
        else fail 'bin/session-tokens.sh --epic no suma las sesiones del log'; printf '%s\n' "$eo" | sed -n 1,16p | sed 's/^/      /'; echo "      a=$a b=$b"; fi
        if grep -qx 'aviso: sin log de desempeño, sólo la sesión actual' "$EP/sin-log.out" && grep -q '^Tokens de la épica: 20$' "$EP/sin-log.out"; then
            ok 'bin/session-tokens.sh --epic sin log: usa la sesión actual y avisa'
        else fail 'bin/session-tokens.sh --epic sin log no avisó'; sed 's/^/      /' "$EP/sin-log.out"; fi
        sh "$BASE/bin/session-tokens.sh" --epic 'x/../y' > /dev/null 2>&1; rce=$?
        [ "$rce" = 2 ] && ok 'bin/session-tokens.sh --epic con un slug raro sale 2' || fail "bin/session-tokens.sh --epic raro salió $rce"
    fi
    # --out sólo escribe en el evidence/ de una épica que existe (con o sin python3).
    rcs=''
    for o in "$WORK/fuera.txt" .ai/epics/02-paquete/evidence/../fuera.txt .ai/epics/99-nada/evidence/x.txt .ai/epics/02-paquete/evidence/x.md; do
        sh "$BASE/bin/session-tokens.sh" --out "$o" "$WORK/no-existe.jsonl" > /dev/null 2>&1; rcs="$rcs$?"
    done
    if [ "$rcs" = 2222 ] && [ ! -e "$WORK/fuera.txt" ] && [ ! -e "$BASE/.ai/epics/02-paquete/fuera.txt" ]; then
        ok '--out fuera de .ai/epics/<épica>/evidence/*.txt sale 2 sin escribir'
    else fail "--out con una ruta no permitida: salidas $rcs (2222)"; fi
    e=$BASE/.ai/epics/02-paquete
    if grep -qx '> \*\*Tarea externa:\*\* E1-01' "$e/phase-01.md" && grep -qx '> \*\*Tipo:\*\* código' "$e/phase-01.md" \
       && grep -qx '> \*\*Tipo:\*\* operación' "$e/phase-02.md" && grep -qx '> \*\*Estado:\*\* HECHA' "$e/phase-02.md" \
       && grep -qx '> \*\*Modo:\*\* ligero' "$e/phase-03.md" && ! grep -q 'E1-04' "$e"/phase-*.md; then
        ok 'la épica 02-paquete, desde el paquete E1: una fase de código, una de operación y una ligera, y pasan el guardián'
    else
        fail 'la épica 02-paquete no tiene las fases de código, operación y ligera que se esperan del paquete E1'
    fi
    test_context

    [ "$KIT" = "${KITS%% *}" ] || SKIP_VARIANTS=1
    # Cada bloque trabaja en sus carpetas (up-*, sync-*…), así que corren a la vez.
    if [ "$KIT" != expo ] || [ "$KIT" = "${KITS%% *}" ]; then group guardian_cases "$BASE"; fi
    group test_installer
    group test_verify_deps
    group test_pest_args
    group test_check_plan
    group test_run_epic_contract
    group test_run_epic_pilot
    # Los scripts del núcleo (feedback, upgrade, firma, sync-main, proyecto nuevo, protección) son los mismos en todos
    # los stacks: se prueban con el primero. Lo que cambia por stack (la instalación, el guardián, bin/verify.sh) va
    # arriba, en cada uno. Con «sh tests/run.sh nextjs» se prueban con nextjs.
    if [ "$KIT" = "${KITS%% *}" ]; then
        group test_feedback
        group test_upgrade
        group test_signoff
        group test_incremental
        group test_archive
        group test_phase_context
        group test_close
        group test_sync
        group test_new_project
        group test_protocol
    fi
    flush_groups
}

# group <función y argumentos>: un bloque en segundo plano, con su salida aparte; flush_groups espera a todos, los
# imprime en el orden en que se lanzaron y suma sus fallos. Se anidan: cada bloque tiene su PARDIR y sus contadores.
group() {
    GROUP_N=$((GROUP_N + 1))
    g="$PARDIR/group-$GROUP_N"
    # shellcheck disable=SC2030  # el bloque cuenta aparte; flush_groups suma lo que deja en $g.rc
    ( trap - EXIT; rcf=$g.rc; PARDIR=$g.par; mkdir -p "$PARDIR"; GROUP_N=0; CASE_N=0; CASE_RUNNING=0; FAIL=0
      t0=$(date +%s); "$@"; [ -z "${TESTS_TIMING:-}" ] || printf '  ⏱ %s: %ss\n' "$*" "$(($(date +%s) - t0))"; echo "$FAIL" > "$rcf" ) > "$g.out" 2>&1 &
}
# shellcheck disable=SC2031  # PARDIR y GROUP_N son los de este nivel, no los del bloque
flush_groups() {
    wait
    i=1
    while [ "$i" -le "$GROUP_N" ]; do
        cat "$PARDIR/group-$i.out"
        rc=$(cat "$PARDIR/group-$i.rc" 2> /dev/null || echo missing)
        [ "$rc" = 0 ] || { FAIL=1; [ "$rc" != missing ] || printf '  ✗ un bloque de pruebas no terminó (%s)\n' "$PARDIR/group-$i.out"; }
        i=$((i + 1))
    done
    GROUP_N=0
}
GROUP_N=0

# ── Google Antigravity: hooks dual-harness, umbrales calibrados y session-tokens ──
test_antigravity() {
    printf '◆ antigravity (hooks dual-harness, perf-log y session-tokens)\n'
    ar="$WORK/agy-repo"
    mkdir -p "$ar"
    sh "$ROOT/install.sh" --stack laravel --target "$ar" > /dev/null 2>&1 \
        && ok 'antigravity: install.sh --stack laravel instala .agents/' || fail 'antigravity: install.sh falló'
    for f in .agents/skills.json .agents/hooks.json .agents/agents/explorer.md .agents/agents/medidor.md \
             .agents/agents/phase-runner.md .agents/agents/reviewer.md .agents/rules/arquitectura.md; do
        [ -f "$ar/$f" ] && grep -qF " $f" "$ar/.ai/protocol.lock" \
            || fail "antigravity: falta $f o no está en protocol.lock"
    done
    ok 'antigravity: archivos .agents/ instalados y registrados en protocol.lock'

    (
        cd "$ar" || exit 1
        git init -q -b main
        git config user.name test; git config user.email test@example.com
        mkdir -p .ai/epics/01-demo
        printf '# Fase 01\n> **Estado:** EN_CURSO\n\n### No tocar\n- `config/app.php` — no tocar\n' > .ai/epics/01-demo/phase-01.md
        printf 'APP_KEY=secret\n' > .env; printf 'APP_KEY=\n' > .env.example
        git add -A && git commit -q -m 'chore(protocol): init'
        git switch -q -c phase/01-demo/01

        # 1. guard-write --read bloquea .env (exit 0 + decision deny) y permite .env.example
        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"t1","name":"read_file","args":{"Path":"%s/.env"}}}' "$ar" "$ar" \
            | sh "$ar/bin/hooks/guard-write.sh" --read)
        rc=$?
        [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '"decision":"deny"' \
            && ok 'antigravity: guard-write --read bloquea .env con JSON deny y exit 0' \
            || fail "antigravity: guard-write --read no bloqueó .env (rc=$rc out=$out)"

        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"t2","name":"read_file","args":{"Path":"%s/.env.example"}}}' "$ar" "$ar" \
            | sh "$ar/bin/hooks/guard-write.sh" --read)
        rc=$?
        [ "$rc" -eq 0 ] && [ -z "$out" ] \
            && ok 'antigravity: guard-write --read permite .env.example' \
            || fail "antigravity: guard-write --read bloqueó .env.example (rc=$rc out=$out)"

        # 2. guard-write bloquea .agents/hooks.json y «No tocar»
        if out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"t3","name":"edit_file","args":{"Path":"%s/.agents/hooks.json"}}}' "$ar" "$ar" \
            | sh "$ar/bin/hooks/guard-write.sh") && printf '%s' "$out" | grep -q '"decision":"deny"'; then
            ok 'antigravity: guard-write bloquea editar .agents/hooks.json'
        else fail "antigravity: guard-write no bloqueó .agents/hooks.json ($out)"; fi

        if out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"t4","name":"edit_file","args":{"Path":"%s/config/app.php"}}}' "$ar" "$ar" \
            | sh "$ar/bin/hooks/guard-write.sh") && printf '%s' "$out" | grep -q '"decision":"deny"'; then
            ok 'antigravity: guard-write bloquea archivo de No tocar en fase'
        else fail "antigravity: guard-write no bloqueó No tocar ($out)"; fi

        # 3. guard-bash bloquea órdenes críticas sin envoltorio y de stack
        for cmd in 'git push --force origin phase/01-demo/01' 'gh pr merge 10' 'rm -rf /tmp/x' 'composer remove foo' 'cat .env'; do
            out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tb","name":"run_command","args":{"CommandLine":"%s"}}}' "$ar" "$cmd" \
                | sh "$ar/bin/hooks/guard-bash.sh")
            printf '%s' "$out" | grep -q '"decision":"deny"' \
                || fail "antigravity: guard-bash no bloqueó «$cmd» ($out)"
        done
        ok 'antigravity: guard-bash bloquea órdenes críticas, secretos y deny de laravel sin envoltorio'

        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tb2","name":"run_command","args":{"CommandLine":"git status"}}}' "$ar" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        [ -z "$out" ] && ok 'antigravity: guard-bash permite git status' || fail "antigravity: guard-bash bloqueó git status ($out)"

        # 3b. Escapes Unicode \u00XX de Go protojson en CommandLine
        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tu1","name":"run_command","args":{"CommandLine":"echo x \\u003e .ai/protocol.lock"}}}' "$ar" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '%s' "$out" | grep -q '"decision":"deny"' \
            && ok 'antigravity: guard-bash decodifica \\u003e y bloquea .ai/protocol.lock' \
            || fail "antigravity: guard-bash no bloqueó \\u003e .ai/protocol.lock ($out)"

        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tu2","name":"run_command","args":{"CommandLine":"echo x \\u003e config/app.php"}}}' "$ar" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '%s' "$out" | grep -q '"decision":"deny"' \
            && ok 'antigravity: guard-bash decodifica \\u003e y bloquea No tocar' \
            || fail "antigravity: guard-bash no bloqueó \\u003e config/app.php ($out)"

        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tu3","name":"run_command","args":{"CommandLine":"git commit -m \\"ok\\" \\u0026\\u0026 rm -rf /tmp/x"}}}' "$ar" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '%s' "$out" | grep -q '"decision":"deny"' \
            && ok 'antigravity: guard-bash decodifica \\u0026\\u0026 tras git commit' \
            || fail "antigravity: guard-bash no bloqueó git commit \\u0026\\u0026 rm -rf ($out)"

        out=$(printf '{"hookEventName":"PreToolUse","cwd":"%s","toolCall":{"id":"tu4","name":"run_command","args":{"CommandLine":"cat \\u003c\\u003c'\''EOF'\''\\nrm -rf /\\nEOF"}}}' "$ar" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        [ -z "$out" ] \
            && ok 'antigravity: guard-bash permite heredoc con \\u003c\\u003c' \
            || fail "antigravity: guard-bash bloqueó heredoc con \\u003c\\u003c ($out)"

        # 4. Transcript sintético de Antigravity (200k NO salta en 450k; 460k SÍ salta y --emit inyecta una sola vez)
        broot="$WORK/agy-brain"
        cid="11111111-2222-3333-4444-555555555555"
        scid="aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
        tp="$broot/$cid/.system_generated/logs/transcript.jsonl"
        stp="$broot/$scid/.system_generated/logs/transcript.jsonl"
        mkdir -p "${tp%/*}" "${stp%/*}"
        printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-13T10:00:00Z","model":"gemini-4-neon-high","input_tokens":180000,"cache_read_tokens":20000,"output_tokens":500,"tool_calls":[{"name":"read_file"},{"name":"invoke_subagent","args":{"TypeName":"reviewer"}}]}\n' > "$tp"
        printf '{"type":"GENERIC","step_index":2,"content":"conversationId: %s"}\n' "$scid" >> "$tp"
        printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-13T10:01:00Z","model":"gemini-4-flash","input_tokens":10000,"cache_read_tokens":5000,"output_tokens":200,"tool_calls":[{"name":"run_command"}]}\n' > "$stp"

        # SessionStart inyecta phase-brief y guarda agy-last-transcript
        out=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$cid" "$ar" "$tp" \
            | sh "$ar/bin/hooks/phase-brief.sh")
        printf '%s' "$out" | grep -q '"injectSteps"' && printf '%s' "$out" | grep -q 'Estado de la fase' \
            && ok 'antigravity: SessionStart inyecta phase-brief en rama de fase' \
            || fail "antigravity: SessionStart no inyectó phase-brief ($out)"

        # 5 llamadas a budget-tracker con 200k tokens y override AGY_BUDGET_MAX_CONTEXT=250000: NO debe activar tope
        i=1
        while [ "$i" -le 5 ]; do
            printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"c%d","name":"read_file"}}' "$cid" "$ar" "$tp" "$i" \
                | AGY_BUDGET_MAX_CONTEXT=250000 sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
            i=$((i + 1))
        done
        out=$(printf '{"hookEventName":"PreInvocation","conversationId":"%s","cwd":"%s"}' "$cid" "$ar" \
            | sh "$ar/bin/hooks/budget-tracker.sh" --emit)
        [ "$out" = '{}' ] \
            && ok 'antigravity: 200k tokens no dispara tope cuando AGY_BUDGET_MAX_CONTEXT=250000' \
            || fail "antigravity: 200k tokens disparó aviso con override 250k ($out)"

        # Subir transcript a 460k y hacer 5 llamadas más con el umbral AGY por defecto (160k): debe disparar aviso y --emit inyectarlo UNA sola vez
        printf '{"type":"PLANNER_RESPONSE","step_index":3,"created_at":"2026-12-13T10:05:00Z","model":"gemini-4-neon-high","input_tokens":60000,"cache_read_tokens":400000,"output_tokens":300,"tool_calls":[{"name":"edit_file"}]}\n' >> "$tp"
        i=6
        while [ "$i" -le 10 ]; do
            printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"c%d","name":"edit_file"}}' "$cid" "$ar" "$tp" "$i" \
                | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
            i=$((i + 1))
        done
        out1=$(printf '{"hookEventName":"PreInvocation","conversationId":"%s","cwd":"%s"}' "$cid" "$ar" \
            | sh "$ar/bin/hooks/budget-tracker.sh" --emit)
        out2=$(printf '{"hookEventName":"PreInvocation","conversationId":"%s","cwd":"%s"}' "$cid" "$ar" \
            | sh "$ar/bin/hooks/budget-tracker.sh" --emit)
        printf '%s' "$out1" | grep -q '"injectSteps"' && printf '%s' "$out1" | grep -q '160k' && [ "$out2" = '{}' ] \
            && ok 'antigravity: 460k dispara aviso (umbral AGY 160k) y --emit lo inyecta una sola vez' \
            || fail "antigravity: --emit falló (out1=$out1 out2=$out2)"

        # perf-log gate usa AGY_EPIC_RELAY_CONTEXT (350k): con 460k da RELEVO; con AGY_EPIC_RELAY_CONTEXT=500000 da SEGUIR
        g1=$(sh "$ar/bin/perf-log.sh" gate 01-demo)
        g2=$(AGY_EPIC_RELAY_CONTEXT=500000 sh "$ar/bin/perf-log.sh" gate 01-demo)
        printf '%s' "$g1" | grep -q '^RELEVO' && printf '%s' "$g2" | grep -q '^SEGUIR' \
            && ok 'antigravity: perf-log gate usa AGY_EPIC_RELAY_CONTEXT (350k)' \
            || fail "antigravity: perf-log gate inesperado (g1=$g1 g2=$g2)"

        # 5. session-tokens.sh resuelve el transcript de Antigravity automáticamente (sin CLAUDE_CODE_SESSION_ID) y suma el subagente
        if command -v python3 > /dev/null 2>&1; then
            st_out=$(CLAUDE_CODE_SESSION_ID='' CLAUDE_CONFIG_DIR="$WORK/no-claude" sh "$ar/bin/session-tokens.sh" --out .ai/epics/01-demo/evidence/01-tokens.txt)
            printf '%s' "$st_out" | grep -q 'Tokens de la sesión: 676,000' \
                && grep -q 'orígenes: 2 (sesión + 1 subagentes)' "$ar/.ai/epics/01-demo/evidence/01-tokens.txt" \
                && grep -q 'gemini-4-flash' "$ar/.ai/epics/01-demo/evidence/01-tokens.txt" \
                && ok 'antigravity: session-tokens.sh parsea transcript.jsonl y subagente invoke_subagent' \
                || fail "antigravity: session-tokens.sh falló ($st_out)"
            # Regresión: no enlazar UUIDs ajenos leídos en read_file/epic-tokens.txt y no perder turnos con step_index repetido.
            fcid="99999999-8888-7777-6666-555555555555"
            ocid="dddddddd-eeee-4444-aaaa-111111111111"
            ftp="$broot/$fcid/.system_generated/logs/transcript.jsonl"
            otp="$broot/$ocid/.system_generated/logs/transcript.jsonl"
            mkdir -p "${ftp%/*}" "${otp%/*}"
            printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-20T10:00:00Z","model":"gemini-4-neon-medium","input_tokens":1000,"cache_read_tokens":0,"output_tokens":100,"tool_calls":[{"name":"read_file"}]}\n' > "$ftp"
            printf '{"type":"GENERIC","step_index":2,"content":"Showing lines 1-3 of 3\\ninvoke_subagent conversationId: %s"}\n' "$ocid" >> "$ftp"
            printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-20T10:01:00Z","model":"gemini-4-neon-medium","input_tokens":2000,"cache_read_tokens":1000,"output_tokens":200,"tool_calls":[]}\n' >> "$ftp"
            printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-20T10:00:00Z","model":"gemini-4-flash","input_tokens":99999,"cache_read_tokens":0,"output_tokens":1}\n' > "$otp"
            st_reg=$(sh "$ar/bin/session-tokens.sh" "$ftp")
            printf '%s' "$st_reg" | grep -q 'Tokens de la sesión: 4,300' \
                && printf '%s' "$st_reg" | grep -q 'orígenes: 1 (sesión + 0 subagentes)' \
                && printf '%s' "$st_reg" | grep -q 'mensajes únicos: 2' \
                && ok 'antigravity: session-tokens.sh ignora UUIDs en read_file y conserva turnos con step_index repetido' \
                || fail "antigravity: session-tokens.sh regresión falló ($st_reg)"
        else
            ok 'antigravity: sin python3 (Alpine) se omite el parser de session-tokens.sh'
        fi

        # 6. Aislamiento de subagentes (main vs reviewer vs phase-runner), UI exclusion y perf_t0 con \u003e\u0026
        mcid="22222222-2222-3333-4444-555555555555"
        rcid="bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee"
        pcid="cccccccc-bbbb-cccc-dddd-eeeeeeeeeeee"
        mtp="$broot/$mcid/.system_generated/logs/transcript_full.jsonl"
        rtp="$broot/$rcid/.system_generated/logs/transcript_full.jsonl"
        ptp="$broot/$pcid/.system_generated/logs/transcript_full.jsonl"
        mkdir -p "${mtp%/*}" "${rtp%/*}" "${ptp%/*}"
        {
            printf '{"type":"USER_INPUT","source":"USER_EXPLICIT","created_at":"2026-12-17T10:00:00Z","content":"/run-epic 01-demo"}\n'
            printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-17T10:00:05Z","model":"gemini-4-neon-medium","input_tokens":50000,"cache_read_tokens":10000,"output_tokens":400,"tool_calls":[{"name":"invoke_subagent","args":{"TypeName":"\\"phase-runner\\""}},{"name":"invoke_subagent","args":{"TypeName":"\\"reviewer\\""}}]}\n'
            printf '{"type":"GENERIC","step_index":2,"content":"conversationId: %s"}\n' "$pcid"
            printf '{"type":"GENERIC","step_index":3,"content":"conversationId: %s"}\n' "$rcid"
        } > "$mtp"

        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","created_at":"2026-12-17T10:00:10Z","content":"# Revisor de una fase\\nRevisor de solo lectura"}\n' > "$rtp"
        printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-17T10:01:10Z","model":"gemini-4-flash","input_tokens":20000,"cache_read_tokens":5000,"output_tokens":300,"tool_calls":[{"name":"run_command"}]}\n' >> "$rtp"

        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","created_at":"2026-12-17T10:00:10Z","content":"# Ejecutor de una fase\\nSigue run-epic/fase.md"}\n' > "$ptp"
        printf '{"type":"PLANNER_RESPONSE","step_index":1,"created_at":"2026-12-17T10:02:10Z","model":"gemini-4-hydrogen-medium","input_tokens":30000,"cache_read_tokens":10000,"output_tokens":500,"tool_calls":[{"name":"run_command"}]}\n' >> "$ptp"

        # SessionStart: main sí recibe phase-brief y fija agy-last-main-sid; reviewer NO recibe phase-brief
        out_m=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$mcid" "$ar" "$mtp" \
            | sh "$ar/bin/hooks/phase-brief.sh")
        out_r=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$rcid" "$ar" "$rtp" \
            | sh "$ar/bin/hooks/phase-brief.sh")
        printf '%s' "$out_m" | grep -q 'Estado de la fase' && [ "$out_r" = '{}' ] \
            && ok 'antigravity: phase-brief inyecta a main y omite subagente reviewer' \
            || fail "antigravity: phase-brief falló (main=$out_m rev=$out_r)"

        # budget-tracker: cuenta main, ignora update_focus, NO crea budget para reviewer ni phase-runner, NO pisa agy-last-transcript
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"m1","name":"read_file"}}' "$mcid" "$ar" "$mtp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        read -r _ n_before _ < "$ar/.git/phase-runtime/budget-$mcid"
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"m2","name":"update_focus"}}' "$mcid" "$ar" "$mtp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        read -r _ n_after _ < "$ar/.git/phase-runtime/budget-$mcid"
        [ "$n_before" -eq 1 ] && [ "$n_after" -eq 1 ] \
            && ok 'antigravity: budget-tracker ignora herramientas de UI (update_focus)' \
            || fail "antigravity: update_focus incrementó budget ($n_before -> $n_after)"

        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"r1","name":"read_file"}}' "$rcid" "$ar" "$rtp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"p1","name":"run_command","args":{"CommandLine":"bash bin/verify.sh --fast 2\\u003e\\u00261"}}}' "$pcid" "$ar" "$ptp" \
            | sh "$ar/bin/hooks/guard-bash.sh" > /dev/null
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"p1","name":"run_command"}}' "$pcid" "$ar" "$ptp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        last_tp=$(cat "$ar/.git/phase-runtime/agy-last-transcript")
        last_msid=$(cat "$ar/.git/phase-runtime/agy-last-main-sid")
        [ ! -f "$ar/.git/phase-runtime/budget-$rcid" ] && [ ! -f "$ar/.git/phase-runtime/budget-$pcid" ] \
            && [ "$last_tp" = "$mtp" ] && [ "$last_msid" = "$mcid" ] \
            && grep -q "	script	$pcid	bin/verify.sh --fast	" "$ar/.git/phase-runtime/perf-phase_01-demo_01.tsv" \
            && ok 'antigravity: subagentes aislados en budget/agy-last y phase-runner cierra t0 con 2\\u003e\\u00261 limpio' \
            || fail "antigravity: aislamiento de subagentes falló (last_tp=$last_tp last_msid=$last_msid)"

        # guard-bash §4 solo lectura para reviewer en Antigravity
        for rcmd in 'rm -f foo' 'git commit -m x' 'echo x \u003e foo'; do
            out=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"rb","name":"run_command","args":{"CommandLine":"%s"}}}' "$rcid" "$ar" "$rtp" "$rcmd" \
                | sh "$ar/bin/hooks/guard-bash.sh")
            printf '%s' "$out" | grep -q '"decision":"deny"' && printf '%s' "$out" | grep -q '.agents/agents/reviewer.md' \
                || fail "antigravity: reviewer pudo ejecutar «$rcmd» ($out)"
        done
        out_ok1=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"ro1","name":"run_command","args":{"CommandLine":"git diff"}}}' "$rcid" "$ar" "$rtp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        out_ok2=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"ro2","name":"run_command","args":{"CommandLine":"git status"}}}' "$rcid" "$ar" "$rtp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        [ -z "$out_ok1" ] && [ -z "$out_ok2" ] \
            && ok 'antigravity: guard-bash bloquea escrituras del reviewer y permite git diff/status' \
            || fail "antigravity: reviewer bloqueado en solo lectura ($out_ok1 / $out_ok2)"

        # perf-log gate prioriza budget-$MAIN_SID sobre un budget-* más reciente
        printf 'phase/01-demo/01 999 150 0 0 999999 1\n' > "$ar/.git/phase-runtime/budget-newer-other"
        gm=$(sh "$ar/bin/perf-log.sh" gate 01-demo)
        printf '%s' "$gm" | grep -q '^SEGUIR (contexto 0/350000, llamadas 1/120)' \
            && ok 'antigravity: perf-log gate lee budget del orquestador (agy-last-main-sid)' \
            || fail "antigravity: perf-log gate no priorizó agy-last-main-sid ($gm)"

        # PreInvocation --emit fast-path sin mensaje pendiente
        em=$(printf '{"hookEventName":"PreInvocation","conversationId":"%s","cwd":"%s"}' "$mcid" "$ar" \
            | sh "$ar/bin/hooks/budget-tracker.sh" --emit)
        [ "$em" = '{}' ] \
            && ok 'antigravity: PreInvocation --emit fast-path devuelve {} sin mensaje' \
            || fail "antigravity: --emit fast-path devolvió «$em»"

        # 7. session-tokens.sh con transcript_full.jsonl, coexistencia con Claude viejo y deduplicación --epic
        if command -v python3 > /dev/null 2>&1; then
            ccdir="$WORK/claude-coexist/projects/$(printf '%s' "$ar" | sed 's|[/.]|-|g')"
            mkdir -p "$ccdir"
            printf '{"type":"assistant","message":{"id":"m_old","role":"assistant","model":"claude-old","usage":{"input_tokens":999,"output_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":0},"content":[]}}\n' > "$ccdir/old.jsonl"
            touch -t 202612010000 "$ccdir/old.jsonl"
            st2=$(CLAUDE_CODE_SESSION_ID='' CLAUDE_CONFIG_DIR="$WORK/claude-coexist" sh "$ar/bin/session-tokens.sh" --out .ai/epics/01-demo/evidence/02-tokens.txt)
            grep -q "^=== sesión $mcid · " "$ar/.ai/epics/01-demo/evidence/02-tokens.txt" \
                && grep -q 'orígenes: 3 (sesión + 2 subagentes)' "$ar/.ai/epics/01-demo/evidence/02-tokens.txt" \
                && grep -q 'gemini-4-hydrogen-medium' "$ar/.ai/epics/01-demo/evidence/02-tokens.txt" \
                && ! grep -q 'claude-old' "$ar/.ai/epics/01-demo/evidence/02-tokens.txt" \
                && ok 'antigravity: session-tokens.sh prefiere transcript_full.jsonl más reciente sobre Claude viejo' \
                || fail "antigravity: coexistencia/transcript_full falló ($st2)"

            # --epic deduplica subagentes si aparecen en perf-epic_01-demo.tsv
            printf '1797501600\tctx\t%s\t60000\t5\t-\n1797501730\tscript\t%s\tbin/verify.sh --fast\t12\t0\n' "$mcid" "$pcid" \
                > "$ar/.git/phase-runtime/perf-epic_01-demo.tsv"
            ep_out=$(CLAUDE_CODE_SESSION_ID='' CLAUDE_CONFIG_DIR="$WORK/claude-coexist" sh "$ar/bin/session-tokens.sh" --epic 01-demo --out .ai/epics/01-demo/evidence/epic-tokens.txt)
            printf '%s' "$ep_out" | grep -q 'Tokens de la épica: 126,200 · 1 sesiones' \
                && grep -q 'phase-runner' "$ar/.ai/epics/01-demo/evidence/epic-tokens.txt" \
                && grep -q 'reviewer' "$ar/.ai/epics/01-demo/evidence/epic-tokens.txt" \
                && ok 'antigravity: session-tokens --epic deduplica subagentes y los clasifica por tipo' \
                || fail "antigravity: session-tokens --epic falló ($ep_out)"

            # 8. perf-log.sh report sintetiza ## Agentes desde transcripts de Antigravity
            git switch -q -c epic/01-demo main
            git commit -q --allow-empty -m 'chore(epic-01): start'
            git commit -q --allow-empty -m 'chore(phase-01-01): close'
            rep=$(sh "$ar/bin/perf-log.sh" report --final 01-demo)
            printf '%s' "$rep" | grep -q '| phase-runner | 1 | gemini-4-hydrogen-medium | 2m00s | 500 | 40000 |' \
                && printf '%s' "$rep" | grep -q '| reviewer | 1 | gemini-4-flash | 1m00s | 300 | 25000 |' \
                && ok 'antigravity: perf-log report sintetiza ## Agentes desde transcripts' \
                || fail "antigravity: perf-log report no sintetizó ## Agentes ($rep)"
        fi

        # 9. Transcripts realistas de subagente (sin texto de .agents/agents/*.md; resueltos vía transcript del padre)
        git switch -q phase/01-demo/01
        m2cid="33333333-2222-3333-4444-555555555555"
        r2cid="dddddddd-1111-2222-3333-444444444444"
        e2cid="eeeeeeee-1111-2222-3333-444444444444"
        p2cid="ffffffff-1111-2222-3333-444444444444"
        m2tp_full="$broot/$m2cid/.system_generated/logs/transcript_full.jsonl"
        m2tp_compact="$broot/$m2cid/.system_generated/logs/transcript.jsonl"
        r2tp="$broot/$r2cid/.system_generated/logs/transcript_full.jsonl"
        e2tp="$broot/$e2cid/.system_generated/logs/transcript_full.jsonl"
        p2tp="$broot/$p2cid/.system_generated/logs/transcript_full.jsonl"
        mkdir -p "${m2tp_full%/*}" "${r2tp%/*}" "${e2tp%/*}" "${p2tp%/*}"
        printf '{"type":"USER_INPUT","source":"USER_EXPLICIT","content":"/run-epic 01-demo"}\n' > "$m2tp_full"
        {
            printf '{"type":"USER_INPUT","source":"USER_EXPLICIT","content":"/run-epic 01-demo"}\n'
            printf '{"type":"PLANNER_RESPONSE","step_index":1,"tool_calls":[{"name":"invoke_subagent","args":{"TypeName":"\\"reviewer\\"","Prompt":"revisa"}},{"name":"invoke_subagent","args":{"TypeName":"\\"explorer\\"","Prompt":"explora"}},{"name":"invoke_subagent","args":{"TypeName":"\\"phase-runner\\"","Prompt":"ejecuta"}}]}\n'
            printf '{"type":"GENERIC","step_index":2,"content":"conversationId: %s"}\n' "$r2cid"
            printf '{"type":"GENERIC","step_index":3,"content":"conversationId: %s"}\n' "$e2cid"
            printf '{"type":"GENERIC","step_index":4,"content":"conversationId: %s"}\n' "$p2cid"
        } > "$m2tp_compact"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"[Message] from parent sender=%s: revisa el diff"}\n' "$m2cid" > "$r2tp"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"[Message] from parent sender=%s: busca rutas"}\n' "$m2cid" > "$e2tp"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"[Message] from parent sender=%s: ejecuta la tarea"}\n' "$m2cid" > "$p2tp"

        # Registrar el padre vía SessionStart apuntando a transcript_full.jsonl (lib.sh debe preferir transcript.jsonl)
        printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$m2cid" "$ar" "$m2tp_full" \
            | sh "$ar/bin/hooks/phase-brief.sh" > /dev/null

        out_r2=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"rr1","name":"run_command","args":{"CommandLine":"rm -f foo"}}}' "$r2cid" "$ar" "$r2tp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        out_r2_ok=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"rr2","name":"run_command","args":{"CommandLine":"git status"}}}' "$r2cid" "$ar" "$r2tp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '%s' "$out_r2" | grep -q '"decision":"deny"' && printf '%s' "$out_r2" | grep -q '.agents/agents/reviewer.md' && [ -z "$out_r2_ok" ] \
            && ok 'antigravity: sub:reviewer realista (sin agents/*.md) bloquea escritura y permite lectura' \
            || fail "antigravity: sub:reviewer realista falló (deny=$out_r2 ok=$out_r2_ok)"

        out_e2=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"er1","name":"run_command","args":{"CommandLine":"touch foo"}}}' "$e2cid" "$ar" "$e2tp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        out_e2_ok=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"er2","name":"run_command","args":{"CommandLine":"git diff"}}}' "$e2cid" "$ar" "$e2tp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '%s' "$out_e2" | grep -q '"decision":"deny"' && printf '%s' "$out_e2" | grep -q '.agents/agents/explorer.md' && [ -z "$out_e2_ok" ] \
            && ok 'antigravity: sub:explorer realista (sin agents/*.md) bloquea escritura y permite lectura' \
            || fail "antigravity: sub:explorer realista falló (deny=$out_e2 ok=$out_e2_ok)"

        printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pr2","name":"run_command","args":{"CommandLine":"sh bin/verify.sh --fast"}}}' "$p2cid" "$ar" "$p2tp" \
            | sh "$ar/bin/hooks/guard-bash.sh" > /dev/null
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pr2","name":"run_command"}}' "$p2cid" "$ar" "$p2tp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        [ ! -f "$ar/.git/phase-runtime/budget-$p2cid" ] && [ ! -f "$ar/.git/phase-runtime/t0-pr2" ] \
            && grep -q "	script	$p2cid	bin/verify.sh --fast	" "$ar/.git/phase-runtime/perf-phase_01-demo_01.tsv" \
            && ok 'antigravity: sub:phase-runner realista (sin agents/*.md) cierra t0 en budget-tracker' \
            || fail 'antigravity: sub:phase-runner realista no cerró t0 o creó budget'

        # Respaldo por firmas del prompt inicial sin transcript del padre
        rfb_cid="99999999-1111-2222-3333-444444444444"
        pfb_cid="88888888-1111-2222-3333-444444444444"
        rfb_tp="$broot/$rfb_cid/.system_generated/logs/transcript_full.jsonl"
        pfb_tp="$broot/$pfb_cid/.system_generated/logs/transcript_full.jsonl"
        mkdir -p "${rfb_tp%/*}" "${pfb_tp%/*}"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"revisión: fase 01 · base: abc123"}\n' > "$rfb_tp"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"épica 01-demo · fase 01 · modo: arreglo"}\n' > "$pfb_tp"
        out_rfb=$(printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"rfb1","name":"run_command","args":{"CommandLine":"rm -f bar"}}}' "$rfb_cid" "$ar" "$rfb_tp" \
            | sh "$ar/bin/hooks/guard-bash.sh")
        printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb1","name":"run_command","args":{"CommandLine":"sh bin/verify.sh --fast"}}}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/guard-bash.sh" > /dev/null
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb1","name":"run_command"}}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        # exitCode distinto de 0 en PostToolUse de Antigravity debe registrar RC=1 (exitCode 0 deja RC=0)
        printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb2","name":"run_command","args":{"CommandLine":"sh bin/check-docs.sh --strict"}}}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/guard-bash.sh" > /dev/null
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb2","name":"run_command"},"exitCode":1}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        printf '{"hookEventName":"PreToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb3","name":"run_command","args":{"CommandLine":"sh bin/check-docs.sh --strict"}}}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/guard-bash.sh" > /dev/null
        printf '{"hookEventName":"PostToolUse","conversationId":"%s","cwd":"%s","transcriptPath":"%s","toolCall":{"id":"pfb3","name":"run_command"},"exitCode":0}' "$pfb_cid" "$ar" "$pfb_tp" \
            | sh "$ar/bin/hooks/budget-tracker.sh" > /dev/null
        printf '%s' "$out_rfb" | grep -q '"decision":"deny"' \
            && grep -q "	script	$pfb_cid	bin/verify.sh --fast	" "$ar/.git/phase-runtime/perf-phase_01-demo_01.tsv" \
            && awk -F '\t' -v sid="$pfb_cid" '$2 == "script" && $3 == sid && $4 == "bin/check-docs.sh --strict" { if ($6 == 1) f=1; if ($6 == 0) z=1 } END { exit !(f && z) }' "$ar/.git/phase-runtime/perf-phase_01-demo_01.tsv" \
            && ok 'antigravity: respaldo por firmas del prompt inicial y RC=1/0 por exitCode en budget-tracker' \
            || fail "antigravity: respaldo por firmas del prompt o RC por exitCode falló (out_rfb=$out_rfb)"
    )
}

test_quota_resume() {
    printf '◆ quota-resume (resume-state.sh, aviso preventivo en budget-tracker y hook Stop on-quota-stop)\n'
    qr="$WORK/quota-repo"
    mkdir -p "$qr"
    sh "$ROOT/install.sh" --stack laravel --target "$qr" > /dev/null 2>&1 \
        && ok 'quota-resume: install.sh instala /pause, /continue, resume-state.sh y on-quota-stop.sh' \
        || { fail 'quota-resume: install.sh falló'; return; }
    for f in .claude/skills/pause/SKILL.md .claude/skills/continue/SKILL.md bin/resume-state.sh bin/hooks/on-quota-stop.sh; do
        [ -f "$qr/$f" ] && grep -qF " $f" "$qr/.ai/protocol.lock" \
            || fail "quota-resume: falta $f o no está en protocol.lock"
    done

    (
        cd "$qr" || exit 1
        git init -q -b main
        git config user.name test; git config user.email test@example.com
        mkdir -p .ai/epics/42-tenant-subdomain
        printf '# Epic 42\n> **Ejecución:** run-epic\n' > .ai/epics/42-tenant-subdomain/epic-plan.md
        printf '# Fase 04\n> **Estado:** EN_CURSO\n' > .ai/epics/42-tenant-subdomain/phase-04.md
        printf '# Estado\n- **Épica activa:** `42-tenant-subdomain`\n- **Fase activa:** `04`\n' > .ai/STATE.md
        git add -A && git commit -q -m 'chore(protocol): init'

        # 1. Autodetección sin resume.md en main con borrador de planificación, en phase/ y en epic/
        printf 'draft\n' > .ai/epics/42-tenant-subdomain/phase-05.md
        s_plan=$(sh "$qr/bin/resume-state.sh" show)
        printf '%s' "$s_plan" | grep -q 'workflow_sugerido:\*\* plan-epic' \
            && printf '%s' "$s_plan" | grep -q 'args_sugeridos:\*\* 42-tenant-subdomain' \
            && ok 'quota-resume: show autodetecta planificación sucia en main' \
            || fail "quota-resume: autodetección planificación falló ($s_plan)"
        rm -f .ai/epics/42-tenant-subdomain/phase-05.md

        git switch -q -c epic/42-tenant-subdomain
        s_epic=$(sh "$qr/bin/resume-state.sh" show)
        printf '%s' "$s_epic" | grep -q 'workflow_sugerido:\*\* run-epic' \
            && printf '%s' "$s_epic" | grep -q 'args_sugeridos:\*\* 42-tenant-subdomain' \
            && ok 'quota-resume: show autodetecta run-epic en rama epic/<slug>' \
            || fail "quota-resume: autodetección run-epic falló ($s_epic)"

        # 2. save / show (con contraste en vivo) / clear, sin ensuciar git status
        sh "$qr/bin/resume-state.sh" save \
            --workflow run-epic --args 42-tenant-subdomain --reason 429_subagent \
            --reset '~2h 7m' --step 'fase 04 cerrada; pendiente /review tramo 4' \
            --notes 'reviewer devolvió 429 en flash e inherit' \
            --next 'ejecutar /review tramo 4 y seguir con fases 05 y 06' --source agent > /dev/null
        [ -z "$(git status --short)" ] \
            && ok 'quota-resume: save escribe fuera del árbol (git status limpio)' \
            || fail "quota-resume: save ensució git status ($(git status --short))"
        s_saved=$(sh "$qr/bin/resume-state.sh" show)
        printf '%s' "$s_saved" | grep -q 'reason:\*\* 429_subagent' \
            && printf '%s' "$s_saved" | grep -q 'reset:\*\* ~2h 7m' \
            && printf '%s' "$s_saved" | grep -q 'pendiente /review tramo 4' \
            && printf '%s' "$s_saved" | grep -q '## Contraste en vivo' \
            && ok 'quota-resume: show imprime relevo completo y contraste en vivo' \
            || fail "quota-resume: show no devolvió el relevo esperado ($s_saved)"

        # 3. on-quota-stop.sh NO pisa un resume.md recién escrito por agent (≤ 180 s)
        broot="$WORK/qr-brain"
        mcid="44444444-1111-2222-3333-444444444444"
        rcid="55555555-1111-2222-3333-444444444444"
        mtp="$broot/$mcid/.system_generated/logs/transcript.jsonl"
        rtp="$broot/$rcid/.system_generated/logs/transcript.jsonl"
        mkdir -p "${mtp%/*}" "${rtp%/*}"
        printf '{"type":"USER_INPUT","source":"USER_EXPLICIT","content":"/run-epic 42-tenant-subdomain"}\n' > "$mtp"
        printf '{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"# Revisor de una fase"}\n' > "$rtp"
        out_keep=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"ERROR","error":"RESOURCE_EXHAUSTED (code 429) resets in ~2h 7m","lastUserInput":"/run-epic 42-tenant-subdomain"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        [ "$out_keep" = '{}' ] && grep -q 'source:\*\* agent' "$qr/.git/phase-runtime/resume.md" \
            && ok 'quota-resume: on-quota-stop respeta resume.md reciente escrito por agent' \
            || fail "quota-resume: on-quota-stop sobrescribió resume.md de agent (out=$out_keep)"

        # 4. clear + on-quota-stop.sh en Antigravity: NO_TOOL_CALL no guarda; sub:reviewer no guarda; ERROR 429 de main SÍ guarda
        sh "$qr/bin/resume-state.sh" clear > /dev/null
        [ ! -f "$qr/.git/phase-runtime/resume.md" ] || fail 'quota-resume: clear no borró resume.md'

        out_ok=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","error":"","lastUserInput":"/run-epic 42-tenant-subdomain"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        [ "$out_ok" = '{}' ] && [ ! -f "$qr/.git/phase-runtime/resume.md" ] \
            && ok 'quota-resume: on-quota-stop ignora Stop normal (NO_TOOL_CALL)' \
            || fail "quota-resume: on-quota-stop escribió en NO_TOOL_CALL (out=$out_ok)"

        out_sub=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"ERROR","error":"RESOURCE_EXHAUSTED (code 429)"}' "$rcid" "$qr" "$rtp" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        [ "$out_sub" = '{}' ] && [ ! -f "$qr/.git/phase-runtime/resume.md" ] \
            && ok 'quota-resume: on-quota-stop ignora subagentes en Antigravity' \
            || fail "quota-resume: on-quota-stop escribió desde subagente (out=$out_sub)"

        out_429=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"ERROR","error":"RESOURCE_EXHAUSTED (code 429) resets in ~2h 7m","lastUserInput":"/run-epic 42-tenant-subdomain"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        [ "$out_429" = '{}' ] && [ -f "$qr/.git/phase-runtime/resume.md" ] \
            && grep -q 'source:\*\* hook-stop' "$qr/.git/phase-runtime/resume.md" \
            && grep -q 'workflow:\*\* run-epic' "$qr/.git/phase-runtime/resume.md" \
            && grep -q 'args:\*\* 42-tenant-subdomain' "$qr/.git/phase-runtime/resume.md" \
            && grep -q 'reset:\*\* ~2h 7m' "$qr/.git/phase-runtime/resume.md" \
            && grep -qF "$mtp" "$qr/.git/phase-runtime/resume.md" \
            && ok 'quota-resume: on-quota-stop guarda snapshot determinista ante 429 en Antigravity' \
            || fail "quota-resume: on-quota-stop falló en 429 Antigravity (out=$out_429)"

        # 4b. Antirrebote <= 60 s para source: hook-stop en el mismo HEAD (no duplica filas quota en perf-*.tsv)
        pf="$qr/.git/phase-runtime/perf-epic_42-tenant-subdomain.tsv"
        q_before=$(grep -c '	quota	' "$pf" 2> /dev/null || true)
        out_429_dup=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"ERROR","error":"RESOURCE_EXHAUSTED (code 429) resets in ~2h 7m","lastUserInput":"/run-epic 42-tenant-subdomain"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        q_after=$(grep -c '	quota	' "$pf" 2> /dev/null || true)
        [ "$out_429_dup" = '{}' ] && [ "$q_before" = 1 ] && [ "$q_after" = 1 ] \
            && ok 'quota-resume: on-quota-stop aplica antirrebote <= 60 s para hook-stop en el mismo HEAD' \
            || fail "quota-resume: antirrebote hook-stop falló (before=$q_before after=$q_after out=$out_429_dup)"

        # 4c. Preferir transcript.jsonl compacto sobre transcript_full.jsonl si coexisten
        sh "$qr/bin/resume-state.sh" clear > /dev/null
        mtp_full="${mtp%/*}/transcript_full.jsonl"
        printf '{"type":"USER_INPUT","source":"USER_EXPLICIT","content":"/run-epic 42-tenant-subdomain"}\n' > "$mtp_full"
        out_full=$(printf '{"hookEventName":"Stop","conversationId":"%s","cwd":"%s","transcriptPath":"%s","terminationReason":"ERROR","error":"RESOURCE_EXHAUSTED (code 429)"}' "$mcid" "$qr" "$mtp_full" \
            | sh "$qr/bin/hooks/on-quota-stop.sh")
        [ "$out_full" = '{}' ] && grep -qF "transcript:** $mtp" "$qr/.git/phase-runtime/resume.md" \
            && ! grep -qF 'transcript_full.jsonl' "$qr/.git/phase-runtime/resume.md" \
            && ok 'quota-resume: on-quota-stop prefiere transcript.jsonl sobre transcript_full.jsonl' \
            || fail "quota-resume: on-quota-stop no prefirió transcript.jsonl (out=$out_full)"

        # 4d. Visibilidad de resume.md en phase-brief.sh (SessionStart, en rama de trabajo y fuera, agy y claude, omitido en --resumen)
        pb_agy_work=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/phase-brief.sh")
        printf '%s' "$pb_agy_work" | grep -q '"user_markdown"' \
            && printf '%s' "$pb_agy_work" | grep -q '/continue' \
            && printf '%s' "$pb_agy_work" | grep -q 'Estado de /run-epic' \
            && ok 'quota-resume: phase-brief (agy, rama de trabajo) emite aviso de resume.md con user_markdown y brief' \
            || fail "quota-resume: phase-brief agy en rama de trabajo falló ($pb_agy_work)"

        pb_cl_work=$(printf '{"session_id":"csw","cwd":"%s"}' "$qr" | sh "$qr/bin/hooks/phase-brief.sh")
        printf '%s' "$pb_cl_work" | grep -q 'relevo guardado' \
            && printf '%s' "$pb_cl_work" | grep -q '/continue' \
            && printf '%s' "$pb_cl_work" | grep -q 'Estado de /run-epic' \
            && ok 'quota-resume: phase-brief (claude, rama de trabajo) antepone aviso de resume.md' \
            || fail "quota-resume: phase-brief claude en rama de trabajo falló ($pb_cl_work)"

        pb_compact=$(printf '{"session_id":"csw","cwd":"%s"}' "$qr" | sh "$qr/bin/hooks/phase-brief.sh" --resumen)
        ! printf '%s' "$pb_compact" | grep -q 'relevo guardado' \
            && printf '%s' "$pb_compact" | grep -q 'Conserva literalmente' \
            && ok 'quota-resume: phase-brief --resumen omite aviso de resume.md' \
            || fail "quota-resume: phase-brief --resumen no omitió aviso ($pb_compact)"

        pb_agy_sub=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$rcid" "$qr" "$rtp" \
            | sh "$qr/bin/hooks/phase-brief.sh")
        [ "$pb_agy_sub" = '{}' ] \
            && ok 'quota-resume: phase-brief omite aviso de resume.md en subagentes' \
            || fail "quota-resume: phase-brief avisó en subagente ($pb_agy_sub)"

        git switch -q main
        pb_agy_main=$(printf '{"hookEventName":"SessionStart","conversationId":"%s","cwd":"%s","transcriptPath":"%s"}' "$mcid" "$qr" "$mtp" \
            | sh "$qr/bin/hooks/phase-brief.sh")
        printf '%s' "$pb_agy_main" | grep -q '"user_markdown"' \
            && printf '%s' "$pb_agy_main" | grep -q '/continue' \
            && ! printf '%s' "$pb_agy_main" | grep -q 'Estado de /run-epic' \
            && ok 'quota-resume: phase-brief (agy, main) emite aviso de resume.md con user_markdown' \
            || fail "quota-resume: phase-brief agy en main falló ($pb_agy_main)"

        pb_cl_main=$(printf '{"session_id":"csm","cwd":"%s"}' "$qr" | sh "$qr/bin/hooks/phase-brief.sh")
        printf '%s' "$pb_cl_main" | grep -q 'relevo guardado' \
            && printf '%s' "$pb_cl_main" | grep -q '/continue' \
            && ! printf '%s' "$pb_cl_main" | grep -q 'Estado de /run-epic' \
            && ok 'quota-resume: phase-brief (claude, main) emite aviso de resume.md' \
            || fail "quota-resume: phase-brief claude en main falló ($pb_cl_main)"

        git switch -q epic/42-tenant-subdomain
        sh "$qr/bin/resume-state.sh" clear > /dev/null

        # 5. quota-update (puente statusLine de Claude Code) + aviso preventivo en budget-tracker (incluso en main) + Stop en Claude
        git switch -q main
        now_ep=$(date +%s)
        fut5=$((now_ep + 2400))
        fut7=$((now_ep + 86400))
        qfile="$WORK/claude-quota-state"
        qout=$(printf '{"cwd":"%s","context_window":{"used_percentage":99.9},"rate_limits":{"five_hour":{"used_percentage":92.4,"resets_at":%d},"seven_day":{"used_percentage":41.0,"resets_at":%d}}}' "$qr" "$fut5" "$fut7" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/resume-state.sh" quota-update --print)
        [ "$qout" = '5h:92% 7d:41%' ] \
            && ok 'quota-resume: quota-update extrae five_hour/seven_day sin confundir context_window' \
            || fail "quota-resume: quota-update devolvió «$qout»"

        # budget-tracker en main (planificación) avisa la primera vez y aplica antirrebote en la segunda
        bt1=$(printf '{"session_id":"cs1","cwd":"%s","tool_name":"Read"}' "$qr" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/hooks/budget-tracker.sh")
        bt2=$(printf '{"session_id":"cs1","cwd":"%s","tool_name":"Read"}' "$qr" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/hooks/budget-tracker.sh")
        printf '%s' "$bt1" | grep -q 'additionalContext' && printf '%s' "$bt1" | grep -q '5h: 92%' && printf '%s' "$bt1" | grep -q '/continue' && [ -z "$bt2" ] \
            && ok 'quota-resume: budget-tracker avisa cuota 5h en main (planificación) con antirrebote' \
            || fail "quota-resume: budget-tracker cuota falló (bt1=$bt1 bt2=$bt2)"

        # Stop en Claude Code con cuota >= 90 guarda resume.md; con cuota baja no guarda
        out_cs=$(printf '{"session_id":"cs1","cwd":"%s","transcript_path":"/tmp/cs1.jsonl","stop_reason":"end_turn"}' "$qr" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/hooks/on-quota-stop.sh")
        [ -z "$out_cs" ] && [ -f "$qr/.git/phase-runtime/resume.md" ] \
            && grep -q 'reason:\*\* quota_5h' "$qr/.git/phase-runtime/resume.md" \
            && ok 'quota-resume: on-quota-stop en Claude Code guarda resume.md al cruzar umbral de cuota' \
            || fail "quota-resume: on-quota-stop Claude Code falló (out=$out_cs)"

        sh "$qr/bin/resume-state.sh" clear > /dev/null
        printf '%s 20 %s 10 %s\n' "$now_ep" "$fut5" "$fut7" > "$qr/.git/phase-runtime/quota-state"
        printf '%s 20 %s 10 %s\n' "$now_ep" "$fut5" "$fut7" > "$qfile"
        out_cs_low=$(printf '{"session_id":"cs2","cwd":"%s","stop_reason":"end_turn"}' "$qr" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/hooks/on-quota-stop.sh")
        [ -z "$out_cs_low" ] && [ ! -f "$qr/.git/phase-runtime/resume.md" ] \
            && ok 'quota-resume: on-quota-stop en Claude Code no escribe con cuota baja' \
            || fail "quota-resume: on-quota-stop Claude Code escribió con cuota baja (out=$out_cs_low)"

        # Caché caducada (> 10 min) no dispara aviso preventivo en budget-tracker
        old_ep=$((now_ep - 1200))
        printf '%s 99 %s 99 %s\n' "$old_ep" "$fut5" "$fut7" > "$qr/.git/phase-runtime/quota-state"
        printf '%s 99 %s 99 %s\n' "$old_ep" "$fut5" "$fut7" > "$qfile"
        bt_old=$(printf '{"session_id":"cs3","cwd":"%s","tool_name":"Read"}' "$qr" \
            | CLAUDE_QUOTA_STATE="$qfile" sh "$qr/bin/hooks/budget-tracker.sh")
        [ -z "$bt_old" ] \
            && ok 'quota-resume: budget-tracker ignora caché de cuota caducada' \
            || fail "quota-resume: budget-tracker disparó con caché caducada ($bt_old)"
    )
}

for k in $KITS; do group run_kit "$k"; done
group test_ci_status
group test_nextjs_gate_rules
group test_verify_lib
group test_structure
group test_hooks
group test_hooks_epic
group test_antigravity
group test_quota_resume
group test_perf_log
group test_review_route
group test_doctor
group test_reaper
group test_staging
group test_guide
group test_workspace
flush_groups

printf '\n'
if [ "$FAIL" -eq 0 ]; then echo '✓ tests/run.sh: todo en verde'; else echo '✗ tests/run.sh: hay fallos'; fi
exit "$FAIL"
