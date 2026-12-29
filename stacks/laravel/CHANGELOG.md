# Changelog — laravel

El stack Laravel: lo que añade al núcleo. Versiones con [SemVer](https://semver.org/lang/es/) y etiqueta
`laravel-vX.Y.Z` (README.md §Versiones y etiquetas). Lo más reciente, arriba.

## [4.4.0] — 2026-12-29

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.ai/rules/tests.md` (`§3 Prueba manual con /test-epic en local`): documenta incluir `X-Tenant-Id` en recetas `curl` de APIs multi-tenant/con espacios, comprobar `php artisan queue:work` y el transporte de correo local (Mailpit/Mailtrap) antes de probar correos o trabajos en segundo plano, y levantar la API con `php artisan serve --host=0.0.0.0` al probar desde otros dispositivos de la red local.

## [4.3.0] — 2026-12-19

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `tests/Architecture/ArchitectureTest.php`: chequeo estático con `token_get_all()` (corre en el gate `arquitectura`, también con `--fast`) que rechaza funciones globales sin `namespace` y clases/tipos nombrados declarados en `tests/**/*Test.php`, permitiendo closures locales y clases anónimas (#376, #370).

### Cambiado

- `.ai/rules/tests.md` (§1 Tests): ampliar la prohibición de funciones y constantes globales sin espacio de nombres en `*Test.php` para prohibir también clases declaradas en `*Test.php` (bajo `Pest --parallel` no se garantiza el orden de carga); cualquier clase o auxiliar compartido entre tests va con espacio de nombres a `tests/Support/` (#370).
- `.ai/rules/arquitectura.md` (§7 Al planificar): al tocar transformadores/esquema OpenAPI o añadir consultas (`with()`/`preload()`), buscar explícitamente los tests de invariantes de OpenAPI (`OpenApi*Test` / `tests/Feature/Contract/`) y de conteo de consultas (`DB::listen`/`getQueryLog`) para autorizarlos en §4/§7 e incluirlos en el §5 en `run-epic` (#377).

### Al actualizar un proyecto

- Si el proyecto aún tiene funciones globales sin `namespace` o clases nombradas dentro de `tests/**/*Test.php`, el gate `arquitectura` de `bin/verify.sh` lo marcará al subir: conviértelas en closures locales / clases anónimas o muévelas con `namespace` a `tests/Support/`.

## [4.2.0] — 2026-12-18

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.claude/settings.json`: permiso `Bash(sh bin/resume-state.sh*)` y hook `Stop` (`bin/hooks/on-quota-stop.sh`) para pausa/reanudación por cuota con `/pause` y `/continue` (núcleo 3.3.0).

## [4.1.1] — 2026-12-17

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.ai/rules/tests.md` (§1 Tests): regla de no declarar funciones ni constantes globales sin espacio de nombres en archivos de Pest; usar *closures* locales o auxiliares con espacio de nombres en `tests/Support/` (#365).

## [4.1.0] — 2026-12-13

Compatible con el núcleo `>=3.0.0 <4.0.0`.

### Añadido

- `.agents/rules/{arquitectura,rendimiento,tests}.md`: puentes de reglas por ruta (`trigger: glob`) equivalentes a `.claude/rules/` para Google Antigravity, sin coste de arranque.

## [4.0.0] — 2026-12-07

**Cambio rompedor:** requiere el núcleo `>=3.0.0 <4.0.0` (retirada de `ESPERA_EVIDENCIA` y de las casillas `[humano]`/`[entorno]`
de fase; `core/CHANGELOG.md` 3.0.0 trae la receta de migración). `.ai/templates/phase.template.md` ya no ofrece `[humano]` ni
`[entorno]`; la prueba a mano va a `/test-epic <NN-slug>`.

## [3.27.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `verify.conf`: `EPIC_RELAY_CONTEXT` y `EPIC_RELAY_TOOLS` piden un checkpoint (push)
y `/run-epic` sigue, en lugar de relevar la sesión (núcleo 2.61.0).

## [3.26.0] — 2026-12-06

Compatible con el núcleo `>=2.60.0 <3.0.0`. `bin/verify.sh --related <rev>`.

### Añadido

- `bin/verify.sh --related <rev>`: Pest no tiene un equivalente fiable de «los tests relacionados»: lo dice (`tests relacionados: no disponible en Laravel`) y los corre el verify completo. Implica `--fast`, no toca `MIN_TESTS` y un `<rev>` que no existe sale 2.


## [3.25.0] — 2026-12-06

Compatible con el núcleo `>=2.58.0 <3.0.0`. Lo que una fase de Laravel no ve hasta que ejecuta (§7 Al planificar) y `composer audit` en rojo en la base.

### Cambiado

- `.ai/RULES.md §Verificación del stack`: `composer audit` rojo en la base se arregla con `composer update <paquete>` sin `-w` ni `-W` (#334; la opción `--no-update-with-dependencies` del issue no existe en `composer update`).
- `.ai/rules/arquitectura.md §7 Al planificar`: una consulta más en un camino existente busca los tests que fijan su recuento (`DB::listen`, `getQueryLog`), y la pantalla del panel se busca por el campo que pinta (#318).
- `.ai/rules/arquitectura.md §7 Al planificar`: una ruta o un código de error nuevos listan las respuestas que el OpenAPI tiene que documentar, comprobadas con `jq -e` (Scramble no infiere el 404 de un interruptor, el 429 ni un 422 con código propio) (#343).
- `.ai/rules/arquitectura.md §7 Al planificar`: Pint pasa los nombres completos a `use`, así que un `grep` de un criterio busca el nombre corto y un cambio de estilo se prueba antes con `pint --test` en una copia (#333, #304).

## [3.24.0] — 2026-12-02

Compatible con el núcleo `>=2.58.0 <3.0.0` (trae la skill `/run-epic` y su contrato).

### Añadido

- `.ai/RULES.md §Ámbitos de commit`: `epic-<NN>` (arranque y reanudación de una épica `/run-epic`).
- `.ai/templates/epic-plan.template.md`: el campo opcional `> **Ejecución:** run-epic`.

## [3.23.0] — 2026-12-02

Compatible con el núcleo `>=2.57.0 <3.0.0` (trae `bin/perf-log.sh` y el hook `subagent-stop.sh`).

### Añadido

- `.claude/settings.json`: `allow` de `git push origin epic/*`, `git push -u origin epic/*` y `sh bin/perf-log.sh*`; hooks `SubagentStop` y `PostToolUseFailure`. Los `deny` no cambian.
- `.ai/project/verify.conf` (semilla): `EPIC_MAX_PHASES`, `EPIC_RELAY_CONTEXT`, `EPIC_RELAY_TOOLS`, `EPIC_REVIEW_MAX_FILES`, `EPIC_MAX_CODE_FILES` y `PERF_LOG`, con sus valores por defecto. Es del proyecto: `--upgrade` no lo toca, y sin las líneas valen esos mismos defaults.

## [3.22.0] — 2026-12-02

Compatible con el núcleo `>=2.56.0 <3.0.0` (trae `bin/review-route.sh` y el agente `medidor`).

### Añadido

- `.claude/settings.json`: `"Bash(sh bin/review-route.sh*)"` en el `allow`, para la segunda pasada de `/review` (núcleo 2.56.0).

### Al actualizar un proyecto

- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/review-route.sh*)"` al `allow`.

## [3.21.0] — 2026-11-30

Compatible con el núcleo `>=2.55.0 <3.0.0` (trae `bin/check-plan.sh`).

### Añadido

- `.claude/rules/{arquitectura,rendimiento,tests}.md`: puentes con `paths:` que hacen que Claude Code lea el tema de `.ai/rules/` al tocar un archivo de su ámbito. Una línea cada uno; el texto sigue en `.ai/rules/`.
- `.ai/rules/arquitectura.md §Al planificar`: el cast de un pivote de Eloquent y un trait sin usar frente a PHPStan, que salieron de `/plan-phase`.

### Cambiado

- `.claude/settings.json`: `allow` de `sh bin/check-plan.sh*`.

### Al actualizar un proyecto

- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/check-plan.sh*)"` al `allow`.
## [3.20.0] — 2026-11-30

Compatible con el núcleo `>=2.54.0 <3.0.0` (trae `bin/hooks/`).

### Cambiado

- `.claude/settings.json`: declara los hooks del núcleo (`guard-write`, `guard-bash`, `budget-tracker`, `phase-brief`), con el envoltorio `[ ! -f "$f" ] ||` para que una rama vieja sin `bin/hooks/` no bloquee las herramientas. Su `deny` suma `Edit(...)` de los secretos (`.env`, `.env.local`, `.env.production`, `.env.*.local`, `*.pem`, `*.key`, `id_rsa*`, `credentials.json`, `~/.ssh/**`) y del propio `.claude/settings.json` (es del kit: lo cambia `install.sh --upgrade`; `settings.local.json` sigue editable).
- `deny`: se retira `Read(./.env.testing)`: es un archivo versionado sin secretos, y ese `deny` impedía además editarlo.

### Al actualizar un proyecto

- Reinicia Claude Code y revisa los hooks en `/hooks`. Si el proyecto cambió su `settings.json`, copia a mano el bloque `hooks` y los `Edit(...)` nuevos del `deny`.

## [3.19.0] — 2026-11-29

Compatible con el núcleo `>=2.53.0 <3.0.0` (trae `bin/phase-context.sh`).

### Cambiado

- `.claude/settings.json`: permite `sh bin/phase-context.sh`, el briefing en frío de una fase (núcleo 2.53.0).

## [3.18.0] — 2026-11-29

Compatible con el núcleo `>=2.52.0 <3.0.0` (trae `bin/verify-lib.sh`).

### Cambiado

- `bin/verify.sh`, sobre `bin/verify-lib.sh`, en tres lotes: los gates baratos que sólo leen; PHPStan con `arquitectura`; y, en el completo, `dependencias` con la suite. PHPStan y la suite no comparten lote, ni corren dos Pest a la vez. La salida entera de la suite va al log del gate, y el conteo de tests y las entradas de `phpstan-baseline.neon` se sellan como métricas.
- La suite en paralelo, opcional: `PEST_PARALLEL=1` (o `PEST_PROCESSES=N`) en `.ai/project/verify.conf` corre `pest --parallel`. Pest sigue imprimiendo un solo «Tests:» con el total, así que el conteo se lee igual. `VERIFY_JOBS`, `PEST_PARALLEL` y `PEST_PROCESSES` del entorno del host viajan al contenedor de `VERIFY_SERVICE`.

### Al actualizar un proyecto

- `verify.conf` es del proyecto y `--upgrade` no lo toca: sin las líneas nuevas, la suite sigue en serie y `VERIFY_JOBS` es automático. Para activar la suite en paralelo, copia el bloque «VELOCIDAD» de la semilla. Necesita que el usuario de la base de `.env.testing` pueda crear y borrar bases (Laravel crea `<base>_test_<n>` por proceso desde `template1`); con PostGIS, una migración tiene que hacer `CREATE EXTENSION IF NOT EXISTS postgis`.

## [3.17.0] — 2026-11-27

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: al terminar en rojo, «Gates en rojo» repite la cola de cada gate que falló, justo antes de `❌ ROJO`, para que `| tail` enseñe todo lo que hay que arreglar sin repetir el verify (#299). En laravel, el gate `dependencias` imprime un aviso de `composer audit` por línea (paquete, versiones afectadas, título y enlace).

## [3.16.0] — 2026-11-24

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- `.ai/rules/arquitectura.md §6` (Forma de las respuestas): la regla del helper de columnas JSON-objeto ya no da por hecho uno que el kit no trae; la primera fase con un Resource así lo crea y lleva un criterio `grep` que lo comprueba (#285).

## [3.15.1] — 2026-11-22

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Corregido

- `.claude/settings.json` §deny: `Bash(git push *:*)` pasa a `Bash(git push *:**)`. Claude Code lee un `:*` final como la sintaxis antigua de prefijo, así que con el `*` de delante la regla se tomaba literal y no denegaba nunca un push con refspec (`git push origin HEAD:main`); con `--dangerously-skip-permissions`, donde sólo cuenta `deny`, ese push pasaba. `tests/structure.sh` comprueba ahora ese push y que ninguna regla acabe en `:*` con otro `*` delante.

## [3.15.0] — 2026-11-08

Compatible con el núcleo `>=2.44.0 <3.0.0`.

### Cambiado

- Sólo sube con el núcleo 2.44.0 (redacción de `phase/SKILL.md`, `phase/cierre.md` y `WORKFLOW.md`); el stack no cambia.

## [3.14.0] — 2026-11-08

Compatible con el núcleo `>=2.43.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sed -n`, `head`, `tail`, `wc` y `jq` (de sólo lectura).

## [3.13.0] — 2026-11-08

Compatible con el núcleo `>=2.42.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/close-phase.sh`.

## [3.12.0] — 2026-11-08

Compatible con el núcleo `>=2.41.0 <3.0.0`.

### Cambiado

- `.claude/settings.json` permite `sh bin/archive-memory.sh`.

## [3.11.0] — 2026-11-08

Compatible con el núcleo `>=2.40.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: el gate `docs` lanza `check-docs.sh --strict`, que salta las fases cerradas sin cambios; con
  `--all` o en la CI (`CI` definida) lanza `--strict --all`. Con `--fast`, `gitleaks` mira sólo los commits que la
  rama añade a `origin/main` (o `main`); el completo, el historial entero. Sin caché nueva: `phpstan` ya guarda la suya en el directorio temporal
  (plan 1h, fase 3).

## [3.10.0] — 2026-11-08

Compatible con el núcleo `>=2.39.0 <3.0.0`.

### Cambiado

- `bin/verify.sh`: tras un verde completo sella el código (`bin/verify-seal.sh`); si después sólo cambian documentos,
  corre `docs`, `protocolo` y `secretos` y lo dice en una línea. Nuevo `--all`, que fuerza todos los gates (plan 1h,
  fase 2; núcleo 2.39.0).

## [3.9.0] — 2026-11-08

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `sh bin/end-session.sh*` en el `allow` (plan 1h, fase 1; núcleo 2.38.0).

## [3.8.0] — 2026-11-04

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: `composer require *` pasa al `allow` (sale del `deny`; `composer remove*` se queda) (#230).
- `scripts/normalize-routes.php --write` escribe el baseline sin redirección, que el `allow` no cubre (#231).

## [3.7.0] — 2026-11-01

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `composer update *`, `composer install*` y `bash -c *` pasan al `allow` (#207); el
  STOP & ASK antes de actualizar sigue en `.ai/WORKFLOW.md §Dependencia nueva`.


## [3.6.0] — 2026-10-31

Compatible con el núcleo `>=2.32.0 <3.0.0`.

### Añadido

- `.claude/settings.json`: `Bash(sh bin/session-tokens.sh*)` en el `allow` (núcleo 2.32.0).

## [3.5.0] — 2026-10-31

Compatible con el núcleo `>=2.31.0 <3.0.0`.

### Añadido

- `.ai/templates/phase.template.md`: la subsección «Ver en staging» del RESULTADO (núcleo 2.31.0).

## [3.4.1] — 2026-10-30

Compatible con el núcleo `>=2.29.0 <3.0.0`. Con el núcleo 2.30.0, el tope de una fase pasa a unos 20 archivos.

### Cambiado

- `.ai/templates/phase.template.md` (§7): el ejemplo de excepción dice «~20 archivos de código», el tope nuevo del
  núcleo 2.30.0.

## [3.4.0] — 2026-10-28

Compatible con el núcleo `>=2.29.0 <3.0.0`: **sube el mínimo** (era `>=2.21.0`).

### Añadido

- `.ai/templates/phase.template.md`: el comentario de «Criterios de éxito» nombra la casilla `[entorno]`, que sólo
  entiende el guardián del núcleo 2.29.0 (#185).

## [3.3.0] — 2026-10-28

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Añadido

- `.claude/settings.json`: `allow` de `gh api -X PATCH repos/*/pulls/* -F body=@.ai/epics/*`, la alternativa de
  `phase/cierre.md §Entrega` cuando `gh pr edit` falla. Acotada al cuerpo desde un archivo de la fase: no deja cerrar
  un PR ni cambiar su rama base (#189).

## [3.2.0] — 2026-10-28

Compatible con el núcleo `>=2.21.0 <3.0.0`: no cambia.

### Corregido

- `.github/workflows/verify.yml`: lo lanzado a mano (`workflow_dispatch`, que es el plan B de `bin/signoff.sh`) acababa
  en verde y el PR seguía BLOCKED sin checks, porque el resultado de un `workflow_dispatch` no es del commit. Ahora
  el último paso publica el status `verify` en `github.sha` (`permissions: statuses: write`), también en rojo, sólo
  en esa ejecución a mano: la semanal sobre `main` no firma ningún PR (#179).

## [3.1.0] — 2026-10-27

Compatible con el núcleo `>=2.21.0 <3.0.0`.

### Añadido

- `.claude/settings.json` permite `git worktree list*`, que el núcleo 2.24.0 usa para saber si la rama de la fase está
  sacada en otro worktree (#171).
- `.ai/rules/tests.md`: qué hacer si el worktree de una sesión no trae `vendor/` (copiarlo y `composer dump-autoload`,
  nunca enlazarlo) y `.claude/settings.json` permite `cp -r */vendor vendor` (#170).

## [3.0.1] — 2026-10-21

Compatible con el núcleo `>=2.21.0 <3.0.0`: el comentario de la plantilla remite a §Fricciones del protocolo.

### Cambiado

- `.ai/templates/phase.template.md` («Qué mejorarías del protocolo»): las fricciones se anotan al ocurrir y al cerrar
  se envían al kit, sin retro (núcleo 2.21.0).

## [3.0.0] — 2026-10-21

Compatible con el núcleo `>=2.20.0 <3.0.0`: necesita su `bin/signoff.sh`.

### Cambiado

- `.github/workflows/verify.yml` ya no corre en cada PR: el check `verify` lo firma `bin/signoff.sh` con el verify
  completo en la sesión. Corre cada lunes sobre `main` (`schedule`) y a mano (`workflow_dispatch`), que es lo que
  lanza la firma cuando no puede publicar el status. `runs-on: ubuntu-24.04` fijo.
- `.claude/settings.json`: permite `sh bin/signoff.sh` y deniega `gh api` sobre `statuses` y `check-runs`. La firma
  sólo la publica el script, después del verify.

### Al actualizar un proyecto

- Antes de fusionar el PR del upgrade, el ruleset de `main` con el check `verify` sin origen fijo (núcleo 2.20.0).

## [2.7.1] — 2026-10-19

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/templates/phase.template.md` (§7): el comentario de excepciones dice «~10 archivos de código», igual que
  `plan-phase/SKILL.md §Reglas de corte` del núcleo 2.16.0.

## [2.7.0] — 2026-10-18

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/rules/arquitectura.md §Por funcionalidad`: el ejemplo de `make:enum` pasa a `make:enum
  Listings/ListingStatus --string`. `make:enum` ya antepone `Enums/`, y el ejemplo anterior
  (`make:enum Enums/Listings/ListingStatus --string`) creaba `app/Enums/Enums/` (#118).
- `.ai/rules/arquitectura.md §Tipado estricto y Value Objects`: una migración o una factoría nuevas llevan
  `declare(strict_types=1)`; no están en la excepción del esqueleto de Laravel. El revisor marcó bloqueante (B2)
  unas migraciones y factorías sin él, por la ambigüedad de la regla (#119).
- `.ai/rules/tests.md §Tests`: el cliente de test también conserva el usuario autenticado entre peticiones; con
  dos usuarios en peticiones sucesivas, se llama a `auth()->forgetGuards()` entre ellas. Sin esto, la segunda
  petición se contó con el primer usuario y un test de límite de tasa vio un 429 donde esperaba un 201 (#126).

## [2.6.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.ai/templates/phase.template.md`: el RESULTADO tiene un encabezado nuevo, «Entorno local», entre «Archivos tocados
  realmente» y «Verificación»: lo que la persona cambia en su `.env` local si la fase cambia `.env.example`. Lo pide
  el chequeo «entorno» del núcleo (`phase/cierre.md §Cierre de fase`, #73).

### Al actualizar un proyecto

- Cada fase sin cerrar (`LISTA_PARA_EJECUTAR`, redactada por adelantado) escrita con la plantilla anterior necesita
  el encabezado `### Entorno local` en su RESULTADO, entre «Archivos tocados realmente» y «Verificación», con el
  comentario de la plantilla: el guardián lo pide a toda fase viva, y sin él `bin/protocol-upgrade.sh` para con «el
  guardián falla tras el upgrade». Se añade en la rama del upgrade. Las `HECHA` no cambian.

## [2.5.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/sync-main.sh*`, la vuelta a la rama base tras un merge del núcleo
  2.7.0. El script no fusiona ni empuja: `gh pr merge` y el push a `main` siguen denegados.

## [2.4.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/protocol-upgrade.sh*`, el upgrade del protocolo del núcleo 2.6.0. Es el
  único permiso nuevo: `gh pr merge` y el push a `main` siguen denegados.
- `.ai/project/verify.conf` (semilla): `PROTOCOL_AUTO_MERGE=minor`, la política de fusión de
  `bin/protocol-upgrade.sh`. Una semilla no llega a un proyecto que ya existe: sin la línea, vale `minor`.

## [2.3.0] — 2026-10-13

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `sh bin/protocol-feedback.sh*`, que la retro del núcleo ejecuta para subir sus
  filas al kit (`phase/cierre.md §Retro del protocolo`, #64).
- `bin/verify.sh`, gate «estilo»: Pint corre con `env -i PATH="$PATH" HOME="$HOME"`. Saca JSON en cuanto su
  `laravel/agent-detector` ve la variable de un agente (`AI_AGENT`, `CLAUDECODE`…), y ni `PAO_DISABLE` ni
  `--format=txt` lo evitan; sin entorno sale en texto, como en la CI (#37).

## [2.2.0] — 2026-10-12

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `git pull --ff-only*`, que pide el núcleo para traer la rama base antes de crear
  la rama de una fase (`phase/SKILL.md §Rama de la fase`, #50).

## [2.1.0] — 2026-10-11

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Cambiado

- `.claude/settings.json`: permite `gh pr edit *`, que usa la retro del núcleo para la sección «Protocolo» del PR
  (#30), y `Edit(./.ai/project/verify.conf)`, para que el cierre suba la baseline aunque el modo auto de Claude Code
  lo tome por saltarse la CI (#26). El kit comprueba que cada orden de `phase/cierre.md §Entrega` encaja con estos
  patrones.
- `.ai/rules/tests.md §Tests`: el cliente de test de Laravel pone `Accept-Language`, `Accept`, `User-Agent` y la IP
  por defecto, y un test que depende de una de ellas la fija (#23); y la orden de Pest para la evidencia,
  `PAO_DISABLE=1 ./vendor/bin/pest … --colors=never`, que `.claude/settings.json` permite (#33).
- `.ai/rules/arquitectura.md §Tipado estricto y Value Objects`: `strict_types` en todo archivo nuevo o tocado salvo
  los del esqueleto de Laravel, que lo llevan cuando una fase los toca enteros, como ya hacía
  `tests/Architecture/ArchitectureTest.php` (#27).
- `.ai/templates/phase.template.md`: el comentario de «Qué mejorarías del protocolo» pide anotar cada fricción
  cuando ocurre, con su evidencia; la retro la completa después de la entrega (núcleo,
  `phase/cierre.md §Retro del protocolo`). El encabezado no cambia (#29).
- `.ai/RULES.md §Lista negra` y `.ai/rules/arquitectura.md` (§1.1): los textos para el usuario van siempre en las
  traducciones y, con los slugs públicos y los datos semilla, en el idioma de `.ai/project/CROSS-CUTTING.md §Idiomas`,
  no en español. El ejemplo de Value Object de `.ai/rules/arquitectura.md` lanza su excepción con una clave de
  traducción (`orders.invalid_quantity`), como pide §1.1, y no con un texto escrito.
- Todos los proyectos usan PostgreSQL, y PostGIS es opcional: `.ai/rules/tests.md` y los comentarios de
  `.github/workflows/verify.yml` y de `.env.testing` (semilla) dicen «PostgreSQL». La CI sigue con la imagen
  `postgis/postgis`, que trae la extensión para el proyecto que la activa con una migración.

### Al actualizar un proyecto

Nada obligatorio: cambian la redacción de las reglas y dos comentarios. `.env.testing` es del proyecto y el upgrade
no lo toca.

## [2.0.0] — 2026-10-06

Compatible con el núcleo `>=2.0.0 <3.0.0`.

### Añadido

- Contrato OpenAPI: `bin/contract.sh` lo genera desde el código con dedoc/scramble (`php artisan scramble:export`)
  en `docs/contract/openapi.json`, la misma ruta de la copia que usa Next.js, y con `--check` es el gate «contrato» de
  `bin/verify.sh`. El título y el servidor del documento se fijan con `CONTRACT_APP_NAME` y `CONTRACT_APP_URL` de
  `.ai/project/verify.conf`, para que no cambien con el `.env`. `dedoc/scramble` entra en `RULES.md §Stack y
  versiones exactas`. El baseline de rutas se mantiene. La semilla de `docs/contract/openapi.json` es la de un
  proyecto sin rutas de API: en uno que ya las tiene, el gate falla hasta que se genera con `sh bin/contract.sh`.
- Errores RFC 9457, como semillas: `App\Exceptions\ApiException` (`errorCode`, contexto y status) y
  `App\Http\ProblemDetails`, que responde `application/problem+json` con `type`, `title`, `status`, `detail` y la
  extensión `code`, y no reporta las `ApiException` 4xx. Se registra en `bootstrap/app.php`
  (`ProblemDetails::register($exceptions)` dentro de `withExceptions`), que es del proyecto.
  `tests/Feature/Contract/ProblemDetailsTest.php` verifica la forma.
- `tests/Architecture/ProjectArchitectureTest.php` (semilla): las reglas de arquitectura propias del proyecto, aparte
  de las del kit, que siguen protegidas.
- `.env.testing` (semilla): la suite contra PostgreSQL con PostGIS (base de datos `testing` en `127.0.0.1:5432`), sin
  secretos; `APP_KEY` se genera con `php artisan key:generate --env=testing`. El workflow del stack añade el servicio
  `postgis/postgis:17-3.5` y `pdo_pgsql`, y genera esa clave si está vacía.
- `.github/workflows/verify.yml`: la CI del proyecto, que corre `bin/verify.sh` completo en cada PR con todo el
  historial (los gates «protocolo» y «secretos» lo necesitan) y gitleaks en versión fija.
  La versión de PHP sale de `.php-version`.
- `bin/verify.sh`, gates «protocolo», «secretos» y «dependencias» (`composer audit`). «secretos» corre `gitleaks git`
  sobre el historial, también con `--fast`, y falla si falta gitleaks; «dependencias» va sólo en el verify completo,
  porque consulta la red.
- `.ai/project/verify.conf` (semilla): la baseline, `VERIFY_SERVICE` y `COMPOSE_CMD`, que salen de `bin/verify.sh`.
- `stack.json`: nombre, versión, rango compatible del núcleo, archivos que aporta y gates de su `bin/verify.sh`.
- `.ai/rules/`: las reglas por tema que la fase cita cuando las toca: `arquitectura.md` (estructura de `app/`,
  Actions, Value Objects, contratos, PHP 8.4+ y forma de las respuestas), `tests.md` (con la exploración local) y
  `rendimiento.md` (rendimiento, caché y colas).

### Cambiado

- `.ai/RULES.md §Lista negra`: el código va en inglés (nombres, tablas, rutas, claves de traducción, códigos de error,
  logs, tests y comentarios) y con los términos de `.ai/project/GLOSSARY.md`. En español quedan los textos para el
  usuario, los slugs públicos y los datos semilla. Los ejemplos de las reglas pasan a inglés
  (`app/Actions/Listings/PublishListing`), y también las semillas de código y sus tests.
- El mensaje de una `ApiException` es una clave de traducción (`listings.not_found`): `ProblemDetails` la traduce al
  escribir `detail`, con el contexto escalar como parámetros, y pasa también por el traductor sus textos fijos.
- Estructura estándar de Laravel con la lógica de negocio por funcionalidad (`.ai/rules/arquitectura.md §Arquitectura
  objetivo`): lo del framework en su sitio, la lógica de negocio en su carpeta por tipo y, cuando una funcionalidad
  tiene varias clases, en una subcarpeta con su nombre, el mismo en todas las carpetas. Las clases se crean con los
  `make:` de artisan. Sin módulos.
- Las Actions se llaman `{Verbo}{Sustantivo}`, sin el sufijo `Action`. Ninguna prueba lo exige: las que ya lo
  llevan siguen pasando.
- `tests/Architecture/ArchitectureTest.php`, por capas: la lógica de negocio (Actions, Services, Value Objects,
  Contracts, Data, Enums) no usa la capa HTTP (`App\Http`, `Illuminate\Http` salvo `Illuminate\Http\Client`,
  `Illuminate\Routing`) y los modelos no usan Actions, Services ni HTTP. Una regla por namespace y una expectativa por
  `arch()`: con varios namespaces, Pest 5 da la regla por buena si uno no existe, y `->ignoring()` sólo vale para la
  última expectativa. Las Actions de Laravel Fortify (`App\Actions\Fortify`) quedan fuera.
- `bin/verify.sh`: el gate «arquitectura» corre también en el verify completo. Antes se daba por hecho que iba en la
  suite, pero las suites del `phpunit.xml` de Laravel son Unit y Feature, y no corría nunca. El gate «suite» falla si
  `phpunit.xml` fija `DB_CONNECTION` o `DB_DATABASE`, como hace el del esqueleto con SQLite en memoria. «dependencias»
  pasa a `composer audit --no-dev`, como Next.js. `PAO_DISABLE=1`: laravel/pao, que trae el esqueleto, cambia la
  salida de Pest, PHPStan y Pint por JSON cuando detecta un agente.
- `.ai/RULES.md §Alcance`: lo no listado queda fuera. La lista suma `bootstrap/app.php`, comandos, jobs, eventos y
  listeners, policies, Filament, factories, seeders y todas las rutas.
- `.ai/rules/tests.md`: la suite corre contra PostgreSQL con PostGIS. `.ai/rules/arquitectura.md` deja de citar MySQL.

- `bin/verify.sh` es entero del kit: lee la configuración del proyecto de `.ai/project/verify.conf` y falla si no
  existe.
- `phpstan.neon` y `docs/README.md` pasan de `files` a `seed`: son del proyecto, el upgrade no los toca y el gate
  «protocolo» no los protege.
- `.claude/settings.json`: permite `git push [-u] origin phase/*`, `git fetch`, `gh pr create|view|checks|list`,
  `composer audit`, `gitleaks git` y `sh bin/check-protocol.sh`; bloquea el push a `main`, con `:` en el refspec,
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
  nota; la versión de cada uno es del proyecto y vive en `.ai/project/DECISIONS.md`, contra `composer.json`.
- `.ai/RULES.md`: la autorización (`§Autorización`), el alcance adicional, las zonas sensibles del negocio y los
  ámbitos del dominio pasan a `.ai/project/` y aquí se citan.

**Al actualizar un proyecto:** borra de `phpunit.xml` las líneas `DB_CONNECTION` y `DB_DATABASE`; registra
`ProblemDetails` en `bootstrap/app.php` o, si el proyecto ya tiene su `ApiException` y su envelope de error, adapta
las semillas o retíralas en una fase con `Contrato HTTP: CAMBIO AUTORIZADO`; y genera `docs/contract/openapi.json`
con `sh bin/contract.sh`. Un proyecto nuevo de Laravel trae su `AGENTS.md` y su `CLAUDE.md`: se borran antes de
instalar, porque son los del kit.

## 1.x

La carpeta `laravel/` del kit, copiada entera con `cp -Rn`. Se actualiza con `install.sh --upgrade --stack laravel`.
