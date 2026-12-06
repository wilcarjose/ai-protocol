#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# tests/e2e-nextjs.sh — el stack de Next.js sobre un proyecto de verdad.
#
# ◆ QUÉ HACE
#   1. Crea un proyecto nuevo con create-next-app y le añade los paquetes de
#      .ai/RULES.md §Stack y versiones exactas, en las versiones de abajo.
#   2. Instala el stack con install.sh, rellena la capa del proyecto como
#      tests/run.sh (tests/lib.sh), copia el OpenAPI de ejemplo, la feature que
#      lo usa, una página de inicio con su texto en las traducciones y un
#      test que carga next-intl con la semilla de Vitest
#      (tests/fixtures/nextjs-e2e/), crea la épica de prueba desde el
#      paquete de tareas tests/fixtures/stages/E1.md (make_test_epics), genera
#      el cliente y lo versiona todo en un repo git.
#   3. Comprueba que el guardián pasa con esa épica y que `sh bin/verify.sh`
#      completo, con `next build`, termina en verde.
#   4. Provoca los tres fallos que el stack promete detectar: un import que
#      rompe las capas hace fallar ESLint, un texto escrito en el JSX hace
#      fallar el gate «estilo», y un cambio en el OpenAPI sin regenerar el
#      cliente hace fallar el gate «contrato». Y uno que no tiene que
#      fallar: los tipos de un `next dev` anterior con una ruta que ya no
#      existe no ponen en rojo el gate «tipos».
#   5. Provoca sobre el proyecto cada fallo de la cabecera de
#      bin/check-docs.sh, como tests/run.sh (guardian_cases), y uno a través
#      de `bin/verify.sh --fast`, que tiene que caer en su gate «docs».
#   Con E2E_LIGHTHOUSE=1 corre además Lighthouse CI con los presupuestos de
#   .ai/project/lighthouse.json, como el job «lighthouse» del workflow del
#   stack (necesita Chrome).
#
# ◆ LO QUE CAMBIA DE LO QUE DEJA create-next-app
#   Borra su AGENTS.md, su CLAUDE.md y su eslint.config.mjs antes de instalar,
#   porque el instalador nunca pisa un archivo del proyecto: los dos primeros
#   son los del kit, y el tercero, la semilla que importa eslint.layers.mjs.
#   Un proyecto que ya existe los integra a mano (stacks/nextjs/CHANGELOG.md).
#   Su página de inicio escribe los textos en el JSX, y la regla de los textos
#   la rechaza: la del fixture la sustituye.
#
# ◆ HERRAMIENTAS
#   Node 22 o superior con npm, git y gitleaks; y red, para npm y la auditoría.
#
# ◆ USO
#   sh tests/e2e-nextjs.sh       (E2E_KEEP=1 conserva el proyecto y dice dónde)
#
# ◆ CONTRATO
#   Sale 0 si el guardián y verify.sh pasan y todos los fallos provocados se
#   detectan; != 0 si no. No toca el repo: trabaja en un directorio temporal.
# ─────────────────────────────────────────────────────────────────────────────
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=tests/lib.sh
. "$ROOT/tests/lib.sh"

NEXT_VERSION=16.4.2
DEPS='openapi-fetch@0.17.0 zod@4.6.7 @tanstack/react-query@5.104.1 zustand@5.0.15 next-intl@4.14.9'
# Vitest, en el último parche de su versión mayor, como pide .ai/rules/tests.md §Tests: sus peers opcionales traen
# @vitest/browser-playwright en su última versión, que exige esa misma de vitest, y con un parche fijo npm 10 revienta
# («reading 'edgesOut'») el día que sale el siguiente. «npm view» da una línea «vitest@X 'X'» por versión, o sólo «X».
VITEST=$(npm view 'vitest@5' version 2> /dev/null | tail -n 1 | sed "s/.*'\(.*\)'.*/\1/")
DEV_DEPS="@types/node@22 openapi-typescript@7.13.0 eslint-plugin-boundaries@7.2.0 eslint-import-resolver-typescript@4.4.5 vitest@${VITEST:-5} @playwright/test@1.63.0"
LHCI_VERSION=0.15.1

