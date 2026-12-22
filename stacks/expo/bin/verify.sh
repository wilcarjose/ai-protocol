#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify.sh — el único gate de «el código está sano».
#
# ◆ CÓMO SE EJECUTA
#   bash bin/verify.sh            todos los gates: el del cierre de una fase
#   bash bin/verify.sh --all      igual, aunque desde el último verde sólo
#                                 hayan cambiado documentos (bin/verify-seal.sh)
#   bash bin/verify.sh --fast     sólo los baratos (sin la auditoría, los
#                                 tests ni el build): el de cada commit de
#                                 fila (.claude/skills/phase/SKILL.md
#                                 §Commits durante la fase)
#   bash bin/verify.sh --related <rev>
#                                 --fast y además los tests relacionados con
#                                 lo que cambió desde <rev> (git diff <rev>..HEAD):
#                                 jest --findRelatedTests y, si cambia
#                                 bin/<script>.*, tests/bin/<script>.test.*.
#                                 No toca MIN_TESTS. Un <rev> que no existe sale 2.
#   Sirve igual `sh bin/verify.sh` o un script `"verify": "sh bin/verify.sh"`
#   en package.json.
#
# ◆ CONTRATO
#   Sale 0 si todo está en verde y != 0 si algo falla. Este script es la ÚNICA
#   descripción de los gates y de su orden: la skill /phase y .ai/WORKFLOW.md
#   remiten aquí sin repetirlos, así que se cambian aquí sin tocar
#   documentación. Orden: barato primero (documentos, contrato, tipos, estilo,
#   configuración), la auditoría, los tests y el build al final.
#
# ◆ EL PROYECTO
#   Este script es del kit: una fase no lo cambia (.ai/WORKFLOW.md §Archivos
#   del protocolo). La baseline, que sólo se mueve en la dirección buena, es
#   del proyecto y vive en .ai/project/verify.conf, que el script lee al
#   empezar.
#
# ◆ HERRAMIENTAS
#   Además de las del stack (package.json): git y gitleaks (gates «protocolo»
#   y «secretos»). Si falta una, su gate falla y dice cómo instalarla. Nada
#   necesita un emulador ni un Mac: el build sólo exporta el JS de cada
#   plataforma, y corre igual en Linux.
#
# ◆ LOTES Y LOGS (bin/verify-lib.sh)
#   Los gates de un lote corren a la vez (VERIFY_JOBS); cada flush cierra uno.
#   Lo que genera archivos va antes de lo que los lee: «contrato» antes de
#   «tipos», «tipos» (los tipos de Uniwind) antes de «estilo», y el build, que
#   ya exporta las dos plataformas a la vez, solo y al final. El log entero de
#   un gate en rojo queda en .git/verify-logs/; cada ejecución usa su propio
#   directorio temporal, y dos sesiones en paralelo no se pisan los bundles.
# ─────────────────────────────────────────────────────────────────────────────
cd "$(dirname "$0")/.." || exit 1

# ─────────────────────────────────────────────────────────────────────────────
# CONFIGURACIÓN DEL PROYECTO
# ─────────────────────────────────────────────────────────────────────────────
[ -f .ai/project/verify.conf ] || {
    echo '✗ falta .ai/project/verify.conf (la baseline del proyecto); install.sh --upgrade lo crea'
    exit 1
}
# shellcheck source=/dev/null  # es del proyecto
. ./.ai/project/verify.conf
: "${MIN_TESTS:?falta en .ai/project/verify.conf}"
: "${MAX_SUPPRESSIONS:?falta en .ai/project/verify.conf}"
AUDIT_ALLOW=${AUDIT_ALLOW:-}
BUNDLE_MAX_KB=${BUNDLE_MAX_KB:-0}
UNIWIND_CSS=${UNIWIND_CSS:-src/global.css}
UNIWIND_DTS=${UNIWIND_DTS:-src/uniwind-types.d.ts}

# run, flush, metric y el sello: bin/verify-lib.sh, del núcleo.
[ -f bin/verify-lib.sh ] || { echo '✗ falta bin/verify-lib.sh (core 2.52.0 o posterior): install.sh --upgrade'; exit 1; }
# shellcheck source=/dev/null  # es del núcleo
. ./bin/verify-lib.sh
verify_init "$@"
# Sin node_modules/, npx pregunta si descarga cada herramienta, y como la salida de cada gate va a un archivo, la pregunta
# no se ve y el verify se queda esperando una respuesta: falla antes, diciendo qué falta.
[ -d node_modules ] || { echo '✗ verify: falta node_modules/: instala las dependencias con «npm ci» y vuelve a lanzarlo'; exit 1; }
# CI=1: las órdenes de Expo no preguntan ni abren nada.
export NO_COLOR=1 CI=1 EXPO_NO_TELEMETRY=1

