#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify.sh — el único gate de «el código está sano».
#
# ◆ CÓMO SE EJECUTA
#   bash bin/verify.sh            todos los gates: el del cierre de una fase
#   bash bin/verify.sh --all      igual, aunque desde el último verde sólo
#                                 hayan cambiado documentos (bin/verify-seal.sh)
#   bash bin/verify.sh --fast     sólo los baratos (sin la auditoría, los
#                                 tests, los E2E ni el build): el de cada
#                                 commit de fila
#                                 (.claude/skills/phase/SKILL.md §Commits
#                                 durante la fase)
#   bash bin/verify.sh --related <rev>
#                                 --fast y además los tests relacionados con
#                                 lo que cambió desde <rev> (git diff <rev>..HEAD):
#                                 vitest related y, si cambia bin/<script>.*,
#                                 tests/bin/<script>.test.*.
#                                 No toca MIN_TESTS. Un <rev> que no existe sale 2.
#   Sirve igual `sh bin/verify.sh` o un script `"verify": "sh bin/verify.sh"`
#   en package.json.
#
# ◆ CONTRATO
#   Sale 0 si todo está en verde y != 0 si algo falla. Este script es la ÚNICA
#   descripción de los gates y de su orden: la skill /phase y .ai/WORKFLOW.md
#   remiten aquí sin repetirlos, así que se cambian aquí sin tocar
#   documentación. Orden: barato primero (documentos, contrato, tipos, estilo),
#   los tests y `next build` al final.
#
# ◆ EL PROYECTO
#   Este script es del kit: una fase no lo cambia (.ai/WORKFLOW.md §Archivos
#   del protocolo). La baseline, que sólo se mueve en la dirección buena, es
#   del proyecto y vive en .ai/project/verify.conf, que el script lee al
#   empezar.
#
# ◆ HERRAMIENTAS
#   Además de las del stack (package.json): git y gitleaks (gates «protocolo»
#   y «secretos»).
#   Si falta una, su gate falla y dice cómo instalarla.
#
# ◆ LOTES Y LOGS (bin/verify-lib.sh)
#   Los gates de un lote corren a la vez (VERIFY_JOBS); cada flush cierra uno.
#   Lo que genera archivos va antes de lo que los lee: «contrato» antes de
#   «tipos», «tipos» antes de «estilo», y `next build`, que escribe .next/,
#   solo y al final. El log entero de un gate en rojo queda en
#   .git/verify-logs/; cada ejecución usa su propio directorio temporal.
# ─────────────────────────────────────────────────────────────────────────────
cd "$(dirname "$0")/.." || exit 1

# ─────────────────────────────────────────────────────────────────────────────
# CONFIGURACIÓN DEL PROYECTO: MIN_TESTS y MAX_SUPPRESSIONS
# ─────────────────────────────────────────────────────────────────────────────
[ -f .ai/project/verify.conf ] || {
    echo '✗ falta .ai/project/verify.conf (la baseline del proyecto); install.sh --upgrade lo crea'
    exit 1
}
# shellcheck source=/dev/null  # es del proyecto
. ./.ai/project/verify.conf
: "${MIN_TESTS:?falta en .ai/project/verify.conf}"
: "${MAX_SUPPRESSIONS:?falta en .ai/project/verify.conf}"
: "${I18N_CATALOGS=src/shared/i18n/messages/*.json}"  # sin la línea, este valor; vacío la apaga

# run, flush, metric y el sello: bin/verify-lib.sh, del núcleo.
[ -f bin/verify-lib.sh ] || { echo '✗ falta bin/verify-lib.sh (core 2.52.0 o posterior): install.sh --upgrade'; exit 1; }
# shellcheck source=/dev/null  # es del núcleo
. ./bin/verify-lib.sh
verify_init "$@"
# Sin node_modules/, npx pregunta si descarga cada herramienta, y como la salida de cada gate va a un archivo, la pregunta
# no se ve y el verify se queda esperando una respuesta: falla antes, diciendo qué falta.
[ -d node_modules ] || { echo '✗ verify: falta node_modules/: instala las dependencias con «npm ci» y vuelve a lanzarlo'; exit 1; }
export NO_COLOR=1 NEXT_TELEMETRY_DISABLED=1