WORK=$(mktemp -d)
if [ "${E2E_KEEP:-0}" = 1 ]; then trap 'echo "proyecto: $WORK/demo"' EXIT; else trap 'rm -rf "$WORK"' EXIT; fi
APP=$WORK/demo
FAIL=0
SIBLING=backend
export NEXT_TELEMETRY_DISABLED=1

ok()   { printf '  ✓ %s\n' "$1"; }
fail() { printf '  ✗ %s\n' "$1"; FAIL=1; }
step() { printf '\n◆ %s\n' "$1"; }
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
# vendor/ ni node_modules/, que ignora.
fresh() { g checkout -q -- . && g clean -qfd && printf '%s' "$APP"; }

step "proyecto nuevo (create-next-app@$NEXT_VERSION)"
# shellcheck disable=SC2086  # las listas de paquetes se parten a propósito
if ! quiet "$WORK/create.log" npx --yes "create-next-app@$NEXT_VERSION" "$APP" --ts --eslint --app --src-dir \
        --no-tailwind --no-react-compiler --import-alias '@/*' --use-npm --yes --disable-git --skip-install \
   || ! rm -f "$APP/AGENTS.md" "$APP/CLAUDE.md" "$APP/eslint.config.mjs" \
   || ! (cd "$APP" && npm pkg set engines.node=22.x \
        && quiet "$WORK/deps.log" npm install --save-exact --no-audit --no-fund $DEPS \
        && quiet "$WORK/dev-deps.log" npm install --save-dev --save-exact --no-audit --no-fund $DEV_DEPS); then
    fail 'no pude crear el proyecto'
    exit 1
fi
ok "Next $NEXT_VERSION con los paquetes del stack"