# ─────────────────────────────────────────────────────────────────────────────
# Gates propios del stack
# ─────────────────────────────────────────────────────────────────────────────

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

# Los tipos de las rutas (.expo/types/router.d.ts, con experiments.typedRoutes) tampoco se versionan, y sólo los
# escriben el servidor de Metro y `expo export`; `expo customize tsconfig.json` no (SDK 58). Sin ellos, tsc falla con una
# ruta nueva «not assignable to parameter of type…» hasta que el build corre, que es después de «tipos» (#315). Esto llama
# al generador del propio Expo Router (`regenerateDeclarations`, el del servidor) sin hacer el export. Es una API interna:
# si el proyecto no usa typedRoutes o un módulo no se resuelve, lo dice y tsc decide.
# shellcheck disable=SC2329  # se invoca a través de run()
route_types() {
    node - "$PWD" <<'JS' || echo 'tipos: no se pudieron generar los tipos de rutas; tsc seguirá con los que haya'
const path = require("path"), fs = require("fs");
const root = process.argv[2];
const skip = (why) => { console.log("tipos: rutas sin generar (" + why + ")"); process.exit(0); };
// Un paquete puede no estar en la raíz de node_modules (npm lo anida bajo quien lo pide): se busca desde la raíz, desde
// expo, expo-router y @expo/cli.
const dirs = [root];
// @expo/router-server es dependencia de @expo/cli (el que lo carga con el servidor), que cuelga de expo.
for (const [p, from] of [["expo", root], ["expo-router", root], ["@expo/cli", null]]) {
    try { dirs.push(path.dirname(require.resolve(p + "/package.json", { paths: from ? [from] : dirs }))); } catch (e) { /* no está */ }
}
const find = (m) => {
    for (const d of dirs) { try { return require.resolve(m, { paths: [d] }); } catch (e) { /* siguiente */ } }
    return null;
};
try {
    const cfg = find("@expo/config");
    if (!cfg) skip("falta @expo/config");
    const { exp } = require(cfg).getConfig(root, { skipSDKVersionRequirement: true });
    if (!exp.experiments || !exp.experiments.typedRoutes) skip("sin experiments.typedRoutes");
    const dir = ["src/app", "app"].map((d) => path.join(root, d)).find((d) => fs.existsSync(d));
    if (!dir) skip("ni src/app ni app");
    const mod = find("@expo/router-server/build/typed-routes");
    if (!mod) skip("falta @expo/router-server");
    process.env.EXPO_ROUTER_APP_ROOT = dir;
    const out = path.join(root, ".expo", "types");
    fs.mkdirSync(out, { recursive: true });
    require(mod).regenerateDeclarations(out, (exp.extra && exp.extra.router) || {});
} catch (e) {
    console.error(e && e.message);
    process.exit(1);
}
JS
}

# Los tipos de className los genera Uniwind de su hoja, y no se versionan: en un clon limpio no existen hasta que algo
# los genera (Metro, al arrancar, o esto). Después, tsc sobre todo el proyecto.
# shellcheck disable=SC2329  # se invoca a través de run()
types_gate() {
    [ -f "$UNIWIND_CSS" ] || { echo "falta $UNIWIND_CSS, la hoja de Uniwind (UNIWIND_CSS de .ai/project/verify.conf)"; return 1; }
    npx --no-install uniwind generate-artifacts --css "$UNIWIND_CSS" --dts "$UNIWIND_DTS" > "$TMPD/uniwind.log" 2>&1 \
        || { cat "$TMPD/uniwind.log"; return 1; }
    route_types
    npx --no-install tsc --noEmit --incremental --tsBuildInfoFile node_modules/.cache/tsc/verify.tsbuildinfo
}

# El lint, con --max-warnings=0, y el formato del código (src/ y tests/, lo que una fase escribe: los documentos y
# los archivos del kit no son de Prettier). Prettier ordena además las clases de className.
# shellcheck disable=SC2329  # se invoca a través de run()
style_gate() {
    npx --no-install eslint . --max-warnings=0 --cache --cache-location node_modules/.cache/eslint/ || return 1
    npx --no-install prettier --check --no-error-on-unmatched-pattern src tests > "$TMPD/prettier.log" 2>&1 \
        || { cat "$TMPD/prettier.log"; return 1; }
    echo 'estilo: ESLint sin avisos y Prettier sin diferencias'
}

