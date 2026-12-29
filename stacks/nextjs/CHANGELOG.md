# Changelog — nextjs

El stack Next.js: lo que añade al núcleo. Versiones con [SemVer](https://semver.org/lang/es/) y etiqueta
`nextjs-vX.Y.Z` (README.md §Versiones y etiquetas). Lo más reciente, arriba.

## [6.4.0] — 2026-12-29

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.ai/rules/tests.md` (`§2 Prueba manual con /test-epic en local`): documenta capturar y clasificar al cierre de `/test-epic` los avisos y errores de consola de `npm run dev` (en particular avisos de `cacheComponents`/prerender dinámico como `instant-shell-url-data`, `blocking-prerender-dynamic` y `blocking-prerender-current-time`, e hidratación) para registrarlos en `.ai/BACKLOG.md` en la misma sesión.

## [6.3.0] — 2026-12-22

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Cambiado

- `bin/verify.sh` (`related_gate`): con `--related <rev>`, cuando cambia `bin/<script>.*` y existe `tests/bin/<script>.test.*`, ejecuta también esos tests con `vitest run` aunque no cambie ningún archivo JS/TS (#388).

## [6.2.0] — 2026-12-18

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.claude/settings.json`: permiso `Bash(sh bin/resume-state.sh*)` y hook `Stop` (`bin/hooks/on-quota-stop.sh`) para pausa/reanudación por cuota con `/pause` y `/continue` (núcleo 3.3.0).

## [6.1.0] — 2026-12-13

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.agents/rules/{arquitectura,contrato,tests}.md`: puentes de reglas por ruta (`trigger: glob`) equivalentes a `.claude/rules/` para Google Antigravity, sin coste de arranque.

## [6.0.0] — 2026-12-07

**Cambio rompedor:** requiere el núcleo `>=3.0.0 <4.0.0` (retirada de `ESPERA_EVIDENCIA` y de las casillas `[humano]`/`[entorno]`
de fase; `core/CHANGELOG.md` 3.0.0 trae la receta de migración). `.ai/templates/phase.template.md` ya no ofrece `[humano]` ni
`[entorno]`; la prueba a mano va a `/test-epic <NN-slug>`.

## [5.5.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `verify.conf`: `EPIC_RELAY_CONTEXT` y `EPIC_RELAY_TOOLS` piden un checkpoint (push)
y `/run-epic` sigue, en lugar de relevar la sesión (núcleo 2.61.0).

## [5.4.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `bin/verify.sh --related <rev>`.

### Añadido

- `bin/verify.sh --related <rev>`: además de los gates baratos, corre `vitest related` sobre los archivos de código cambiados desde `<rev>`; sin ellos, «nada que probar». Implica `--fast`, no toca `MIN_TESTS` y un `<rev>` que no existe sale 2.


## [5.3.0] — 2026-12-02

Compatible con el núcleo `>=2.58.0 <3.0.0` (trae la skill `/run-epic` y su contrato).

### Añadido

- `.ai/RULES.md §Ámbitos de commit`: `epic-<NN>` (arranque y reanudación de una épica `/run-epic`).
- `.ai/templates/epic-plan.template.md`: el campo opcional `> **Ejecución:** run-epic`.

## [5.2.0] — 2026-12-02

Compatible con el núcleo `>=2.57.0 <3.0.0` (trae `bin/perf-log.sh` y el hook `subagent-stop.sh`).

### Añadido

- `.claude/settings.json`: `allow` de `git push origin epic/*`, `git push -u origin epic/*` y `sh bin/perf-log.sh*`; hooks `SubagentStop` y `PostToolUseFailure`. Los `deny` no cambian.
- `.ai/project/verify.conf` (semilla): `EPIC_MAX_PHASES`, `EPIC_RELAY_CONTEXT`, `EPIC_RELAY_TOOLS`, `EPIC_REVIEW_MAX_FILES`, `EPIC_MAX_CODE_FILES` y `PERF_LOG`, con sus valores por defecto. Es del proyecto: `--upgrade` no lo toca, y sin las líneas valen esos mismos defaults.

## [5.1.0] — 2026-12-02

Compatible con el núcleo `>=2.56.0 <3.0.0` (trae `bin/review-route.sh` y el agente `medidor`).

### Añadido

- `.claude/settings.json`: `"Bash(sh bin/review-route.sh*)"` en el `allow`, para la segunda pasada de `/review` (núcleo 2.56.0).

### Al actualizar un proyecto

- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/review-route.sh*)"` al `allow`.

## [5.0.0] — 2026-11-30

Compatible con el núcleo `>=2.55.0 <3.0.0` (trae `bin/check-plan.sh`). **Versión mayor: un chequeo que antes no fallaba, ahora falla** (README.md §Versiones y etiquetas). No hay paquetes que instalar.

### Cambiado

- `eslint.layers.mjs`, como error: `no-console` (salvo `src/shared/**/logger.*`), `fetch` fuera de `src/shared/api/`, `localStorage` y `sessionStorage` (global y `window.`), las clases de la paleta de Tailwind y los valores de color en `className`, en una plantilla o en `cn()`/`cva()` (salvo `src/shared/ui/`, la salida de shadcn), y las reglas del conjunto `recommended` de `jsx-a11y`. Sin dependencias nuevas.
- `bin/verify.sh`, gate «capas»: mira un `.tsx` y exige también `no-console`, `no-restricted-globals`, `no-restricted-properties`, `no-restricted-syntax` y tres reglas de `jsx-a11y`.
- `.claude/settings.json`: `allow` de `sh bin/check-plan.sh*`.

### Añadido

- `.claude/rules/{arquitectura,contrato,tests}.md`: puentes con `paths:` que hacen que Claude Code lea el tema de `.ai/rules/` al tocar un archivo de su ámbito.
- `.ai/rules/arquitectura.md §Estados de pantalla` y `playwright.config.ts`: un proyecto `mobile` (`Pixel 7`) que sólo existe con `E2E_MOBILE=1` (`.ai/rules/tests.md`).

### Corregido

- `src/shared/api/errors.ts`: el esquema del problem+json declara `errors` y el 422 `VALIDATION_FAILED` conserva los errores por campo (test nuevo; `.ai/rules/contrato.md §Los errores son datos`; `.ai/rules/arquitectura.md` dice que el formulario los pinta con `setError`).

### Al actualizar un proyecto

- `errors.ts` es una semilla: añade a mano `errors: z.record(z.string(), z.array(z.string())).optional(),` a su `problemSchema` si no la tiene (base-web ya la tiene).
- El gate «estilo» se pone en rojo si el proyecto escribe un `fetch` fuera de `src/shared/api/`, un `console.*`, un `localStorage`, un color de la paleta o un `<img>` sin `alt`. En base-web, cuatro hallazgos: `fetch` en `src/features/notifications/model/useUnreadCount.ts:23` y `useLatestNotifications.ts:37` (se llevan a `src/shared/api/`), y `text-white` en `notifications/ui/NotificationBell.tsx` y `UnreadBadge.tsx` (pasan a un token). Hasta entonces, queda en nextjs 4.x.
- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/check-plan.sh*)"` al `allow`.
## [4.22.0] — 2026-11-30

Compatible con el núcleo `>=2.54.0 <3.0.0` (trae `bin/hooks/`).

### Cambiado

- `.claude/settings.json`: declara los hooks del núcleo (`guard-write`, `guard-bash`, `budget-tracker`, `phase-brief`), con el envoltorio `[ ! -f "$f" ] ||` para que una rama vieja sin `bin/hooks/` no bloquee las herramientas. Su `deny` suma `Edit(...)` de los secretos (`.env`, `.env.local`, `.env.production`, `.env.*.local`, `*.pem`, `*.key`, `id_rsa*`, `credentials.json`, `~/.ssh/**`) y del propio `.claude/settings.json` (es del kit: lo cambia `install.sh --upgrade`; `settings.local.json` sigue editable).

### Al actualizar un proyecto

- Reinicia Claude Code y revisa los hooks en `/hooks`. Si el proyecto cambió su `settings.json`, copia a mano el bloque `hooks` y los `Edit(...)` nuevos del `deny`.

## [4.21.0] — 2026-11-29

Compatible con el núcleo `>=2.53.0 <3.0.0` (trae `bin/phase-context.sh`).

### Cambiado

- `.claude/settings.json`: permite `sh bin/phase-context.sh`, el briefing en frío de una fase (núcleo 2.53.0).

## [4.20.0] — 2026-11-29

Compatible con el núcleo `>=2.52.0 <3.0.0` (trae `bin/verify-lib.sh`).

### Cambiado

- `bin/verify.sh`, sobre `bin/verify-lib.sh`, en cuatro lotes: los gates baratos que sólo leen (`contrato` antes de `tipos`); `tipos` con `dependencias`; `estilo` con `tests` y `e2e`; y `next build` solo, que escribe `.next/`. La salida entera de Vitest va al log del gate, y el conteo de tests y las supresiones se sellan como métricas.

### Al actualizar un proyecto

- `VERIFY_JOBS` (el bloque «VELOCIDAD» de la semilla de `.ai/project/verify.conf`) es opcional: sin la línea, los núcleos, 4 como mucho; con `1`, uno detrás de otro como antes.

## [4.19.0] — 2026-11-27

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: al terminar en rojo, «Gates en rojo» repite la cola de cada gate que falló, justo antes de `❌ ROJO`, para que `| tail` enseñe todo lo que hay que arreglar sin repetir el verify (#299).

## [4.18.0] — 2026-11-25

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Añadido

- `bin/verify.sh`: gate «claves», que falla si un catálogo de traducciones repite una clave en el mismo objeto (`JSON.parse` se queda con la última sin avisar). Revisa los archivos de `I18N_CATALOGS` (`.ai/project/verify.conf`; por omisión `src/shared/i18n/messages/*.json`) y pasa si no hay ninguno (#295).

### Al actualizar un proyecto

- Opcional: si los catálogos no están en `src/shared/i18n/messages/`, añadir `I18N_CATALOGS='<patrones>'` a `.ai/project/verify.conf` (el upgrade no toca ese archivo; sin la línea vale la ruta por omisión).

## [4.17.1] — 2026-11-22

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Corregido

- `.claude/settings.json` §deny: `Bash(git push *:*)` pasa a `Bash(git push *:**)`. Claude Code lee un `:*` final como la sintaxis antigua de prefijo, así que con el `*` de delante la regla se tomaba literal y no denegaba nunca un push con refspec (`git push origin HEAD:main`); con `--dangerously-skip-permissions`, donde sólo cuenta `deny`, ese push pasaba. `tests/structure.sh` comprueba ahora ese push y que ninguna regla acabe en `:*` con otro `*` delante.

## [4.17.0] — 2026-11-08

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- Sólo sube con el núcleo 2.44.0 (redacción de `phase/SKILL.md`, `phase/cierre.md` y `WORKFLOW.md`); el stack no cambia.

## [4.16.0] — 2026-11-08

Compatible con el núcleo `>=2.43.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sed -n`, `head`, `tail`, `wc` y `jq` (de sólo lectura). `.ai/rules/tests.md`: una fase corre sólo los specs E2E que crea o cambia; la suite entera, en el cierre de la épica y en `/review-epic`.

## [4.15.0] — 2026-11-08

Compatible con el núcleo `>=2.42.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/close-phase.sh`.

## [4.14.0] — 2026-11-08

Compatible con el núcleo `>=2.41.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/archive-memory.sh`.
- `.ai/rules/contrato.md` cita el contrato en `.ai/project/CONTRACT.md`.

## [4.13.0] — 2026-11-08

Compatible con el núcleo `>=2.40.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: el gate `docs` lanza `check-docs.sh --strict`, que salta las fases cerradas sin cambios; con
  `--all` o en la CI (`CI` definida) lanza `--strict --all`. Con `--fast`, `gitleaks` mira sólo los commits que la
  rama añade a `origin/main` (o `main`); el completo, el historial entero. `eslint --cache` y `tsc --incremental`, con su caché en `node_modules/.cache/`
  (plan 1h, fase 3).

## [4.12.0] — 2026-11-08

Compatible con el núcleo `>=2.39.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: tras un verde completo sella el código (`bin/verify-seal.sh`); si después sólo cambian documentos,
  corre `docs`, `protocolo` y `secretos` y lo dice en una línea. Nuevo `--all`, que fuerza todos los gates (plan 1h,
  fase 2; núcleo 2.39.0).

## [4.11.0] — 2026-11-08

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `sh bin/end-session.sh*` en el `allow` (plan 1h, fase 1; núcleo 2.38.0).

## [4.10.0] — 2026-11-08

Compatible con el núcleo `>=2.32.0 <3.0.0`.

Lote de fricciones de `base-web` (#242, #244).

### Añadido

- `.ai/rules/tests.md §1`: una fase que borra tests cuenta los que salen y los que entran, y con neto negativo lista
  `verify.conf` en «Archivos» con la baja de `MIN_TESTS` autorizada (#244).
- `.ai/rules/tests.md §1`: la fase que crea o cambia un caso E2E lo corre con `--repeat-each=5` y pega el recuento;
  un fallo se arregla en la fase (#242).

## [4.9.0] — 2026-11-01

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `Bash(npx prettier*)` en el `deny` (#211). `.ai/RULES.md`: el formato lo mandan ESLint y la
  mano, sin formateador, a ~125 columnas (#213).


## [4.8.0] — 2026-10-31

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `Bash(sh bin/session-tokens.sh*)` en el `allow` (núcleo 2.32.0).

## [4.7.0] — 2026-10-31

Compatible con el núcleo `>=2.31.0 <3.0.0`.

### Añadido

- `.ai/templates/phase.template.md`: la subsección «Ver en staging» del RESULTADO (núcleo 2.31.0).

## [4.6.1] — 2026-10-30

Compatible con el núcleo `>=2.29.0 <3.0.0`. Con el núcleo 2.30.0, el tope de una fase pasa a unos 20 archivos.

### Cambiado

- `.ai/templates/phase.template.md` (§7): el ejemplo de excepción dice «~20 archivos de código», el tope nuevo del
  núcleo 2.30.0.
- `.ai/rules/tests.md`: los servicios de un E2E los cubre el arranque de la fase, no un visto bueno que ya no existe.

## [4.6.0] — 2026-10-28

Compatible con el núcleo `>=2.29.0 <3.0.0`: **sube el mínimo** (era `>=2.21.0`).

### Añadido

- `.ai/templates/phase.template.md`: el comentario de «Criterios de éxito» nombra la casilla `[entorno]`, que sólo
  entiende el guardián del núcleo 2.29.0 (#185).

## [4.5.0] — 2026-10-28

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Añadido

- `.claude/settings.json`: `allow` de `gh api -X PATCH repos/*/pulls/* -F body=@.ai/epics/*`, la alternativa de
  `phase/cierre.md §Entrega` cuando `gh pr edit` falla. Acotada al cuerpo desde un archivo de la fase: no deja cerrar
  un PR ni cambiar su rama base (#189).
- `.ai/rules/tests.md` (los puertos de un E2E): los servidores que un E2E levanta además del de la app (una API rota
  que sirve el mismo build) toman su puerto de una variable, con un valor poco habitual, y no se reutiliza lo que
  ya escuche ahí; el Paso A dice qué puertos usa el E2E y comprueba que están libres. En un host que comparte
  desarrollo y staging, el E2E reutilizó el staging que escuchaba en el 3001 y falló sobre `main` (#188).
- `.ai/rules/tests.md` (servicios de un E2E): `bin/e2e-services.sh` admite un buzón de correo que no es un contenedor,
  con `E2E_MAILPIT_URL` y `E2E_MAILPIT_SMTP_*`, para entornos sin Docker (un VPS). El script del proyecto ya lo hacía,
  pero sólo se deducía leyéndolo (#186).

## [4.4.0] — 2026-10-28

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Corregido

- `.github/workflows/verify.yml`: lo lanzado a mano (`workflow_dispatch`, que es el plan B de `bin/signoff.sh`) acababa
  en verde y el PR seguía BLOCKED sin checks, porque el resultado de un `workflow_dispatch` no es del commit. Ahora
  el último paso publica el status `verify` en `github.sha` (`permissions: statuses: write`), también en rojo, sólo
  en esa ejecución a mano: la semanal sobre `main` no firma ningún PR (#179).

## [4.3.0] — 2026-10-27

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Corregido

- `bin/verify.sh` y `bin/contract.sh`: en un proyecto sin `node_modules/`, el gate «contrato» ejecutaba
  `npx openapi-typescript`, que pregunta «Ok to proceed? (y)» antes de descargarlo; como la salida del gate va a un
  archivo, la pregunta no se veía y el verify se quedaba esperando horas (así colgó `bin/protocol-upgrade.sh` en
  `base-web`). Ahora `verify.sh` falla al empezar con «falta node_modules/: npm ci», `contract.sh` usa
  `npx --no-install` y los gates corren con la entrada de `/dev/null`: ninguno puede quedarse esperando una respuesta.
  `tests/run.sh` prueba que sin `node_modules/` falla en segundos.

## [4.2.0] — 2026-10-27

Compatible con el núcleo `>=2.21.0 <3.0.0`: pero `phase/SKILL.md` del núcleo 2.24.0 pide `git worktree list`.

### Añadido

- `.claude/settings.json` permite `git worktree list*`, que el núcleo 2.24.0 usa para saber si la rama de la fase está
  sacada en otro worktree (#171).

## [4.1.0] — 2026-10-22

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Cambiado

- `.ai/rules/tests.md §Tests`: el `e2e.yml` de un proyecto ya no corre en cada PR. Corre cada lunes sobre `main`, a mano
  y en el PR con la etiqueta `e2e`; el e2e de la fase ya se corrió en la sesión. Sustituye la regla del filtro de
  documentos con un paso de diff: sin etiqueta no hay run que filtrar. En base-web, el e2e de cada PR de fase tardaba
  5-12 min (≈50 min la épica 14).

## [4.0.1] — 2026-10-21

Compatible con el núcleo `>=2.21.0 <3.0.0`: el comentario de la plantilla remite a §Fricciones del protocolo.

### Cambiado

- `.ai/templates/phase.template.md` («Qué mejorarías del protocolo»): las fricciones se anotan al ocurrir y al cerrar
  se envían al kit, sin retro (núcleo 2.21.0).

## [4.0.0] — 2026-10-21

Compatible con el núcleo `>=2.20.0 <3.0.0`: necesita su `bin/signoff.sh`.

### Cambiado

- `.github/workflows/verify.yml` ya no corre en cada PR: el check `verify` lo firma `bin/signoff.sh` con el verify
  completo en la sesión. Corre cada lunes sobre `main` (`schedule`) y a mano (`workflow_dispatch`), que es lo que
  lanza la firma cuando no puede publicar el status. Lighthouse pasa a ser un paso del job `verify`, sobre el build
  que deja `bin/verify.sh`: el job `lighthouse` repetía `npm ci` y `next build`, y era el 37 % de los minutos de
  base-web. Sin jobs `changes`, cada uno de un minuto facturado por un `git diff` de 0 s. `runs-on: ubuntu-24.04`
  fijo.
- `.claude/settings.json`: permite `sh bin/signoff.sh` y deniega `gh api` sobre `statuses` y `check-runs`. La firma
  sólo la publica el script, después del verify.
- `.ai/rules/tests.md §Tests` (Lighthouse): cómo medir en la sesión una fase que toca el rendimiento, y cómo filtra
  los PR de documentos un workflow propio del proyecto (un `e2e.yml`): un paso del job, no un job aparte, y caché de
  lo que descarga.

### Al actualizar un proyecto

- Antes de fusionar el PR del upgrade, el ruleset de `main` con el check `verify` sin origen fijo (núcleo 2.20.0).
- Un `e2e.yml` propio con un job `changes`: el diff pasa a ser el primer paso del job `e2e`, con los pasos caros bajo
  `if:`, y caché de `~/.cache/ms-playwright` (`.ai/rules/tests.md §Tests`). Es trabajo de una fase del proyecto.

## [3.11.0] — 2026-10-20

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `vitest.config.ts` pasa a `vitest.config.mts` (semilla), y `stack.json` lo declara en `moved`. Vitest 5 carga la
  config con `configLoader: 'native'` y, en un proyecto sin `"type": "module"`, avisa en cada ejecución de que un
  `.ts` con sintaxis ESM se carga como CommonJS (medido con `npx vitest run`, vitest 5.0.5). Con `.mts` no avisa, y
  `package.json` es del proyecto: el kit no lo toca. Si quedan las dos, Vitest usa la `.ts` y la otra no sirve.
  `.ai/rules/tests.md §Tests` cita el nombre nuevo (#131).

### Al actualizar un proyecto

- `install.sh --upgrade` renombra `vitest.config.ts` a `vitest.config.mts` con su contenido y lo dice con `→` en el
  resumen. Si el proyecto ya tiene las dos, no toca ninguna: quita la `.ts`, que es la que Vitest usaría. Una config propia con `require` o `__dirname` se adapta a ESM (`import`, `import.meta.url`): un `.mts` no
  admite CommonJS.

## [3.10.1] — 2026-10-19

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/templates/phase.template.md` (§7): el comentario de excepciones dice «~10 archivos de código», igual que
  `plan-phase/SKILL.md §Reglas de corte` del núcleo 2.16.0.

## [3.10.0] — 2026-10-16

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.github/workflows/verify.yml`: un job `changes` calcula si el PR toca algo más que documentos y `lighthouse` sólo
  corre si es así (`needs: changes` e `if`). Un PR que sólo cambia `STATE.md` o `PROTOCOL.md` (el PR #62 de base-web)
  corría `lighthouse` entero: `npm ci`, `next build` y la medición. `verify` no se filtra: lleva los gates del
  protocolo y de secretos. Sin acción de terceros (`git diff` contra la base del PR). «Sólo documentos» es corto y de
  rutas que la app no lee: `.ai/project/lighthouse.json` y el resto de `.ai/project/` cuentan como código. Un job
  saltado cuenta como superado, así que sigue valiendo si un día es obligatorio (#114).
- `.ai/rules/tests.md §Tests`: cómo filtra un proyecto sus workflows propios con la misma lista (#114).

## [3.9.0] — 2026-10-16

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/rules/tests.md §Tests`: en un hermano Laravel, `up` lanza `php artisan serve --no-reload`. Sin la opción y con
  un `.env` en el hermano, `ServeCommand::startProcess` (Laravel 13.17) pasa como `false` al `php -S` hijo cada clave de
  `$_ENV` que no está en `$passthroughVariables`, así que las variables que `up` fija en la orden no llegan al
  servidor, o llegan según el `variables_order` (#85).
- `.ai/rules/tests.md §Tests`: `check` lee la configuración efectiva de lo que el servidor responde y comprueba que el
  proceso es el que arrancó `up`, no con `php artisan config:show app.locale`, que relee el `.env` en un proceso
  nuevo. En la fase 01/05 de base-web el `.env` local tenía `en` y el servidor corría con `es` (#84).
- `.ai/rules/tests.md §Tests`: si una fase mueve una variable a `webServer.env`, el criterio se corre sin los `.env*`
  locales que la definen, o la fase dice en su §6 que no lo distingue. «Todos los E2E pasan sin nada delante de la
  orden» habría pasado sin el cambio, porque el `.env.local` de la persona definía la misma variable (#82).

## [3.8.0] — 2026-10-15

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/rules/tests.md §Tests`: lo que los E2E necesitan del entorno (la URL de la API…) lo fija el proyecto en
  `webServer.env` de `playwright.config.ts`, no delante de la orden, para que `npx playwright test` sea la misma en
  la fase y en el criterio de cierre de la épica y encaje con su permiso (#79).
- `.ai/RULES.md §Estructura y regla de dependencias`: `package.json` declara `"sideEffects": ["*.css"]`, y cada
  módulo que se importa sólo por su efecto. Con Next 16.3.8 (Turbopack), un Server Component que importa un
  componente `"use client"` del barril de `shared/ui` manda al navegador también los que no usa; con la
  declaración, no, y el CSS global sigue cargando. En base-web, `/` cargaba `select`, `dialog` y `sidebar` (#77).
- `.ai/rules/arquitectura.md §Estilos y tema`: de lo que genera shadcn/ui sólo se toca lo que choca con una regla o
  un gate, y lo justo (los textos, lo que el linter rechaza, lo que rompe §Componentes, textos e identificadores),
  nunca con una exención; cada retoque se declara en el RESULTADO. El sidebar generado traía
  `react-hooks/set-state-in-effect`, `react-hooks/purity` y `document.cookie`, y la revisión lo marcó bloqueante sin
  una regla que dijera qué se podía tocar (#76).
- `.ai/rules/tests.md §Tests`: un recorrido con el teclado en un E2E parte de un elemento enfocado con `focus()` y
  se reintenta entero con `expect(…).toPass()`. Tras `page.goto`, el foco está en la interfaz del navegador (de 33 a
  40 Tab para volver al documento, medido en base-web con `document.hasFocus()`) y, antes de hidratar, `focus()`
  puede caer en el `body`: el E2E de teclado del panel falló tres veces sin que fallara el código (#75).

### Al actualizar un proyecto

- `playwright.config.ts` es del proyecto y el upgrade no lo toca: si sus E2E necesitan una variable (`API_URL`…) que
  hoy se pasa delante de `npx playwright test`, pásala a `webServer.env` (#79).
- Añade `"sideEffects": ["*.css"]` a `package.json` (y cada módulo del proyecto que se importe sólo por su efecto),
  y comprueba con `next build` que el CSS global sigue cargando (#77).

## [3.7.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/templates/phase.template.md`: el RESULTADO tiene un encabezado nuevo, «Entorno local», entre «Archivos tocados
  realmente» y «Verificación»: lo que la persona cambia en su `.env` local si la fase cambia `.env.example`. Lo pide
  el chequeo «entorno» del núcleo (`phase/cierre.md §Cierre de fase`, #73).
- `.ai/rules/tests.md §Tests`: los servicios de un E2E (el servidor del repo hermano, un buzón de correo de pruebas)
  los levanta y los para quien ejecuta la fase, sólo con `sh bin/e2e-services.sh up` y `… down`, cubiertas por el
  visto bueno del Paso A. El script es del proyecto y lo crea la fase que trae el primer E2E; migrar el hermano o
  editar su `.env` sigue siendo de la persona. Antes, «la IA no arranca contenedores» y cada arranque o rearranque
  costaba una sesión aparte y una espera del Tech Lead (#72).
- `.claude/settings.json`: permite `sh bin/e2e-services.sh*`, el único permiso que necesitan esos servicios (#72).
- `.ai/rules/tests.md §Tests`: `up` fija por variable de entorno todo lo que el E2E da por hecho de cada servicio,
  sin depender de su `.env`; y `sh bin/e2e-services.sh check`, de sólo lectura, va antes de cada
  `npx playwright test`: la salud de cada servicio, su configuración efectiva y sus migraciones. Un `.env` del
  hermano con el idioma de antes hizo fallar el E2E de base-web como si fuera un test en rojo (#69).

### Al actualizar un proyecto

- Cada fase sin cerrar (`LISTA_PARA_EJECUTAR`, redactada por adelantado) escrita con la plantilla anterior necesita
  el encabezado `### Entorno local` en su RESULTADO, entre «Archivos tocados realmente» y «Verificación», con el
  comentario de la plantilla: el guardián lo pide a toda fase viva, y sin él `bin/protocol-upgrade.sh` para con «el
  guardián falla tras el upgrade». Se añade en la rama del upgrade. Las `HECHA` no cambian.
- Sin `bin/e2e-services.sh`, la IA no levanta los servicios de un E2E y lo hace la persona, como hasta ahora. Para
  que los levante el ejecutor, una fase del proyecto crea el script con `up`, `down` y `check` (#69) y sus órdenes
  exactas.

## [3.6.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/sync-main.sh*`, la vuelta a la rama base tras un merge del núcleo
  2.7.0. El script no fusiona ni empuja: `gh pr merge` y el push a `main` siguen denegados.

## [3.5.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/protocol-upgrade.sh*`, el upgrade del protocolo del núcleo 2.6.0. Es el
  único permiso nuevo: `gh pr merge` y el push a `main` siguen denegados.
- `.ai/project/verify.conf` (semilla): `PROTOCOL_AUTO_MERGE=minor`, la política de fusión de
  `bin/protocol-upgrade.sh`. Una semilla no llega a un proyecto que ya existe: sin la línea, vale `minor`.

## [3.4.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/protocol-feedback.sh*`, que la retro del núcleo ejecuta para subir sus
  filas al kit (`phase/cierre.md §Retro del protocolo`, #64).
- `.ai/rules/tests.md §Tests`: un paquete que importa `next/server` o `next/navigation` sin extensión (next-intl)
  va en `test.server.deps.inline` de `vitest.config.ts`, o Vitest no lo carga (#59).
- La semilla `vitest.config.ts` trae `server.deps.inline: ["next-intl"]`, que no hace nada sin next-intl (#59).

### Al actualizar un proyecto

- La semilla `vitest.config.ts` es del proyecto y `--upgrade` no la toca: si usa next-intl y aún no lo tiene, añade
  `server: { deps: { inline: ["next-intl"] } }` a su `test` (#59).

## [3.3.0] — 2026-10-12

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Añadido

- `stack.json`, «gitignore»: `/test-results/` y `/playwright-report/` (#46), y `/.lighthouseci/`, donde Lighthouse
  CI deja sus informes (#56), que `install.sh` añade al `.gitignore` del proyecto si faltan.

### Cambiado

- `.ai/rules/tests.md §Tests`: el E2E puede usar `page.locator("html")` y `page.locator("body")` sólo para leer
  el documento: sus atributos, sus clases y sus estilos calculados (`lang`, `dir`, la clase del modo oscuro, el
  color de fondo), nunca para interactuar. Es la única excepción a «sólo `getByTestId()`» (#44, #52).
- `.ai/rules/contrato.md §Cómo se conoce el contrato`: toda petición pasa por `request(…)` con el cliente único que
  exporta `src/shared/api/`, sin fijar su nombre ni cómo se construye (un cliente por idioma ya no deja la regla
  desfasada); `request(api.GET(…))` queda como el ejemplo de la semilla (#45).
- `bin/verify.sh`, gate «tipos»: borra `.next/dev/types` antes de compilar. Lo deja `next dev`, el `tsconfig.json`
  de create-next-app lo incluye y `next typegen` no lo regenera, así que tras mover una ruta citaba la que ya no
  existe y ponía en rojo «tipos» y «build»; la CI nunca lo tiene, y `next dev` lo vuelve a escribir (#53).
- `.claude/settings.json`: permite `git pull --ff-only*`, que pide el núcleo para traer la rama base antes de crear
  la rama de una fase (`phase/SKILL.md §Rama de la fase`, #50).

### Al actualizar un proyecto

- `install.sh --upgrade` añade a `.gitignore` las líneas de `test-results/`, `playwright-report/` y `.lighthouseci/`
  que falten; si el proyecto ya las ignoraba con otra forma (`/x`, `x/`), no las repite. Lo que ya estuviera
  commiteado en esas carpetas sigue versionado: se quita con `git rm -r --cached <carpeta>`.
- Con `next dev` en marcha, el editor pierde los tipos de `.next/dev/types` tras cada `bin/verify.sh` hasta el
  siguiente cambio de rutas o reinicio de `next dev`.

## [3.2.0] — 2026-10-12

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Añadido

- `.ai/rules/arquitectura.md §Estilos y tema`: el aspecto se cambia sólo en el tema (`src/app/globals.css`):
  `:root` para el modo claro, `.dark` para el oscuro si lo hay, los tokens semánticos de shadcn/ui más las fuentes,
  el radio, las sombras y el espaciado de letra, y `@theme inline` para las utilidades. Así, sustituir `:root` y
  `.dark` por los de otro tema con los mismos nombres (p. ej. uno exportado de tweakcn) cambia toda la web. Cero
  colores escritos a mano fuera del tema (clases de la paleta de Tailwind, `#hex`, `rgb()`, `oklch()`…); lo que
  genera el CLI de shadcn/ui se queda como lo genera, y el código copiado de otros bloques pasa a tokens. Lo
  comprueba el revisor: sin gate nuevo.

### Cambiado

- `.ai/RULES.md §Reglas por tema`: `arquitectura.md` se lee también cuando la fase toca estilos.

### Al actualizar un proyecto

- Nada falla: la regla no tiene gate. Si `src/app/globals.css` conserva el `body` de create-next-app
  (`font-family: Arial, Helvetica, sans-serif` y sus `background` y `color`), pisa la fuente y los colores del tema:
  la fase que toque estilos lo quita. Los colores escritos a mano que ya haya en el código se pasan a tokens en la
  fase que toque ese componente, o van a `.ai/BACKLOG.md`.

## [3.1.0] — 2026-10-12

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `npm i --save-exact *` (y lo saca de `deny`; `npm install*` sigue denegado),
  `npx shadcn@*`, `npx playwright install chromium`, `npx --yes @lhci/cli@*` (#42, #43) y `npm view *`, que sólo
  lee el registro.
- `.ai/rules/tests.md`: los servicios del E2E los levanta la persona, y cómo se instala el navegador de
  Playwright tras subir de versión (#43); y que Vitest va en su último parche, porque con uno anterior npm 10
  revienta resolviendo las peers opcionales.

## [3.0.0] — 2026-10-11

Compatible con el núcleo `>=2.0.0 <3.0.0`. Versión mayor: un chequeo que antes no fallaba.

### Añadido

- `eslint.layers.mjs`: `react/jsx-no-literals` en `src/**/*.{jsx,tsx}`, salvo los tests, con `noStrings` e
  `ignoreProps`. Rechaza el texto escrito entre etiquetas, también entre llaves, en una plantilla o concatenado, y
  deja pasar las props, `t("…")`, los espacios y los números. Falla en el gate «estilo». Sin dependencias nuevas: el
  plugin `react` lo registra `eslint-config-next`.

### Cambiado

- `.claude/settings.json`: permite `gh pr edit *`, que usa la retro del núcleo para la sección «Protocolo» del PR
  (#30), y `Edit(./.ai/project/verify.conf)`, para que el cierre suba la baseline aunque el modo auto de Claude Code
  lo tome por saltarse la CI (#26). El kit comprueba que cada orden de `phase/cierre.md §Entrega` encaja con estos
  patrones.
- `.ai/templates/phase.template.md`: el comentario de «Qué mejorarías del protocolo» pide anotar cada fricción
  cuando ocurre, con su evidencia; la retro la completa después de la entrega (núcleo,
  `phase/cierre.md §Retro del protocolo`). El encabezado no cambia (#29).
- `.ai/rules/arquitectura.md §Componentes, textos e identificadores`: cero texto visible escrito a mano en el JSX
  aunque el proyecto tenga un solo idioma (antes, sólo con más de uno), también en `alt`, `aria-label`,
  `placeholder`, `title` y los metadatos. El linter ve el texto entre etiquetas; los atributos, los metadatos y las
  constantes, el revisor. La única excepción es un impacto de rendimiento medido: la fase la autoriza por escrito,
  con su medición, y la línea lleva `eslint-disable-next-line react/jsx-no-literals -- <la fase>`.
- `.ai/RULES.md §Lista negra`: los textos para el usuario van siempre en las traducciones y, con los slugs públicos y
  los datos semilla, en el idioma de `.ai/project/CROSS-CUTTING.md §Idiomas`, no en español.

### Al actualizar un proyecto

- El gate «estilo» falla con cada texto escrito en el JSX de `src/`, también con la página de ejemplo de
  create-next-app. Pásalos a las traducciones de `.ai/project/CROSS-CUTTING.md §Idiomas`. Si son muchos, congélalos
  como deuda con `npx eslint . --suppress-rule react/jsx-no-literals` y pon en `MAX_SUPPRESSIONS` de
  `.ai/project/verify.conf` el total de `eslint-suppressions.json`, que sólo puede bajar.
- La regla necesita que `eslint.config.mjs` cargue `eslint-config-next`, como la semilla: sin él, ESLint no encuentra
  el plugin `react` y falla entero.

## [2.0.1] — 2026-10-10

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/project/lighthouse.json` (semilla): Lighthouse corre 3 veces por URL (`numberOfRuns`) y cada aserción se
  evalúa contra la mediana (`aggregationMethod: "median"`), no contra una sola corrida. Con una, el ruido de
  rendimiento del runner hacía fallar la CI sin cambios en el código: en el kit, `e2e-nextjs` falló tres veces en
  cuatro días en `total-blocking-time` (hasta 753 ms con un presupuesto de 300) y pasó al relanzarlo. Los
  presupuestos no cambian. Sólo afecta a las instalaciones nuevas: la semilla no se copia si el proyecto ya tiene el
  archivo, y un proyecto que la quiera aplica los dos campos a mano.

## [2.0.0] — 2026-10-06

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Añadido

- `bin/verify.sh`, gates nuevos: «contrato» (`sh bin/contract.sh --check`, antes de «tipos»), «capas» (la regla de
  `eslint.layers.mjs` sigue activa en la configuración efectiva de ESLint) y, sólo en el verify completo, «e2e»
  (`playwright test --list`: la configuración y los specs cargan, sin correrlos) y «build» (`next build`).
- `eslint.layers.mjs` (del kit): la regla de capas `app → features → entities → shared` con
  `eslint-plugin-boundaries` (`boundaries/dependencies`) y `eslint-import-resolver-typescript` para el alias `@/`.
  Entre carpetas se entra por su `index.ts`. `eslint.config.mjs` (semilla) la importa junto a la de Next.
- `bin/contract.sh [--check]`: genera con openapi-typescript `src/shared/api/schema.d.ts` desde la copia del OpenAPI
  del backend en `docs/contract/openapi.json` (rutas en `.ai/project/verify.conf`: `CONTRACT_SPEC` y
  `CONTRACT_TYPES`). La semilla trae un OpenAPI vacío y sus tipos.
- `src/shared/api/` (semilla): el cliente único con openapi-fetch y `request()`, que nunca lanza y devuelve
  `{ ok, data } | { ok: false, error }`; `errors.ts` lee problem+json (RFC 9457) y da `class`, `status`, `code`,
  `detail` y `retry`. Su test, en `tests/shared/api/request.test.ts`.
- `vitest.config.ts` (semilla, con el alias `@/` y sin `e2e/`) y `playwright.config.ts` (semilla, `testIdAttribute`
  `data-testid`, `E2E_BASE_URL` o la app construida y arrancada).
- `.ai/project/lighthouse.json` (semilla) y el job `lighthouse` del workflow: Lighthouse CI (`@lhci/cli` fijado, por
  `npx`) contra las URL y los presupuestos del proyecto.
- `.github/workflows/verify.yml`: la CI del proyecto, que corre `bin/verify.sh` completo en cada PR con todo el
  historial (los gates «protocolo» y «secretos» lo necesitan) y gitleaks en versión fija.
  La versión de Node sale de `engines.node` de `package.json`.
- `bin/verify.sh`, gates «protocolo», «secretos» y «dependencias» (`npm audit --audit-level=high`). «secretos» corre
  `gitleaks git` sobre el historial, también con `--fast`, y falla si falta gitleaks; «dependencias» va sólo en el
  verify completo, porque consulta la red.
- `.ai/project/verify.conf` (semilla): la baseline (`MIN_TESTS` y `MAX_SUPPRESSIONS`), que sale de `bin/verify.sh`.
- `stack.json`: nombre, versión, rango compatible del núcleo, archivos que aporta y gates de su `bin/verify.sh`.
- `.ai/rules/`: las reglas por tema que la fase cita cuando las toca: `contrato.md` (cómo se conoce el contrato,
  errores, claves de caché, formas variables), `arquitectura.md` (estado y componentes) y `tests.md`.

### Cambiado

- `.ai/RULES.md §Lista negra`: el código va en inglés (nombres, rutas, claves de traducción, códigos de error, logs,
  tests y comentarios) y con los términos de `.ai/project/GLOSSARY.md`. En español quedan los textos para el usuario,
  los slugs públicos y los datos semilla. `.ai/rules/arquitectura.md` la cita en vez de repetirla. Los comentarios de
  las semillas (`playwright.config.ts`, `vitest.config.ts`, `eslint.config.mjs`) y el título del OpenAPI semilla pasan
  a inglés. El código de error del ejemplo es `DEMO_NOT_FOUND`, en mayúsculas como el del backend.
- El gate «dependencias» audita sólo lo que se despliega (`npm audit --audit-level=high --omit=dev`): un aviso alto
  sin arreglo en `braces`, que traen `eslint-config-next` y `eslint-plugin-boundaries`, dejaba en rojo cualquier
  proyecto nuevo.
- El gate «tipos» corre antes `next typegen`: los tipos de las rutas (`LayoutProps`…) no existen en un clon limpio.
- El contrato pasa de esquemas Zod escritos a mano a los tipos generados del OpenAPI (`.ai/RULES.md`,
  `.ai/rules/contrato.md` y `.ai/rules/tests.md`). Zod queda para `formData`, `searchParams`, entorno y cookies.
- `.ai/RULES.md §Stack y versiones exactas` añade `openapi-fetch`, `openapi-typescript`, `@playwright/test`,
  `eslint-plugin-boundaries` y `eslint-import-resolver-typescript`: un proyecto que sube tiene que declarar sus
  versiones en `.ai/project/DECISIONS.md` (chequeo «stack»).
- `.ai/RULES.md §Alcance`: `next.config.*` lleva `agentRules: false`. Desde Next 16.3, `next dev` lanzado por un
  agente escribe su bloque en `AGENTS.md`, que es del kit, y el gate «protocolo» fallaría.
- `.claude/settings.json` permite `sh bin/contract.sh`, `npx next build` y `npx next typegen`.
- `bin/verify.sh` es entero del kit: lee la configuración del proyecto de `.ai/project/verify.conf` y falla si no
  existe.
- `docs/README.md` pasa de `files` a `seed`: son del proyecto, el upgrade no los toca y el gate «protocolo» no los
  protege.
- `.claude/settings.json`: permite `git push [-u] origin phase/*`, `git fetch`, `gh pr create|view|checks|list`,
  `npm audit`, `gitleaks git` y `sh bin/check-protocol.sh`; bloquea el push a `main`, con `:` en el refspec,
  forzado, con borrado, `--mirror`, `--all` y `--tags`, y `gh pr merge`.
- Plantilla de fase: `> **Tipo:**` en la cabecera (código por defecto), los campos opcionales `Modo` y
  `Tarea externa`, las casillas `[humano]` en «Criterios de éxito» y la sección `## 10. Revisión`, fuera del
  RESULTADO, que escribe `/review`. Las plantillas citan `/plan-epic` y `/plan-phase` en vez de `/planning`.
- `.ai/RULES.md` queda como núcleo de innegociables (stack, alcance, contrato, zonas sensibles, verificación, lista
  negra y ámbitos), con `§Reglas por tema` como índice de `.ai/rules/`.
- Plantillas: la fase cita en su §2 la anterior con `sh bin/handoff.sh` y los temas de `.ai/rules/`; el RESULTADO
  enlaza la evidencia de las salidas largas y es el único reporte. Las citas a `.ai/PLANNING.md` y a las secciones
  que salieron de `CLAUDE.md` apuntan a las skills.
- `.claude/settings.json` permite `sh bin/handoff.sh` y `sh bin/measure-context.sh`.
- `.ai/RULES.md` deja de tener `{{RELLENAR}}`. La tabla `§Stack y versiones exactas` queda con el paquete y su
  nota; la versión de cada uno es del proyecto y vive en `.ai/project/DECISIONS.md`, contra `package.json`.
- `.ai/RULES.md`: la autenticación y las cabeceras del cliente, los idiomas, el tenant, el alcance adicional, las
  zonas sensibles del negocio y los ámbitos del dominio pasan a `.ai/project/` y aquí se citan.

### Al actualizar un proyecto que ya existe

`install.sh` no pisa archivos del proyecto, así que en uno que ya tiene `eslint.config.mjs`, `AGENTS.md` o
`CLAUDE.md` (create-next-app 16.3 crea los tres):

- `eslint.config.mjs`: añade `import layers from "./eslint.layers.mjs"` y `...layers`; el gate «capas» falla hasta
  que esté.
- `AGENTS.md` y `CLAUDE.md`: los del kit son los que valen. Si eran los de create-next-app, bórralos antes de
  instalar.
- Instala los paquetes nuevos de `.ai/RULES.md §Stack y versiones exactas` y corre `sh bin/contract.sh`.

## 1.x

La carpeta `nextjs/` del kit, copiada entera con `cp -Rn`. Se actualiza con `install.sh --upgrade --stack nextjs`.