step 'install.sh --stack nextjs'
quiet "$WORK/install.log" sh "$ROOT/install.sh" --stack nextjs --target "$APP" || { fail 'install.sh no termina en 0'; exit 1; }
cp -R "$ROOT/tests/fixtures/nextjs-e2e/." "$APP/"
(
    cd "$APP" || exit 1
    fill_stack .ai/RULES.md .ai/project/DECISIONS.md package.json
    find . -path ./node_modules -prune -o -type f -name '*.md' -exec grep -lF '{{RELLENAR' {} + \
        | while read -r f; do fill_markers "$f" "$SIBLING"; done
    make_test_epics
    quiet "$WORK/contract.log" sh bin/contract.sh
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

step 'bin/verify.sh completo'
if (cd "$APP" && sh bin/verify.sh > "$WORK/verify.log" 2>&1); then
    grep -E '^▸|✓$|✗$' "$WORK/verify.log" | paste - - | sed 's/^/  /'
    ok 'verify.sh en verde, con next build'
else
    sed 's/^/      /' "$WORK/verify.log"
    fail 'verify.sh no está en verde sobre un proyecto nuevo'
fi
# Un verify deja sus logs dentro de .git (verify-logs/, verify-green): el árbol sigue limpio para la firma.
if [ -z "$(g status --porcelain)" ]; then ok 'verify.sh no deja nada en git status (sus logs y su sello van dentro de .git)'
else g status --porcelain | sed 's/^/      /'; fail 'verify.sh ensucia git status'; fi

if [ "${E2E_LIGHTHOUSE:-0}" = 1 ]; then
    step "Lighthouse CI (@lhci/cli@$LHCI_VERSION)"
    if (cd "$APP" && quiet "$WORK/lhci.log" npx --yes "@lhci/cli@$LHCI_VERSION" autorun --config=.ai/project/lighthouse.json); then
        ok 'los presupuestos de .ai/project/lighthouse.json se cumplen'
    else
        fail 'Lighthouse CI no pasa con los presupuestos de la semilla'
    fi
fi

step 'fallos provocados'
# Una feature que importa de otra: la regla de capas.
mkdir -p "$APP/src/features/other"
printf 'import { getDemo } from "@/features/demos";\n\nexport const other = getDemo;\n' > "$APP/src/features/other/index.ts"
if (cd "$APP" && npx eslint src/features > "$WORK/layers.log" 2>&1); then
    fail 'capas: ESLint acepta que una feature importe de otra'
elif grep -q 'boundaries/dependencies' "$WORK/layers.log"; then
    ok 'capas: una feature que importa de otra hace fallar ESLint (boundaries/dependencies)'
else
    sed 's/^/      /' "$WORK/layers.log"
    fail 'capas: ESLint falla, pero no por la regla de capas'
fi
rm -rf "$APP/src/features/other"

# Un texto escrito a mano en el JSX: la regla de los textos de eslint.layers.mjs, en el gate «estilo».
printf 'export function Greeting() {\n  return <p>Hello</p>;\n}\n' > "$APP/src/app/Greeting.tsx"
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/texts-gate.log" 2>&1)
if gate_fails "$WORK/texts-gate.log" estilo && grep -q 'react/jsx-no-literals' "$WORK/texts-gate.log"; then
    ok 'textos: un texto escrito en el JSX hace fallar el gate «estilo» (react/jsx-no-literals)'
else
    sed 's/^/      /' "$WORK/texts-gate.log"
    fail 'textos: el gate «estilo» no detecta un texto escrito en el JSX'
fi
rm -f "$APP/src/app/Greeting.tsx"

# La lista negra y la paleta de eslint.layers.mjs, en el gate «estilo». style_case <qué> <ruta> <regla> <contenido>: el
# archivo con ese contenido hace fallar «estilo» por esa regla; style_green <qué> <ruta> <contenido>: no lo hace.
style_case() {
    mkdir -p "$(dirname "$APP/$2")"
    printf '%s\n' "$4" > "$APP/$2"
    (cd "$APP" && sh bin/verify.sh --fast > "$WORK/style-gate.log" 2>&1)
    if gate_fails "$WORK/style-gate.log" estilo && grep -q "$3" "$WORK/style-gate.log"; then ok "estilo: $1 ($3)"
    else sed 's/^/      /' "$WORK/style-gate.log"; fail "estilo: el gate no detecta $1"; fi
    rm -f "$APP/$2"
}
style_green() {
    mkdir -p "$(dirname "$APP/$2")"
    printf '%s\n' "$3" > "$APP/$2"
    (cd "$APP" && sh bin/verify.sh --fast > "$WORK/style-gate.log" 2>&1)
    if ! gate_fails "$WORK/style-gate.log" estilo; then ok "estilo: $1"
    else sed 's/^/      /' "$WORK/style-gate.log"; fail "estilo: el gate falla con $1"; fi
    rm -f "$APP/$2"
}
style_case 'un fetch en una feature' src/features/other/index.ts no-restricted-globals 'export const load = () => fetch("/x");'
style_case 'un localStorage dentro de src/shared/api/' src/shared/api/store.ts no-restricted-globals 'export const read = () => localStorage.getItem("a");'
style_green 'un fetch dentro de src/shared/api/ deja el gate en verde' src/shared/api/raw.ts 'export const raw = () => fetch("/x");'
style_case 'un console.log' src/shared/log.ts no-console 'export const log = () => console.log(1);'
style_case 'window.sessionStorage' src/shared/session.ts no-restricted-properties 'export const s = () => window.sessionStorage.getItem("a");'
style_case 'un color de la paleta entre otras clases de un className' src/app/Box.tsx no-restricted-syntax \
    'export function Box() { return <div className="flex p-2 text-red-500" />; }'
# shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
style_case 'un color de la paleta, con opacidad, en una plantilla' src/app/Box.tsx no-restricted-syntax \
    'export function Box({ x }: { x: string }) { return <div className={`flex ${x} bg-black/50`} />; }'
style_case 'un color de la paleta en cn()' src/app/Box.tsx no-restricted-syntax \
    'const cn = (...a: string[]) => a.join(" ");
export function Box() { return <div className={cn("p-2", "text-white")} />; }'
style_case 'un valor de color en className' src/app/Box.tsx no-restricted-syntax 'export function Box() { return <div className="p-2 bg-[#fff]" />; }'
style_green 'un color de la paleta en src/shared/ui/ (la salida de shadcn) deja el gate en verde' src/shared/ui/Raw.tsx \
    'export function Raw() { return <div className="text-white" />; }'
style_case 'un <img> sin alt' src/app/Pic.tsx jsx-a11y/alt-text 'export function Pic() { return <img src="/a.png" />; }'

# Anular una regla en eslint.config.mjs, que es del proyecto: el gate «capas».
edit "$APP/eslint.config.mjs" 's#^  \.\.\.layers,#  ...layers,\n  { rules: { "no-restricted-syntax": "off" } },#'
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/layers-gate.log" 2>&1)
if gate_fails "$WORK/layers-gate.log" capas && grep -q 'no-restricted-syntax' "$WORK/layers-gate.log"; then
    ok 'capas: anular una regla de eslint.layers.mjs en eslint.config.mjs hace fallar el gate «capas»'
else
    sed 's/^/      /' "$WORK/layers-gate.log"
    fail 'capas: el gate «capas» no detecta una regla anulada'
fi
g checkout -q -- eslint.config.mjs

# Una clave repetida en un catálogo de traducciones: el gate «claves» (JSON.parse se quedaría con la última).
mkdir -p "$APP/src/shared/i18n/messages"
printf '{\n  "errors": { "quota": "a", "quota": "b" }\n}\n' > "$APP/src/shared/i18n/messages/es.json"
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/keys-gate.log" 2>&1)
if gate_fails "$WORK/keys-gate.log" claves && grep -q 'clave repetida «quota»' "$WORK/keys-gate.log"; then
    ok 'claves: una clave repetida en un catálogo hace fallar el gate «claves»'
else
    sed 's/^/      /' "$WORK/keys-gate.log"
    fail 'claves: el gate «claves» no detecta una clave repetida'
fi
rm -rf "$APP/src/shared/i18n/messages"

# Una ruta nueva en el OpenAPI, sin regenerar el cliente: el gate «contrato».
edit "$APP/docs/contract/openapi.json" 's#"/demos/{id}": {#"/demos": { "get": { "responses": { "204": { "description": "Empty" } } } },\n    "/demos/{id}": {#'
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/contract-gate.log" 2>&1)
if gate_fails "$WORK/contract-gate.log" contrato; then
    ok 'contrato: un cambio en el OpenAPI sin regenerar el cliente hace fallar el gate «contrato»'
else
    sed 's/^/      /' "$WORK/contract-gate.log"
    fail 'contrato: el gate «contrato» no detecta el OpenAPI cambiado'
fi
g checkout -q -- docs/contract/openapi.json

# Los tipos que dejó un `next dev` anterior, con una ruta que ya no existe: «tipos» los borra, como en la CI.
mkdir -p "$APP/.next/dev/types"
printf 'import type * as P from "../../../src/app/[locale]/page.js";\nexport type Page = typeof P;\n' > "$APP/.next/dev/types/validator.ts"
# .next/ no es código para el sello (está ignorado): sin borrarlo, este --fast reutilizaría el verde y no correría «tipos».
rm -f "$(g rev-parse --absolute-git-dir)/verify-green"
(cd "$APP" && sh bin/verify.sh --fast > "$WORK/dev-types.log" 2>&1)
# shellcheck disable=SC2016  # las comillas invertidas del mensaje son literales
if grep -q "^▸ tipos" "$WORK/dev-types.log" && ! gate_fails "$WORK/dev-types.log" tipos && [ ! -e "$APP/.next/dev/types" ]; then
    ok 'tipos: los de un `next dev` anterior con una ruta que ya no existe no lo ponen en rojo'
else
    sed 's/^/      /' "$WORK/dev-types.log"
    fail 'tipos: un .next/dev/types antiguo pone en rojo el gate «tipos»'
fi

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
if [ "$FAIL" -eq 0 ]; then echo '✓ tests/e2e-nextjs.sh: todo en verde'; else echo '✗ tests/e2e-nextjs.sh: hay fallos'; fi
exit "$FAIL"