# Las reglas del kit siguen activas: la configuración de ESLint es del proyecto, y una que no importa
# eslint.layers.mjs (o que apaga alguna regla) dejaría pasar cualquier cosa. Se mira la configuración efectiva de un
# componente de una feature.
# shellcheck disable=SC2329  # se invoca a través de run()
layers_gate() {
    npx --no-install eslint --print-config src/features/demo/ui/Demo.tsx > "$TMPD/eslint.json" || return 1
    node -e '
        const rules = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).rules || {};
        const kit = ["boundaries/dependencies", "react/jsx-no-literals", "better-tailwindcss/no-restricted-classes",
            "react-native/no-color-literals", "no-restricted-syntax", "no-restricted-globals", "no-restricted-imports", "no-console"];
        const off = kit.filter((r) => ![2, "error"].includes([].concat(rules[r] ?? 0)[0]));
        if (off.length) {
            console.log("no están activas como error: " + off.join(", ") + ". La configuración de ESLint tiene que importar eslint.layers.mjs y no bajarlas");
            process.exit(1);
        }
        console.log("capas: las reglas de eslint.layers.mjs están activas");
    ' "$TMPD/eslint.json"
}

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

# Lo que las reglas dan por hecho de la configuración de Expo (.ai/rules/plataforma.md): sólo Android e iOS, y, con
# EAS Update, una runtimeVersion que no deje llegar una actualización a un binario con otro código nativo.
# shellcheck disable=SC2329  # se invoca a través de run()
config_gate() {
    npx --no-install expo config --json --type public > "$TMPD/config.json" 2> "$TMPD/config.err" \
        || { cat "$TMPD/config.err"; return 1; }
    # shellcheck disable=SC2016  # los ${…} son de JavaScript, no de sh
    node -e '
        const c = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
        const bad = [];
        const platforms = [].concat(c.platforms ?? []).sort().join(",");
        if (platforms !== "android,ios") bad.push(`platforms es [${platforms}]: tiene que ser ["ios", "android"], sin web`);
        const updates = c.updates && (c.updates.url || c.updates.enabled === true);
        const policy = c.runtimeVersion && c.runtimeVersion.policy;
        if (updates && policy !== "fingerprint") bad.push("con EAS Update, runtimeVersion tiene que ser { policy: \"fingerprint\" }");
        if (bad.length) { console.log(bad.join("\n")); process.exit(1); }
        console.log("config: Android e iOS" + (updates ? ", runtimeVersion fingerprint" : ""));
    ' "$TMPD/config.json"
}

