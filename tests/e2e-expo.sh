#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# tests/e2e-expo.sh — el stack de Expo sobre un proyecto de verdad.
#
# ◆ QUÉ HACE
#   1. Crea un proyecto nuevo con create-expo-app, le quita lo que choca con el
#      kit, le añade los paquetes de .ai/RULES.md §Stack (los de
#      tests/fixtures/expo/package.json) y fija todas las versiones.
#   2. Instala el stack con install.sh, rellena la capa del proyecto como
#      tests/run.sh (tests/lib.sh), copia la feature de ejemplo, que usa el
#      cliente, una pantalla con su texto en las traducciones y un test
#      (tests/fixtures/expo-e2e/), crea la épica de prueba desde el paquete
#      de tareas tests/fixtures/stages/E1.md (make_test_epics), genera los
#      tipos del cliente y lo versiona todo en un repo git.
#   3. Comprueba que el guardián pasa con esa épica y que `sh bin/verify.sh`
#      completo, con el export de las dos plataformas, termina en verde. Lo
#      corre dos veces, en frío y con la caché de Metro, y dice cuánto tarda.
#   4. Provoca un fallo de cada gate del stack: capas, un texto en el JSX, un
#      color de la paleta en className, un color en un StyleSheet, un
#      Pressable sin rol, el OpenAPI sin regenerar, `web` en platforms, un
#      rango en package.json y AUDIT_ALLOW vacío. Los dos últimos corren sólo
#      el gate «dependencias» (el verify completo exporta dos plataformas).
#   5. Provoca sobre el proyecto cada fallo de la cabecera de
#      bin/check-docs.sh, como tests/run.sh (guardian_cases), y uno a través
#      de `bin/verify.sh --fast`, que tiene que caer en su gate «docs».
#
# ◆ LO QUE CAMBIA DE LO QUE DEJA create-expo-app
#   Borra AGENTS.md, .claude/, .git, .vscode/, scripts/, src/components,
#   src/hooks, src/constants, src/global.css (el instalador no pisa una
#   semilla) y src/app/*, que escribe textos en el JSX. Quita react-dom,
#   react-native-web, el script `web` y @expo/ui, y de app.json, `web`; pone
#   `platforms` y `runtimeVersion` (docs/plan-1e.md §Registro).
#
# ◆ HERRAMIENTAS
#   Node 22 o superior con npm, git y gitleaks; y red, para npm y la auditoría.
#
# ◆ USO
#   sh tests/e2e-expo.sh       (E2E_KEEP=1 conserva el proyecto y dice dónde)
#
# ◆ CONTRATO
#   Sale 0 si el guardián y verify.sh pasan y todos los fallos provocados se
#   detectan; != 0 si no. No toca el repo: trabaja en un directorio temporal.
# ─────────────────────────────────────────────────────────────────────────────
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=tests/lib.sh
. "$ROOT/tests/lib.sh"

EXPO_APP_VERSION=5.0.0
# El aviso de zod que cae en el gate «dependencias»: afecta a zod < 4.6.6, y por eso tests/fixtures/expo/package.json
# fija 4.6.5 (con una versión parcheada el gate no tendría nada que aceptar). Los tres restantes son avisos altos
# transitivos del árbol de Expo (domutils y plist) que npm audit --omit=dev reporta hoy. El verify de la semilla lo deja vacío.
AUDIT_ID='GHSA-mrhx-c7xc-m3w5 GHSA-42h4-gpjh-8xhf GHSA-67qx-9g9r-35qr GHSA-rwwr-mcmf-whxp'

WORK=$(mktemp -d)
if [ "${E2E_KEEP:-0}" = 1 ]; then trap 'echo "proyecto: $WORK/demo"' EXIT; else trap 'rm -rf "$WORK"' EXIT; fi
APP=$WORK/demo
FAIL=0
T0=$(date +%s)
SIBLING=backend
export EXPO_NO_TELEMETRY=1 CI=1