# ─────────────────────────────────────────────────────────────────────────────
# Gates propios del stack
# ─────────────────────────────────────────────────────────────────────────────

# La deuda de lint congelada sólo mengua (.ai/RULES.md §Verificación del stack).
# shellcheck disable=SC2329  # se invoca a través de run()
suppressions_gate() {
    n=0
    if [ -f eslint-suppressions.json ]; then
        # La suma de todos los «"count": N» del archivo que genera `eslint --suppress-all`.
        n=$(grep -oE '"count": *[0-9]+' eslint-suppressions.json | grep -oE '[0-9]+$' | awk '{ s += $1 } END { print s + 0 }')
    fi
    metric MAX_SUPPRESSIONS "$n"
    echo "supresiones: $n (máximo $MAX_SUPPRESSIONS)"
    [ "$n" -le "$MAX_SUPPRESSIONS" ] || { echo "las supresiones subieron: $n > $MAX_SUPPRESSIONS"; return 1; }
}

# Ningún secreto en el historial de git: lo que se empuja ya no se puede retirar. Va antes del push, también con
# --fast.
# shellcheck disable=SC2329  # se invoca a través de run()
secrets_gate() {
    command -v gitleaks > /dev/null 2>&1 || {
        echo 'falta gitleaks (https://github.com/gitleaks/gitleaks#installing; en la nube, docs/modos.md del kit)'
        return 1
    }
    # Con --fast, sólo los commits que la rama añade a la base (el historial entero lo mira el verify completo).
    range=
    if [ "$FAST" -eq 1 ]; then
        for b in origin/main main; do
            git rev-parse --verify -q "$b^{commit}" > /dev/null 2>&1 && { range="$b..HEAD"; break; }
        done
    fi
    if [ -n "$range" ]; then
        gitleaks git --no-banner --no-color --redact --verbose --log-level=warn --log-opts="$range" . \
            && echo "secretos: ninguno en los commits de $range (el verify completo mira el historial entero)"
    else
        gitleaks git --no-banner --no-color --redact --verbose --log-level=warn . && echo 'secretos: ninguno en el historial de git'
    fi
}

# Los tipos de las rutas (LayoutProps, PageProps…) los genera Next en .next/types, que no se versiona: en un clon
# limpio no existen hasta que algo los genera. `next dev` escribe los suyos en .next/dev/types, que el tsconfig.json
# de create-next-app también incluye y `next typegen` no regenera: tras mover una ruta, los de un `next dev`
# anterior citan la que ya no existe y ponen en rojo «tipos» y «build». Se borran, como en la CI, que nunca los
# tiene; `next dev` los vuelve a escribir al arrancar o al cambiar una ruta.
# shellcheck disable=SC2329  # se invoca a través de run()
types_gate() {
    rm -rf .next/dev/types
    npx next typegen > "$TMPD/typegen.log" 2>&1 || { cat "$TMPD/typegen.log"; return 1; }
    npx tsc --noEmit --incremental --tsBuildInfoFile node_modules/.cache/tsc/verify.tsbuildinfo
}

# La regla de capas sigue activa: eslint.config.mjs es del proyecto, y uno que no importa eslint.layers.mjs (o que
# la apaga) dejaría pasar cualquier import. Se mira la configuración efectiva de un archivo de una feature.
# shellcheck disable=SC2329  # se invoca a través de run()
layers_gate() {
    # Un .tsx: sólo en un componente se ven las reglas de textos, colores y accesibilidad.
    npx eslint --print-config src/features/demo/ui/Demo.tsx > "$TMPD/eslint.json" || return 1
    node -e '
        const rules = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).rules || {};
        const kit = ["boundaries/dependencies", "react/jsx-no-literals", "no-console", "no-restricted-globals",
            "no-restricted-properties", "no-restricted-syntax", "jsx-a11y/alt-text", "jsx-a11y/anchor-is-valid",
            "jsx-a11y/label-has-associated-control"];
        const off = kit.filter((r) => ![2, "error"].includes([].concat(rules[r] ?? 0)[0]));
        if (off.length) {
            console.log("no están activas como error: " + off.join(", ") + ". eslint.config.mjs tiene que importar eslint.layers.mjs y no bajarlas");
            process.exit(1);
        }
        console.log("capas: las reglas de eslint.layers.mjs están activas");
    ' "$TMPD/eslint.json"
}