# Las dependencias que se despliegan, sin avisos altos salvo los aceptados (AUDIT_ALLOW); las versiones del SDK, las
# que pide Expo; y ninguna versión con rango en package.json (.ai/RULES.md §Stack y versiones exactas).
# shellcheck disable=SC2329  # se invoca a través de run()
deps_gate() {
    # shellcheck disable=SC2016  # los ${…} son de JavaScript, no de sh
    node -e '
        const p = JSON.parse(require("fs").readFileSync("package.json", "utf8"));
        const exact = /^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$/;
        const bad = [];
        for (const k of ["dependencies", "devDependencies"])
            for (const [n, v] of Object.entries(p[k] ?? {})) if (!exact.test(v)) bad.push(`${n}@${v}`);
        if (bad.length) {
            console.log("versiones con rango en package.json: " + bad.join(" ") + "; fíjalas con npm i --save-exact <paquete>@<versión>");
            process.exit(1);
        }
    ' || return 1
    npx --no-install expo install --check || return 1
    # npm audit sale != 0 si encuentra algo; lo que decide es la lista de avisos altos de su JSON.
    npm audit --omit=dev --json > "$TMPD/audit.json" 2> /dev/null
    # shellcheck disable=SC2016  # los ${…} son de JavaScript, no de sh
    AUDIT_ALLOW=$AUDIT_ALLOW node -e '
        let a;
        try { a = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")); }
        catch { console.log("npm audit no devolvió JSON: ¿hay red?"); process.exit(1); }
        if (a.error) { console.log("npm audit falló: " + (a.error.summary || a.error.code)); process.exit(1); }
        const allow = (process.env.AUDIT_ALLOW || "").split(/\s+/).filter(Boolean);
        const found = new Map();
        for (const v of Object.values(a.vulnerabilities ?? {}))
            for (const x of v.via)
                if (typeof x === "object" && ["high", "critical"].includes(x.severity)) {
                    const id = String(x.url || x.source).replace(/.*\//, "");
                    found.set(id, `${id} (${x.severity}, ${x.name}: ${x.title})`);
                }
        const bad = [...found.keys()].filter((id) => !allow.includes(id));
        for (const id of allow.filter((id) => !found.has(id)))
            console.log(`aviso: ${id} está en AUDIT_ALLOW y ya no sale: quítalo de .ai/project/verify.conf`);
        if (bad.length) {
            console.log("avisos altos sin aceptar: " + bad.map((id) => found.get(id)).join("; "));
            console.log("se arreglan, o se aceptan en AUDIT_ALLOW con una decisión en .ai/DOMAIN.md (.ai/RULES.md §Verificación del stack)");
            process.exit(1);
        }
        console.log(`dependencias: exactas, las del SDK, y ${found.size} aviso(s) alto(s), todos aceptados`);
    ' "$TMPD/audit.json"
}

# Los tests y su baseline: el conteo sale de la línea «Tests: … N passed» de Jest. Sin archivos de test, cuenta 0. Su
# salida va entera al log del gate.
# shellcheck disable=SC2329  # se invoca a través de run()
tests_gate() {
    [ -z "$RELATED" ] || { related_gate; return; }
    npx --no-install jest --ci --passWithNoTests > "$TMPD/jest.log" 2>&1
    rc=$?
    cat "$TMPD/jest.log"
    [ "$rc" -eq 0 ] || return 1
    count=$(grep -E '^Tests:' "$TMPD/jest.log" | grep -oE '[0-9]+ passed' | grep -oE '[0-9]+' | head -n 1)
    if [ -z "$count" ]; then
        grep -q 'No tests found' "$TMPD/jest.log" || { echo 'no pude leer el conteo de tests de la salida de Jest'; return 1; }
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
        npx --no-install jest --ci --passWithNoTests --findRelatedTests "$@" || rc=1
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
        npx --no-install jest --ci --passWithNoTests --runTestsByPath "$@" || rc=1
    fi
    return "$rc"
}

# El JS de Android y el de iOS, exportados a la vez (uno tras otro tardan el doble), y el tamaño de cada bundle de
# Hermes frente a BUNDLE_MAX_KB. No necesita un Mac: el build nativo es de EAS (.ai/rules/plataforma.md §Entrega).
# shellcheck disable=SC2329  # se invoca a través de run()
build_gate() {
    for p in android ios; do
        npx --no-install expo export --platform "$p" --output-dir "$TMPD/dist-$p" > "$TMPD/export-$p.log" 2>&1 &
    done
    wait
    bad=0
    for p in android ios; do
        b=$(find "$TMPD/dist-$p" -name '*.hbc' 2> /dev/null | head -n 1)
        if [ -z "$b" ]; then
            tail -n 20 "$TMPD/export-$p.log"
            echo "build: el export de $p no dejó bundle"
            bad=1
            continue
        fi
        kb=$(( $(wc -c < "$b") / 1024 ))
        if [ "$BUNDLE_MAX_KB" -gt 0 ] && [ "$kb" -gt "$BUNDLE_MAX_KB" ]; then
            echo "build: el bundle de $p pesa $kb KB, más que BUNDLE_MAX_KB ($BUNDLE_MAX_KB)"
            bad=1
        else
            printf 'build: %s, %s KB' "$p" "$kb"
            [ "$BUNDLE_MAX_KB" -gt 0 ] && printf ' (máximo %s)' "$BUNDLE_MAX_KB"
            printf '\n'
        fi
    done
    [ "$bad" -eq 0 ] && echo "build: android e ios exportados"
    return "$bad"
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
run 'config'       config_gate
flush
# Lote 2: «tipos», que escribe los tipos de Uniwind, con la auditoría, que consulta la red y no los lee.
run 'tipos'        types_gate
if [ "$FAST" -eq 0 ]; then
    run 'dependencias'  deps_gate
fi
flush
# Lote 3: el lint y Prettier, tras «tipos» (la configuración de ESLint es del proyecto y puede leer los tipos), con
# los tests.
run 'estilo'       style_gate
if [ "$FAST" -eq 0 ] || [ -n "$RELATED" ]; then
    run 'tests'    tests_gate
fi
flush
# Lote 4: el build, solo. Los tests y el build son lo más lento: sólo en el verify completo.
if [ "$FAST" -eq 0 ]; then
    run 'build'    build_gate
    flush
else
    printf '\n▸ dependencias, tests y build  (omitidos con --fast; el cierre de una fase exige el verify completo)\n'
fi

verify_finish