ok()   { printf '  ✓ %s\n' "$1"; }
fail() { printf '  ✗ %s\n' "$1"; FAIL=1; }
step() { printf '\n◆ %s  [+%s s]\n' "$1" "$(($(date +%s) - T0))"; }
# quiet <log> <comando…>: el comando con su salida en un log, que se enseña si falla.
quiet() {
    log=$1
    shift
    "$@" > "$log" 2>&1 && return 0
    tail -n 40 "$log" | sed 's/^/      /'
    return 1
}
# g <args de git>: git en el proyecto, sin depender de la configuración de quien lo ejecuta.
g() { git -C "$APP" -c user.name=kit -c user.email=kit@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
# fresh <caso>: el proyecto, de vuelta al commit inicial para provocar ese caso (guardian_cases). git no toca
# node_modules/, que ignora.
fresh() { g checkout -q -- . && g clean -qfd && printf '%s' "$APP"; }
# secs: segundos desde el arranque, para medir el verify.
secs() { date +%s; }
# expect_gate <caso> <gate> <texto> <mensaje>: bin/verify.sh --fast tiene que caer en ese gate con ese texto; luego
# el proyecto vuelve al commit inicial.
expect_gate() {
    (cd "$APP" && sh bin/verify.sh --fast > "$WORK/case.log" 2>&1)
    if gate_fails "$WORK/case.log" "$2" && grep -qF -- "$3" "$WORK/case.log"; then
        ok "$1"
    else
        sed 's/^/      /' "$WORK/case.log"
        fail "$4"
    fi
    fresh 0 > /dev/null
}
# deps_case <caso> <texto> <mensaje>: sólo el gate «dependencias» de bin/verify.sh (la función, extraída tal cual);
# tiene que fallar con ese texto.
deps_case() {
    sed -n '/^deps_gate() {/,/^}/p' "$APP/bin/verify.sh" > "$WORK/deps-gate.sh"
    # shellcheck disable=SC1091,SC2034  # verify.conf y la función son del proyecto; TMPD lo lee deps_gate
    if (cd "$APP" && set -a && . ./.ai/project/verify.conf && set +a \
            && TMPD=$WORK && . "$WORK/deps-gate.sh" && deps_gate) > "$WORK/case.log" 2>&1; then
        fail "$3"
    elif grep -qF -- "$2" "$WORK/case.log"; then
        ok "$1"
    else
        sed 's/^/      /' "$WORK/case.log"
        fail "$3"
    fi
    fresh 0 > /dev/null
}

step "proyecto nuevo (create-expo-app@$EXPO_APP_VERSION)"
# shellcheck disable=SC2016,SC2046  # los ${…} y las comillas invertidas son de JavaScript; un paquete por palabra
if ! quiet "$WORK/create.log" npx --yes "create-expo-app@$EXPO_APP_VERSION" "$APP" --yes --no-install \
   || ! (
        cd "$APP" || exit 1
        rm -rf AGENTS.md .claude .git .vscode scripts src/components src/hooks src/constants src/global.css src/app
        # Los paquetes del stack que el proyecto aún no tiene, con la versión de tests/fixtures/expo/package.json.
        node -e '
            const fs = require("fs");
            const p = JSON.parse(fs.readFileSync("package.json", "utf8"));
            const want = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
            for (const k of ["react-dom", "react-native-web", "@expo/ui"]) delete p.dependencies[k];
            delete p.scripts.web;
            p.engines = { node: "22.x" };
            p.overrides = { "react-dom": "$react", "openapi-typescript": { typescript: "$typescript" } };
            fs.writeFileSync("package.json", JSON.stringify(p, null, 2) + "\n");
            const have = { ...p.dependencies, ...p.devDependencies };
            const add = (k) => Object.entries(want[k]).filter(([n]) => !(n in have)).map(([n, v]) => `${n}@${v}`);
            fs.writeFileSync("deps.txt", add("dependencies").join(" "));
            fs.writeFileSync("dev-deps.txt", add("devDependencies").join(" "));
            const a = JSON.parse(fs.readFileSync("app.json", "utf8"));
            delete a.expo.web;
            a.expo.platforms = ["ios", "android"];
            a.expo.runtimeVersion = { policy: "fingerprint" };
            a.expo.experiments = { ...a.expo.experiments, typedRoutes: true };
            fs.writeFileSync("app.json", JSON.stringify(a, null, 2) + "\n");
        ' "$ROOT/tests/fixtures/expo/package.json" \
        && quiet "$WORK/install.log" npm install --no-audit --no-fund \
        && quiet "$WORK/deps.log" npm install --save-exact --no-audit --no-fund $(cat deps.txt) \
        && quiet "$WORK/dev-deps.log" npm install --save-dev --save-exact --no-audit --no-fund $(cat dev-deps.txt) \
        && rm deps.txt dev-deps.txt \
        && node -e '
            // npx expo install escribe «~»: se fija la versión instalada de cada paquete.
            const fs = require("fs");
            const p = JSON.parse(fs.readFileSync("package.json", "utf8"));
            for (const k of ["dependencies", "devDependencies"])
                for (const n of Object.keys(p[k] ?? {}))
                    p[k][n] = JSON.parse(fs.readFileSync(`node_modules/${n}/package.json`, "utf8")).version;
            fs.writeFileSync("package.json", JSON.stringify(p, null, 2) + "\n");
        ' \
        && quiet "$WORK/pin.log" npm install --no-audit --no-fund
    ); then
    fail 'no pude crear el proyecto'
    exit 1
fi
ok 'SDK de Expo con los paquetes del stack, en versiones exactas'

step 'install.sh --stack expo'
quiet "$WORK/install.log" sh "$ROOT/install.sh" --stack expo --target "$APP" || { fail 'install.sh no termina en 0'; exit 1; }
cp -R "$ROOT/tests/fixtures/expo-e2e/." "$APP/"
(
    cd "$APP" || exit 1
    fill_stack .ai/RULES.md .ai/project/DECISIONS.md package.json
    find . -path ./node_modules -prune -o -type f -name '*.md' -exec grep -lF '{{RELLENAR' {} + \
        | while read -r f; do fill_markers "$f" "$SIBLING"; done
    edit .ai/project/verify.conf "s/^AUDIT_ALLOW=.*/AUDIT_ALLOW='$AUDIT_ID'/"
    make_test_epics
    quiet "$WORK/contract.log" sh bin/contract.sh
    # Prettier da el formato de lo que escribe el fixture; la semilla del cliente ya lo trae.
    quiet "$WORK/prettier.log" npx --no-install prettier --write src tests
) || { fail 'no pude preparar la instalación'; exit 1; }
if ! quiet "$WORK/git.log" git init -q -b main "$APP" || ! g add -A \
   || ! quiet "$WORK/commit.log" g commit -q -m 'chore: demo project'; then
    fail 'no pude versionar el proyecto'
    exit 1
fi
ok 'stack instalado, capa del proyecto rellena, épica de prueba y cliente generado del OpenAPI de ejemplo'

step 'el guardián, con la épica de prueba'
if (cd "$APP" && sh bin/check-docs.sh --strict --all > "$WORK/guardian.log" 2>&1); then
    ok 'bin/check-docs.sh --strict pasa con 01-demo y con 02-paquete, la épica desde el paquete E1'
else
    sed 's/^/      /' "$WORK/guardian.log"
    fail 'el guardián no pasa con la épica de prueba'
fi

step 'bin/verify.sh completo, en frío y con la caché de Metro'
for pass in frío caché; do
    t0=$(secs)
    if (cd "$APP" && sh bin/verify.sh > "$WORK/verify.log" 2>&1); then
        grep -E '^▸|✓$|✗$' "$WORK/verify.log" | paste - - | sed 's/^/  /'
        ok "verify.sh en verde ($pass): $(( $(secs) - t0 )) s"
    else
        sed 's/^/      /' "$WORK/verify.log"
        fail "verify.sh no está en verde sobre un proyecto nuevo ($pass)"
        break
    fi
done

# Un verify deja sus logs dentro de .git (verify-logs/, verify-green): el árbol sigue limpio para la firma.
if [ -z "$(g status --porcelain)" ]; then ok 'verify.sh no deja nada en git status (sus logs y su sello van dentro de .git)'
else g status --porcelain | sed 's/^/      /'; fail 'verify.sh ensucia git status'; fi

step 'fallos provocados'
# Los tipos de las rutas (#315): sin .expo/types, el gate «tipos» los genera antes del tsc, sin esperar al build. Una ruta
# nueva tiene que salir en router.d.ts tras un --fast.
rm -rf "$APP/.expo/types"
printf 'export default function Nueva() {\n  return null;\n}\n' > "$APP/src/app/nueva-ruta.tsx"
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/routes.log" 2>&1)
if grep -qF '/nueva-ruta' "$APP/.expo/types/router.d.ts" 2> /dev/null; then
    ok 'tipos: verify.sh --fast genera .expo/types/router.d.ts con la ruta nueva, sin pasar por el build'
else
    tail -n 30 "$WORK/routes.log" | sed 's/^/      /'
    fail 'tipos: verify.sh --fast no genera los tipos de las rutas antes del tsc'
fi
fresh 0 > /dev/null

# Una feature que importa de otra: la regla de capas.
mkdir -p "$APP/src/features/other"
printf 'import { getDemo } from "@/features/demo";\n\nexport const other = getDemo;\n' > "$APP/src/features/other/index.ts"
expect_gate 'capas: una feature que importa de otra hace fallar el gate «estilo» (boundaries/dependencies)' estilo \
    'boundaries/dependencies' 'capas: ESLint no detecta una feature que importa de otra'

# Un texto escrito a mano en el JSX.
printf 'import { Text } from "react-native";\n\nexport function Greeting() {\n  return <Text>Hello</Text>;\n}\n' > "$APP/src/app/Greeting.tsx"
expect_gate 'textos: un texto escrito en el JSX hace fallar el gate «estilo» (react/jsx-no-literals)' estilo \
    'react/jsx-no-literals' 'textos: el gate «estilo» no detecta un texto escrito en el JSX'

# Un color de la paleta en className.
printf 'import { View } from "react-native";\n\nexport function Box() {\n  return <View className="bg-red-500" />;\n}\n' > "$APP/src/app/Box.tsx"
expect_gate 'colores: un color de la paleta en className hace fallar el gate «estilo» (no-restricted-classes)' estilo \
    'better-tailwindcss/no-restricted-classes' 'colores: el gate «estilo» no detecta un color de la paleta en className'

# Un color en un StyleSheet.
printf 'import { StyleSheet, View } from "react-native";\n\nexport function Box() {\n  return <View style={styles.box} />;\n}\n\nconst styles = StyleSheet.create({ box: { backgroundColor: "#ff0000" } });\n' > "$APP/src/app/Box.tsx"
expect_gate 'colores: un color en un StyleSheet hace fallar el gate «estilo» (react-native/no-color-literals)' estilo \
    'react-native/no-color-literals' 'colores: el gate «estilo» no detecta un color en un StyleSheet'

# Un Pressable sin rol.
printf 'import { Pressable, View } from "react-native";\n\nexport function Tap() {\n  return (\n    <Pressable>\n      <View />\n    </Pressable>\n  );\n}\n' > "$APP/src/app/Tap.tsx"
expect_gate 'accesibilidad: un Pressable sin rol hace fallar el gate «estilo» (no-restricted-syntax)' estilo \
    'no-restricted-syntax' 'accesibilidad: el gate «estilo» no detecta un Pressable sin rol'

# Una ruta nueva en el OpenAPI, sin regenerar el cliente: el gate «contrato».
edit "$APP/docs/contract/openapi.json" 's#"/demos/{id}": {#"/demos": { "get": { "responses": { "204": { "description": "Empty" } } } },\n    "/demos/{id}": {#'
expect_gate 'contrato: un cambio en el OpenAPI sin regenerar el cliente hace fallar el gate «contrato»' contrato \
    'no es lo que sale de' 'contrato: el gate «contrato» no detecta el OpenAPI cambiado'

# `web` en platforms: el gate «config».
edit "$APP/app.json" 's/"platforms": \[/"platforms": [\n      "web",/'
# shellcheck disable=SC2016  # las comillas invertidas del mensaje son literales
expect_gate 'config: `web` en platforms hace fallar el gate «config»' config \
    'sin web' 'config: el gate «config» no detecta web en platforms'

# Un rango en package.json: el gate «dependencias».
edit "$APP/package.json" 's/"zod": "\([0-9]\)/"zod": "^\1/'
deps_case 'dependencias: un rango en package.json hace fallar el gate «dependencias»' \
    'versiones con rango en package.json: zod@^' 'dependencias: el gate no detecta un rango en package.json'

# AUDIT_ALLOW vacío: el aviso de zod deja de estar aceptado.
edit "$APP/.ai/project/verify.conf" "s/^AUDIT_ALLOW=.*/AUDIT_ALLOW=''/"
deps_case 'dependencias: con AUDIT_ALLOW vacío, el aviso alto de zod hace fallar el gate «dependencias»' \
    'avisos altos sin aceptar' 'dependencias: el gate acepta un aviso alto con AUDIT_ALLOW vacío'

step 'fallos del guardián, sobre el proyecto'
guardian_cases "$APP"
# Y uno a través de verify.sh: el guardián es su gate «docs», y su fallo deja el verify en rojo.
d=$(fresh 0) && (cd "$d" && estropea 0)
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/docs-gate.log" 2>&1)
rc=$?
if [ "$rc" -ne 0 ] && gate_fails "$WORK/docs-gate.log" docs; then
    ok 'verify.sh: un {{RELLENAR}} sin completar hace fallar el gate «docs» y el verify'
else
    sed 's/^/      /' "$WORK/docs-gate.log"
    fail 'verify.sh: el gate «docs» no detecta el fallo del guardián'
fi
# Y su cola dice qué gate falló: «Gates en rojo» repite los gates rojos al final, tras el último gate.
if sed -n '/^Gates en rojo:$/,$p' "$WORK/docs-gate.log" | grep -qx '▸ docs'; then
    ok 'verify.sh: el resumen «Gates en rojo» del final nombra el gate «docs»'
else
    sed 's/^/      /' "$WORK/docs-gate.log"
    fail 'verify.sh: la cola de un verify rojo no nombra el gate que falló'
fi
fresh 0 > /dev/null

printf '\n'
if [ "$FAIL" -eq 0 ]; then echo '✓ tests/e2e-expo.sh: todo en verde'; else echo '✗ tests/e2e-expo.sh: hay fallos'; fi
exit "$FAIL"