# Un catálogo de traducciones (.ai/project/verify.conf, I18N_CATALOGS) no repite una clave en el mismo objeto:
# JSON.parse se queda con la última sin avisar y ningún otro gate lo ve. Sin archivos que coincidan, pasa.
# shellcheck disable=SC2329  # se invoca a través de run()
keys_gate() {
    n=0
    # El patrón se expande aquí a propósito (varios separados por espacios).
    # shellcheck disable=SC2086
    for f in $I18N_CATALOGS; do
        [ -f "$f" ] || continue
        n=$((n + 1))
        node -e '
            const t = require("fs").readFileSync(process.argv[1], "utf8");
            const st = [];
            let bad = 0;
            for (let i = 0; i < t.length; i++) {
                const c = t[i];
                if (c === "{") st.push({ o: true, k: new Set(), key: true });
                else if (c === "[") st.push({ o: false });
                else if (c === "}" || c === "]") st.pop();
                else if (c === ",") { const s = st[st.length - 1]; if (s && s.o) s.key = true; }
                else if (c === "\"") {
                    let j = i + 1;
                    while (t[j] !== "\"") j += t[j] === "\\" ? 2 : 1;
                    const s = st[st.length - 1];
                    if (s && s.o && s.key) {
                        const k = JSON.parse(t.slice(i, j + 1));
                        if (s.k.has(k)) { console.log(process.argv[1] + ": clave repetida «" + k + "»"); bad++; }
                        s.k.add(k);
                        s.key = false;
                    }
                    i = j;
                }
            }
            process.exit(bad ? 1 : 0);
        ' "$f" || return 1
    done
    echo "claves: $n catálogo(s) sin claves repetidas"
}

# Los tests y su baseline: el conteo sale de la línea «Tests  N passed» de Vitest (anclada, para no
# confundirla con «Test Files»). Sin archivos de test, cuenta 0. Su salida va entera al log del gate.
# shellcheck disable=SC2329  # se invoca a través de run()
tests_gate() {
    [ -z "$RELATED" ] || { related_gate; return; }
    npx vitest run --reporter=dot --passWithNoTests > "$TMPD/vitest.log" 2>&1
    rc=$?
    cat "$TMPD/vitest.log"
    [ "$rc" -eq 0 ] || return 1
    count=$(grep -E '^[[:space:]]*Tests[[:space:]]+[0-9]+[[:space:]]+passed' "$TMPD/vitest.log" | grep -oE '[0-9]+' | head -n 1)
    if [ -z "$count" ]; then
        grep -q 'No test files found' "$TMPD/vitest.log" || { echo 'no pude leer el conteo de tests de la salida de Vitest'; return 1; }
        count=0
    fi
    metric MIN_TESTS "$count"
    echo "tests: $count (mínimo $MIN_TESTS)"
    [ "$count" -ge "$MIN_TESTS" ] || { echo "el conteo de tests bajó: $count < $MIN_TESTS"; return 1; }
}

