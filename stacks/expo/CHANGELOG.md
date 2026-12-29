# Changelog — expo

El stack Expo: lo que añade al núcleo. Versiones con [SemVer](https://semver.org/lang/es/) y etiqueta
`expo-vX.Y.Z` (README.md §Versiones y etiquetas). Lo más reciente, arriba.

## [2.5.0] — 2026-12-29

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.ai/rules/tests.md` (`§2 En el dispositivo`): añade comprobaciones previas de `/test-epic` en local — verificar si la épica usa módulos nativos/plugins incompatibles con Expo Go para pedir `development build`, checklist de red local con la API (misma Wi-Fi, IP de LAN real frente a Docker/Tailscale, cortafuegos como `ufw` o `adb reverse`, y prefijo de ruta en `EXPO_PUBLIC_API_URL`, p. ej. `/api`) y marcar TalkBack/VoiceOver como `(opcional — Omitir)` desde el inicio.

## [2.4.0] — 2026-12-22

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Cambiado

- `bin/verify.sh` (`related_gate`): con `--related <rev>`, cuando cambia `bin/<script>.*` y existe `tests/bin/<script>.test.*`, ejecuta también esos tests con `jest --runTestsByPath` aunque no cambie ningún archivo JS/TS (#388).

## [2.3.0] — 2026-12-19

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.ai/rules/tests.md` (§1 Tests): todo diálogo o portal cuyo contenido lea un contexto de la app se prueba montado bajo el layout raíz real (`renderRouter`), no sólo con un `PortalHost` dentro del wrapper del test (#373).

## [2.2.0] — 2026-12-18

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.claude/settings.json`: permiso `Bash(sh bin/resume-state.sh*)` y hook `Stop` (`bin/hooks/on-quota-stop.sh`) para pausa/reanudación por cuota con `/pause` y `/continue` (núcleo 3.3.0).

## [2.1.0] — 2026-12-13

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.agents/rules/{arquitectura,contrato,plataforma,tests}.md`: puentes de reglas por ruta (`trigger: glob`) equivalentes a `.claude/rules/` para Google Antigravity, sin coste de arranque.

## [2.0.0] — 2026-12-07

**Cambio rompedor:** requiere el núcleo `>=3.0.0 <4.0.0` (retirada de `ESPERA_EVIDENCIA` y de las casillas `[humano]`/`[entorno]`
de fase; `core/CHANGELOG.md` 3.0.0 trae la receta de migración). `.ai/templates/phase.template.md` ya no ofrece `[humano]` ni
`[entorno]`; la prueba a mano va a `/test-epic <NN-slug>`.
`.ai/rules/tests.md` §2: lo que Jest no ve en un teléfono o emulador deja de ser casilla `[humano]` de la fase y pasa a `/test-epic`.

## [1.20.1] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`.

### Corregido

- `bin/verify.sh` §tipos: antes del `tsc` genera los tipos de las rutas (`.expo/types/router.d.ts`) con el `regenerateDeclarations` de Expo Router, sin hacer el `expo export`. Antes, una ruta nueva daba «Argument of type '"/x"' is not assignable…» en local hasta que el gate «build» (que corre después) regeneraba el archivo, y en la CI pasaba (#315). Sólo actúa con `experiments.typedRoutes`; busca `@expo/config` y `@expo/router-server` también bajo `expo`, `expo-router` y `@expo/cli` (npm los anida) y, si no los halla, lo dice en lugar de callar. `expo customize tsconfig.json` no lo genera en el SDK 58.

## [1.20.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `verify.conf`: `EPIC_RELAY_CONTEXT` y `EPIC_RELAY_TOOLS` piden un checkpoint (push)
y `/run-epic` sigue, en lugar de relevar la sesión (núcleo 2.61.0).

## [1.19.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `bin/verify.sh --related <rev>`.

### Añadido

- `bin/verify.sh --related <rev>`: además de los gates baratos, corre `jest --findRelatedTests` sobre los archivos de código cambiados desde `<rev>` (`git diff --diff-filter=ACMR <rev>..HEAD`); sin ellos, «nada que probar». Implica `--fast`, no toca `MIN_TESTS` y un `<rev>` que no existe sale 2.


## [1.18.0] — 2026-12-06

Compatible con el núcleo `>=2.58.0 <3.0.0`. Las trampas de RN Reusables, TanStack Query, Expo Router y Jest que encontró `base-app`, una sección «Al planificar» y el permiso para sincronizar el lock.

### Añadido

- `.ai/rules/arquitectura.md §6 Al planificar` (nueva): el scroll es de la pantalla, y una sección que era la pantalla entera va en «Modificar» cuando se le añade otra al lado (#323).
- `.ai/rules/arquitectura.md §6 Al planificar`: un parámetro que se valida con Zod lleva en la fase su forma exacta y si acepta mayúsculas (#312).
- `.ai/rules/arquitectura.md §Estilos y tema`: `AlertDialogAction` y `AlertDialogCancel` cierran el diálogo antes de su `onPress`; un diálogo que muestra un fallo o no se cierra mientras envía usa `Button` y lleva su `open` (#326).
- `.ai/rules/arquitectura.md §Estado`: una consulta de datos de la persona lleva `enabled: status === "signedIn"`, porque tras `signOut` una consulta montada se vuelve a pedir con el token muerto (#324).
- `.ai/rules/arquitectura.md §Estado`: un componente que observa la consulta de la pantalla se monta con ella, o recibe el dato como prop: con `staleTime` 0 un observador nuevo la vuelve a pedir (#310).
- `.ai/rules/plataforma.md §Navegación y pantallas`: una hoja que es la única ruta de su carpeta se ve como tarjeta si se abre de entrada (#314).
- `.ai/rules/tests.md §Tests`: una petición simulada colgada se resuelve al final del test y el `QueryClient` se vacía, o Jest no sale (#307).
- `.ai/rules/tests.md §Tests`: el estado de un módulo simulado va en la fábrica de `jest.mock` y se alcanza con `jest.requireMock` (#306).
- `.ai/RULES.md §Principios rectores` (10) y `.ai/rules/tests.md §Tests`: Jest corre como iOS, así que lo que se prueba en los dos sistemas lee `Platform.OS` (#305).
- `.claude/settings.json`: permite `npm i --package-lock-only --ignore-scripts` (sólo reescribe `package-lock.json`; el `deny` de `npm install*` anularía la forma larga), y `.ai/RULES.md §Stack y versiones exactas` dice cuándo usarlo tras `npx expo install --fix` (#302).

## [1.17.0] — 2026-12-02

Compatible con el núcleo `>=2.58.0 <3.0.0` (trae la skill `/run-epic` y su contrato).

### Añadido

- `.ai/RULES.md §Ámbitos de commit`: `epic-<NN>` (arranque y reanudación de una épica `/run-epic`).
- `.ai/templates/epic-plan.template.md`: el campo opcional `> **Ejecución:** run-epic`.

## [1.16.0] — 2026-12-02

Compatible con el núcleo `>=2.57.0 <3.0.0` (trae `bin/perf-log.sh` y el hook `subagent-stop.sh`).

### Añadido

- `.claude/settings.json`: `allow` de `git push origin epic/*`, `git push -u origin epic/*` y `sh bin/perf-log.sh*`; hooks `SubagentStop` y `PostToolUseFailure`. Los `deny` no cambian.
- `.ai/project/verify.conf` (semilla): `EPIC_MAX_PHASES`, `EPIC_RELAY_CONTEXT`, `EPIC_RELAY_TOOLS`, `EPIC_REVIEW_MAX_FILES`, `EPIC_MAX_CODE_FILES` y `PERF_LOG`, con sus valores por defecto. Es del proyecto: `--upgrade` no lo toca, y sin las líneas valen esos mismos defaults.

## [1.15.0] — 2026-12-02

Compatible con el núcleo `>=2.56.0 <3.0.0` (trae `bin/review-route.sh` y el agente `medidor`).

### Añadido

- `.claude/settings.json`: `"Bash(sh bin/review-route.sh*)"` en el `allow`, para la segunda pasada de `/review` (núcleo 2.56.0).

### Al actualizar un proyecto

- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/review-route.sh*)"` al `allow`.

## [1.14.0] — 2026-11-30

Compatible con el núcleo `>=2.55.0 <3.0.0` (trae `bin/check-plan.sh`).

### Añadido

- `.claude/rules/{arquitectura,contrato,plataforma,tests}.md`: puentes con `paths:` que hacen que Claude Code lea el tema de `.ai/rules/` al tocar un archivo de su ámbito.

### Corregido

- `src/shared/api/errors.ts`: el esquema del problem+json declara `errors` (`Record<campo, string[]>`) y el 422 `VALIDATION_FAILED` ya no pierde los errores por campo. Test nuevo en `tests/shared/api/request.test.ts`; `.ai/rules/contrato.md §Los errores son datos` dice cómo se leen (`error.problem?.errors`).

### Al actualizar un proyecto

- `errors.ts` es una semilla: el proyecto añade a mano la línea `errors: z.record(z.string(), z.array(z.string())).optional(),` a su `problemSchema` si no la tiene (base-app ya la tiene).
- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/check-plan.sh*)"` al `allow`.
## [1.13.0] — 2026-11-30

Compatible con el núcleo `>=2.54.0 <3.0.0` (trae `bin/hooks/`).

### Cambiado

- `.claude/settings.json`: declara los hooks del núcleo (`guard-write`, `guard-bash`, `budget-tracker`, `phase-brief`), con el envoltorio `[ ! -f "$f" ] ||` para que una rama vieja sin `bin/hooks/` no bloquee las herramientas. Su `deny` suma `Edit(...)` de los secretos (`.env`, `.env.local`, `.env.production`, `.env.*.local`, `*.pem`, `*.key`, `id_rsa*`, `credentials.json`, `~/.ssh/**`) y del propio `.claude/settings.json` (es del kit: lo cambia `install.sh --upgrade`; `settings.local.json` sigue editable).
- `deny`: suma `Edit(**/*.jks)`, `Edit(**/*.keystore)`, `Edit(**/*.p8)`, `Edit(**/*.p12)`, `Edit(./android/**)` y `Edit(./ios/**)`.

### Al actualizar un proyecto

- Reinicia Claude Code y revisa los hooks en `/hooks`. Si el proyecto cambió su `settings.json`, copia a mano el bloque `hooks` y los `Edit(...)` nuevos del `deny`.

## [1.12.0] — 2026-11-29

Compatible con el núcleo `>=2.53.0 <3.0.0` (trae `bin/phase-context.sh`).

### Cambiado

- `.claude/settings.json`: permite `sh bin/phase-context.sh`, el briefing en frío de una fase (núcleo 2.53.0).

## [1.11.0] — 2026-11-29

Compatible con el núcleo `>=2.52.0 <3.0.0` (trae `bin/verify-lib.sh`).

### Cambiado

- `bin/verify.sh`, sobre `bin/verify-lib.sh`, en cuatro lotes: los gates baratos que sólo leen (`contrato` antes de `tipos`); `tipos` con `dependencias`; `estilo` con `tests`; y el build solo, que ya exporta las dos plataformas a la vez. La salida entera de Jest va al log del gate, y el conteo de tests y las supresiones se sellan como métricas.

### Al actualizar un proyecto

- `VERIFY_JOBS` (el bloque «VELOCIDAD» de la semilla de `.ai/project/verify.conf`) es opcional: sin la línea, los núcleos, 4 como mucho; con `1`, uno detrás de otro como antes.

## [1.10.0] — 2026-11-27

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: al terminar en rojo, «Gates en rojo» repite la cola de cada gate que falló, justo antes de `❌ ROJO`, para que `| tail` enseñe todo lo que hay que arreglar sin repetir el verify (#299).

## [1.9.1] — 2026-11-22

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Corregido

- `.claude/settings.json` §deny: `Bash(git push *:*)` pasa a `Bash(git push *:**)`. Claude Code lee un `:*` final como la sintaxis antigua de prefijo, así que con el `*` de delante la regla se tomaba literal y no denegaba nunca un push con refspec (`git push origin HEAD:main`); con `--dangerously-skip-permissions`, donde sólo cuenta `deny`, ese push pasaba. `tests/structure.sh` comprueba ahora ese push y que ninguna regla acabe en `:*` con otro `*` delante.

## [1.9.0] — 2026-11-08

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- Sólo sube con el núcleo 2.44.0 (redacción de `phase/SKILL.md`, `phase/cierre.md` y `WORKFLOW.md`); el stack no cambia.
- `tests/e2e-expo.sh`, no el stack: la fixture fija `zod` 4.6.5, que es la versión a la que afecta `GHSA-mrhx-c7xc-m3w5` (< 4.6.6).

## [1.8.0] — 2026-11-08

Compatible con el núcleo `>=2.43.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sed -n`, `head`, `tail`, `wc` y `jq` (de sólo lectura).

## [1.7.0] — 2026-11-08

Compatible con el núcleo `>=2.42.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/close-phase.sh`.

## [1.6.0] — 2026-11-08

Compatible con el núcleo `>=2.41.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/archive-memory.sh`.
- `.ai/rules/contrato.md` cita el contrato en `.ai/project/CONTRACT.md`.

## [1.5.0] — 2026-11-08

Compatible con el núcleo `>=2.40.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: el gate `docs` lanza `check-docs.sh --strict`, que salta las fases cerradas sin cambios; con
  `--all` o en la CI (`CI` definida) lanza `--strict --all`. Con `--fast`, `gitleaks` mira sólo los commits que la
  rama añade a `origin/main` (o `main`); el completo, el historial entero. `eslint --cache` y `tsc --incremental`, con su caché en `node_modules/.cache/`
  (plan 1h, fase 3).

## [1.4.0] — 2026-11-08

Compatible con el núcleo `>=2.39.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: tras un verde completo sella el código (`bin/verify-seal.sh`); si después sólo cambian documentos,
  corre `docs`, `protocolo` y `secretos` y lo dice en una línea. Nuevo `--all`, que fuerza todos los gates (plan 1h,
  fase 2; núcleo 2.39.0).

## [1.3.0] — 2026-11-08

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `sh bin/end-session.sh*` en el `allow` (plan 1h, fase 1; núcleo 2.38.0).

## [1.2.0] — 2026-10-31

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `Bash(sh bin/session-tokens.sh*)` en el `allow` (núcleo 2.32.0).

## [1.1.0] — 2026-10-31

Compatible con el núcleo `>=2.31.0 <3.0.0`.

### Añadido

- `.ai/templates/phase.template.md`: la subsección «Ver en staging» del RESULTADO (núcleo 2.31.0).

## [1.0.1] — 2026-10-30

Compatible con el núcleo `>=2.29.0 <3.0.0`. Con el núcleo 2.30.0, el tope de una fase pasa a unos 20 archivos.

### Cambiado

- `.ai/templates/phase.template.md` (§7): el ejemplo de excepción dice «~20 archivos de código», el tope nuevo del
  núcleo 2.30.0.

## [1.0.0] — 2026-10-29

Compatible con el núcleo `>=2.29.0 <3.0.0`. La primera versión del stack (`docs/plan-1e.md`): una sola app Expo para
Android e iOS que habla directamente con la API.

### Añadido

- `.ai/RULES.md` y `.ai/rules/` (`arquitectura.md`, `contrato.md`, `plataforma.md` y `tests.md`): Expo Router con
  las capas de la web, Uniwind con React Native Reusables y los tokens de la web, TanStack Query, react-hook-form con
  Zod, i18next, el token en `expo-secure-store`, el cliente de `openapi-fetch` sin BFF, la accesibilidad, el
  rendimiento, los enlaces, los permisos y la entrega con EAS (sin publicar desde una sesión de IA).
- `bin/verify.sh`, con sus gates: los del núcleo, «contrato», «tipos» (los tipos de Uniwind y `tsc`), «estilo»
  (ESLint y Prettier), «capas», «supresiones», «config» (sólo Android e iOS; `fingerprint` con EAS Update),
  «dependencias» (`npm audit` con los avisos aceptados de `AUDIT_ALLOW`, `expo install --check` y ningún rango en
  `package.json`), «tests» (Jest) y «build» (`expo export` de Android y de iOS a la vez, con `BUNDLE_MAX_KB`).
- `eslint.layers.mjs`: la regla de capas, los textos en el JSX, los colores crudos en `className` y en un
  `StyleSheet`, un elemento que se pulsa sin rol, una imagen sin etiqueta, una lista en `ScrollView` con `map`,
  `console`, `fetch` fuera de `src/shared/api/` y AsyncStorage.
- `bin/contract.sh`, las plantillas de épica y de fase, `.claude/settings.json` (deniega `eas build`, `eas update`,
  `eas submit` y leer las credenciales de firma) y `.github/workflows/verify.yml` (cada lunes y a mano).
- `.github/workflows/eas-build.yml`: encola en EAS el build nativo de Android y de iOS del perfil `preview`, cada
  lunes sobre `main` y a mano; sin el secreto `EXPO_TOKEN`, se salta con un aviso.
- Semillas: `.ai/project/verify.conf` (con `AUDIT_ALLOW`, `BUNDLE_MAX_KB`, `UNIWIND_CSS` y `UNIWIND_DTS`),
  `docs/README.md`, `docs/contract/openapi.json`, `docs/vendor/INDEX.md` y `src/shared/api/schema.d.ts`.
- Semillas de la configuración, con las que los gates pasan en un proyecto de `create-expo-app`: `eslint.config.mjs`
  (la de `eslint-config-expo` con `eslint.layers.mjs`), `.prettierrc.json` (120 columnas y el orden de las clases) y
  `.prettierignore` (los tipos generados del contrato), `metro.config.js` (Uniwind), `jest.config.js` y
  `jest.setup.ts`, `components.json` (React Native Reusables en `src/shared/ui/`), `src/global.css` (los tokens de
  shadcn/ui en los dos modos), `src/env.d.ts` y `eas.json` (`development`, `preview` y `production`, cada uno con su
  canal).
- El cliente HTTP, como el de Next.js (`src/shared/api/client.ts`, `errors.ts` e `index.ts`), con su test
  (`tests/shared/api/request.test.ts`). Además pone las cabeceras de la sesión que el proyecto registra con
  `configureApi` (el token, el idioma y el espacio, éste sólo si hay uno), las da a quien las necesite fuera del
  cliente con `apiHeaders()`, y avisa a la sesión de un 401.