# Con --related <rev>: sólo los tests relacionados con el código que cambió desde <rev>, y tests/bin/<script>.test.* si
# cambió bin/<script>.*. No mide MIN_TESTS (eso es del verify completo).
# shellcheck disable=SC2329  # se invoca a través de run()
related_gate() {
    changed=$(git diff --name-only --diff-filter=ACMR "$RELATED..HEAD" -- 2> /dev/null)
    files=$(printf '%s\n' "$changed" | grep -E '\.(tsx?|jsx?|mjs|cjs)$')
    bin_tests=$(
        printf '%s\n' "$changed" | while IFS= read -r f; do
            case "$f" in bin/*) ;; *) continue ;; esac
            base=${f#bin/}
            case "$base" in */*) continue ;; esac
            base=${base%.*}
            for t in tests/bin/"$base".test.*; do
                [ -f "$t" ] && printf '%s\n' "$t"
            done
        done | sort -u
    )
    [ -n "$files" ] || [ -n "$bin_tests" ] || { echo 'sin archivos de código: nada que probar'; return 0; }
    rc=0
    OLDIFS=$IFS
    if [ -n "$files" ]; then
        echo "tests relacionados con $(printf '%s\n' "$files" | wc -l | tr -d ' ') archivos de código cambiados desde $RELATED"
        set -f
        IFS='
'
        # shellcheck disable=SC2086  # una ruta por línea; sin globs
        set -- $files
        IFS=$OLDIFS
        set +f
        npx vitest related "$@" --run --reporter=dot --passWithNoTests || rc=1
    fi
    if [ -n "$bin_tests" ]; then
        echo "tests de bin/ para scripts cambiados desde $RELATED"
        set -f
        IFS='
'
        # shellcheck disable=SC2086  # una ruta por línea; sin globs
        set -- $bin_tests
        IFS=$OLDIFS
        set +f
        npx vitest run "$@" --reporter=dot --passWithNoTests || rc=1
    fi
    return "$rc"
}

# ─────────────────────────────────────────────────────────────────────────────
# Gates — barato primero, en lotes
# ─────────────────────────────────────────────────────────────────────────────
# check-docs salta las fases cerradas que no cambiaron; --all (y la CI, que no tiene sello ni historia que comparar) las revisa.
DOCS_ARGS=--strict
{ [ "$ALL" -eq 1 ] || [ -n "${CI:-}" ]; } && DOCS_ARGS='--strict --all'
# Lote 1: los baratos, que sólo leen. «contrato» genera en su directorio temporal y va antes de «tipos», que compila
# contra lo que genera.
# shellcheck disable=SC2086  # son dos opciones
run 'docs'         sh bin/check-docs.sh $DOCS_ARGS
run 'protocolo'    sh bin/check-protocol.sh
run 'secretos'     secrets_gate
run 'contrato'     sh bin/contract.sh --check
run 'capas'        layers_gate
run 'supresiones'  suppressions_gate
run 'claves'       keys_gate
flush
# Lote 2: «tipos», que escribe .next/types, con la auditoría, que consulta la red y no los lee. Sólo lo que se
# despliega: un aviso de una herramienta de desarrollo (linter, tests) no llega al bundle.
run 'tipos'        types_gate
if [ "$FAST" -eq 0 ]; then
    run 'dependencias'  npm audit --audit-level=high --omit=dev
fi
flush
# Lote 3: el lint, tras «tipos» (eslint.config.mjs es del proyecto y puede leer los tipos), con los tests. De los E2E
# sólo se comprueba que la configuración y los specs cargan; correrlos necesita el backend (.ai/rules/tests.md).
run 'estilo'       npx eslint . --max-warnings=0 --cache --cache-location node_modules/.cache/eslint/
if [ "$FAST" -eq 0 ] || [ -n "$RELATED" ]; then
    run 'tests'    tests_gate
fi
if [ "$FAST" -eq 0 ]; then
    run 'e2e'      npx playwright test --list --pass-with-no-tests
fi
flush
# Lote 4: `next build`, que escribe .next/, solo. Los tests y el build son lo más lento: sólo en el verify completo.
if [ "$FAST" -eq 0 ]; then
    run 'build'    npx next build
    flush
else
    printf '\n▸ dependencias, tests, e2e y build  (omitidos con --fast; el cierre de una fase exige el verify completo)\n'
fi

verify_finish
