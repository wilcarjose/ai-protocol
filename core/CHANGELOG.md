# Changelog — core

El núcleo del protocolo: lo que es igual en todos los stacks. Versiones con [SemVer](https://semver.org/lang/es/) y
etiqueta `core-vX.Y.Z` (README.md §Versiones y etiquetas). Lo más reciente, arriba.

## [3.10.0] — 2026-12-30

Añade la skill `/fix-epic <NN-slug>` para encadenar en una sola sesión, una sola rama `epic/<MM-slug-fixes>` y un solo PR la recolección de la revisión (`## Revisión de la épica` + filas abiertas de `.ai/BACKLOG.md`), la planificación de la épica de corrección en modo `run-epic` y su ejecución completa.

### Añadido

- `.claude/skills/fix-epic/SKILL.md`: nueva skill manual (`disable-model-invocation: true`) que busca la última `## Revisión de la épica` de `<NN-slug>` y sus filas `Revisión de la épica <NN>` en `.ai/BACKLOG.md`, agrupa preguntas sólo si hay decisiones reales (hallazgos **M** no relacionados, cambios de contrato HTTP, ámbito dudoso), planifica `<MM-slug-fixes>` con `Ejecución: run-epic` (sin PR separado de planificación) y la ejecuta con `phase-runner` siguiendo `/run-epic`.

### Cambiado

- `CLAUDE.md`, `README.md`: anuncian `/fix-epic <NN-slug>`.
- `.claude/skills/review-epic/SKILL.md`: en `§4` (opción **a)**) y `§5`, ofrece `/fix-epic <NN-slug>` como alternativa todo-en-uno frente a `/plan-epic` + `/run-epic`.
- `.claude/skills/pause/SKILL.md`, `.claude/skills/continue/SKILL.md` y `bin/hooks/on-quota-stop.sh`: reconocen el flujo `fix-epic` al pausar/retomar por cuota.

## [3.9.0] — 2026-12-29

Mejoras a `/test-epic` basadas en sesiones reales de prueba manual (móvil y web): arranque local guiado, detección previa del entorno, recetas de datos en tiempo real por bloque, pasos opcionales omitibles y revisión de la consola del servidor local al cierre.

### Cambiado

- `.claude/skills/test-epic/SKILL.md`:
  - Lee `.ai/rules/tests.md` al iniciar para aplicar las comprobaciones locales y particularidades del stack.
  - Exige contar exactamente los pasos y bloques antes de anunciarlos y marcar pasos opcionales (p. ej. accesibilidad con lector de pantalla) como `(opcional — Omitir)` desde el inicio.
  - Convierte `§3` en **Paso 0 — Entorno y preparación**: detección previa en sólo lectura (servicios/contenedores, migraciones, puertos, existencia de `.env` **sin leerlo**), prohibición explícita de leer `.env` (pedir sólo variables no sensibles o dar una orden filtrada sin claves), propuesta de entorno por defecto confirmable con un solo «Sí», guía de arranque local y preferencia por recetas ejecutables en tiempo real (incluidas cuentas sin permisos para estados vacíos) frente a seeders permanentes obsoletos.
  - En `§4 El bucle`: guía proactiva de datos previos entregando la receta ejecutable junto con cada bloque que la necesite, manteniendo el formato compacto `1 Ok, 2 Falla: motivo` y añadiendo `Omitir` para pasos opcionales.
  - En `§5`, `§6` y `§7`: añade revisión al cierre de avisos/errores de consola del servidor local para clasificarlos y llevarlos a `.ai/BACKLOG.md` (origen `/test-epic <NN-slug>, consola`), y registra `n omitidos` en `evidence/test-session-*.md`.
- `docs/runbooks/test-epic.template.md`: promueve la preparación a una sección reutilizable `## Preparación` (arranque local, cuentas/roles con hueco configurable para parámetros de dominio/país y recetas de datos en tiempo real) e incluye el ejemplo de paso `(opcional — Omitir)`.

### Al actualizar un proyecto

- `docs/runbooks/test-epic.template.md` es una semilla (`seed`): `install.sh --upgrade` no la sobrescribe en proyectos ya instalados. Si quieres aprovechar la nueva sección `## Preparación` y el formato `(opcional — Omitir)`, copia esos bloques desde la plantilla del kit.

## [3.8.0] — 2026-12-22

Optimizaciones de consumo de tokens en planificación y ejecución, y correcciones de telemetría detectadas en la auditoría real de `base-api` (42–44), `base-web` (45–48) y `base-app` (12–17).

### Añadido

- `.claude/skills/plan-phase/checklist.md`: extrae el anexo de viñetas de medición de `plan-phase/SKILL.md §Antes de dar el plan por listo` sin perder ninguna regla, para leerlo una sola vez al cerrar el borrador (o delegar los `grep` a `explorer`).

### Cambiado

- `.agents/agents/phase-runner.md`, `.claude/agents/phase-runner.md`, `.claude/skills/run-epic/SKILL.md`, `.claude/skills/plan-epic/SKILL.md` y `.claude/skills/phase/SKILL.md`: usan `sh bin/phase-context.sh --compact` por defecto (antes sólo `run-epic/fase.md` lo pedía, con 0 % de adopción real en sesiones post-3.6.0) y `phase-runner` evita relecturas redundantes de `STATE.md`, `phase-<FF>.md` o `schema.d.ts`.
- `.claude/skills/plan-phase/SKILL.md`: reduce su tamaño inicial a la mitad moviendo el anexo de medición a `checklist.md` (mantiene todos los encabezados, citas y referencias cruzadas).
- `.claude/skills/plan-epic/SKILL.md`: prohíbe leer enteros `ROADMAP*.md`, `CONTRACT.md`, `FEATURES.md` y `GLOSSARY.md` (siempre `grep` o rango de líneas) y recomienda agrupar preguntas a la persona al inicio para evitar invalidaciones de caché implícita en Antigravity tras pausas ≥55–60 s.
- `.claude/skills/run-epic/SKILL.md`: recomienda correr `/run-epic` en **Medium** (no **High**) en épicas `*-corrections` o acotadas, y pedir al `reviewer` `git diff --stat` primero antes del diff por archivo.

### Corregido

- `bin/perf-log.sh`: acorta la ventana de gracia de atribución de `phase-runner` de `close + 300 s` a `close + 30 s` y exige que el runner haya empezado antes (o en) el commit `close` de esa fase, evitando que la fase anterior absorba los ejecutores de la siguiente.
- `bin/hooks/budget-tracker.sh` (`perf_close_t0`): en Antigravity detecta también `exitCode`/`exit_code` distinto de cero y `status: "ERROR"|"FAILED"` (además de `error`), no sólo `json_str error`.

## [3.7.0] — 2026-12-22

### Añadido

- `.claude/skills/plan-phase/SKILL.md` (`§Antes de dar el plan por listo`): en entregables que encadenan «mutar una lista → seleccionar el elemento actualizado», comprobar si el proveedor de selección lee una lista de un estado o cierre de render previo e incluirlo en `§4 Modificar` (#384).
- `.claude/skills/review-epic/SKILL.md` (`§4` y `§5`): al elegir la opción **a)** (épica de corrección), anotar en `.ai/STATE.md §Bloqueo activo` el siguiente paso y sus filas de backlog (conservando `**Ninguno.**` delante y sin citar ids `D<n>`, por `bin/check-docs.sh`), incluir `.ai/STATE.md` en los archivos editables y en el commit, e imprimir el `/plan-epic` sugerido en el cierre (#385).
- `.claude/skills/plan-epic/SKILL.md` (inicio): sin argumentos ni épica activa, leer `## Revisión de la épica` de la última épica `CERRADA` de `.ai/STATE.md §Mapa de fases`; si eligió opción **a)** y sus filas `Revisión de la épica <NN>` siguen abiertas sin `Destino`, proponer esa épica de corrección antes de preguntar (#386).

### Cambiado

- `.claude/skills/plan-phase/SKILL.md` (`§Antes de dar el plan por listo`): amplía la regla de `#379` al cerrar filas de `.ai/BACKLOG.md` para incluir `.ai/STATE.md` si la fila es de un repo hermano y exigir que los `grep` de `| cerrado` de §5 apunten a `.ai/archive/BACKLOG.md` y no a `.ai/BACKLOG.md` (#387).
- `.claude/skills/run-epic/fase.md` (`§Modo fase`, paso 4): amplía la nota de `#371` para incluir scripts de `bin/` con tests fuera de `tests/bin/<script>.test.*` (o en un stack sin `--related`) (#388).
- `.claude/skills/plan-phase/SKILL.md` (`§Antes de dar el plan por listo`): amplía la regla de cambios en funciones existentes para incluir cuando se añade o endurece validación de esquema en tiempo de ejecución y exigir buscar sus llamadores, mocks y fixtures en `tests/` (#389).

## [3.6.0] — 2026-12-20

### Corregido

- `.claude/skills/run-epic/SKILL.md` (`§Revisión`) y `.claude/skills/run-epic/fase.md` (`§Modo arreglo`): cuando un bloqueante de la revisión de tramo apunta a archivos creados en una fase anterior que están en «No tocar» de la fase actual, el orquestador lanza el `phase-runner` en modo `arreglo` contra la fase propietaria de esos archivos (o con la excepción explícita), evitando choques con `guard-write.sh` y `STOP & ASK` innecesarios (#381).
- `.claude/skills/plan-phase/SKILL.md` (`§Criterios de éxito`): cuando una fase crea o modifica un spec E2E y el runner lo soporta, el criterio de §5 se escribe directamente con `--repeat-each=5` para verificarlo en la primera pasada (#382).
- `bin/session-tokens.sh`: en Antigravity, `agy_subagents()` sólo enlaza subagentes reales de `invoke_subagent` (no UUIDs leídos en `evidence/epic-tokens.txt` o salidas de consola), y la clave de deduplicación incluye `created_at` y contadores de tokens para no descartar turnos distintos que comparten `step_index`.
- `bin/hooks/budget-tracker.sh`: baja el umbral por defecto `AGY_BUDGET_MAX_CONTEXT` de `450000` a `160000` para avisar antes de llegar a contextos de 200k–320k en Antigravity.
- `bin/phase-context.sh`: añade `--compact` (mantiene las filas de la épica y sustituye las listas ajenas de `BACKLOG.md` y del índice de decisiones archivadas por su recuento, evitando el truncamiento de ~10KB en Antigravity) y `--out <ruta>` (escribe la salida completa en archivo).
- `.agents/agents/reviewer.md`, `.claude/agents/reviewer.md`, `.claude/skills/run-epic/SKILL.md`, `.claude/skills/run-epic/fase.md` y `.claude/skills/plan-epic/SKILL.md`: reduce la carga de contexto en Antigravity (diffs por archivo en `reviewer` sin releer `WORKFLOW.md`/`RULES.md` completos ni `steps/*/output.txt`; revisión secuencial sin `reviewer` en paralelo; sin lanzar `phase-runner` de la fase siguiente en el mismo turno que un reintento tras `ROJO`; orquestador ligero `<50k`; `phase-context.sh --compact` en `fase.md`; lectura selectiva de `GLOSSARY.md` y `ROADMAP*.md` en `plan-epic`).

## [3.5.0] — 2026-12-20

### Añadido

- `bin/hooks/phase-brief.sh`: al iniciar sesión (`SessionStart`, no en `--resumen` ni en subagentes `sub:*`), si existe `.git/phase-runtime/resume.md` (también fuera de ramas de trabajo, p. ej. planificación en `main` o `chore/plan-*`), emite un aviso breve indicando que hay un relevo guardado y que ejecute `/continue` (en Antigravity con `metadata.user_markdown` en `injectSteps`, y en Claude Code al inicio del brief o como aviso solo).

### Corregido

- `bin/hooks/on-quota-stop.sh`: prefiere `transcript.jsonl` (compacto) sobre `transcript_full.jsonl` al guardar `--transcript` en `resume.md`, y aplica antirrebote `<= 60` s para `source: hook-stop` en el mismo `HEAD` para evitar filas `quota` duplicadas en `perf-*.tsv` ante múltiples `429` encadenados.

### Cambiado

- `.claude/skills/continue/SKILL.md` (§1 punto 3): ante `source: hook-stop`, leer las últimas ~40 líneas del `transcript` también en `/run-epic` y `/phase` (no solo en `/plan-epic` / `/plan-phase`).
- `.claude/skills/pause/SKILL.md` y `docs/modos.md` (§Pausa por cuota): documentar que en Google Antigravity el aviso preventivo al 90 % no aplica (solo `on-quota-stop.sh` al ocurrir el `429`) y que para ejecutar `/pause` manualmente con subagentes activos hay que detener/cancelar el turno primero.
- `.claude/skills/plan-phase/SKILL.md` (§Antes de dar el plan por listo): cuando una fase declara resolver una fila de `.ai/BACKLOG.md`, exigir `.ai/BACKLOG.md` y `.ai/archive/BACKLOG.md` en «Modificar» y un criterio verificable en §5 de que la fila salió del backlog al cerrar la fase (#379).

## [3.4.0] — 2026-12-19

### Cambiado

- `.claude/skills/run-epic/fase.md` (§Modo `fase`, paso 4): al cambiar un módulo, hook, contexto o componente compartido que otros tests montan, correr también la suite de las carpetas consumidoras antes de cerrar una fase intermedia con `--fast --related` (#371).
- `.claude/skills/review-epic/SKILL.md` (§1.4): para épicas `Ejecución: run-epic` fusionadas con squash en un solo commit, localizar el commit de squash (`git log --oneline -- .ai/epics/<NN-slug>/epic-plan.md`) y usar `<squash>^..<squash>` como alcance del diff en lugar de buscar un `chore(phase-<NN>-<FF>): start` inexistente (#372).
- `.claude/skills/run-epic/SKILL.md` (§Bucle de fases), `.claude/skills/run-epic/fase.md` (§Modo `fase`, paso 7), `.agents/agents/phase-runner.md` (§Fronteras) y `bin/verify-lib.sh`: evitar `phase-runner` concurrentes tras `ROJO`/`STOP` (comprobar `manage_subagents(Action: "list")` y matar el runner activo antes de relanzar o avanzar, rastrear el `conversationId` activo e ignorar mensajes tardíos, exigir cierre inmediato del turno tras `STOP`/`ROJO` y añadir lock POSIX por worktree en `bin/verify-lib.sh`) (#375).
- `.claude/skills/plan-phase/SKILL.md` (§Antes de dar el plan por listo): en épicas `Ejecución: run-epic`, incluir además en el §5 de la fase los tests existentes que fijan una cifra o invariante que la fase mueve, para que no salten tarde en el verify completo de la última fase (#377).

## [3.3.0] — 2026-12-18

Pausa ordenada por límite de cuota (5 h / semanal / `429 RESOURCE_EXHAUSTED`) y reanudación en sesión nueva con `/continue` (dual-harness: Google Antigravity y Claude Code).

### Añadido

- `bin/resume-state.sh`: CLI POSIX (`save`, `show`, `clear`, `quota-update`) que guarda y contrasta el relevo efímero de pausa en `.git/phase-runtime/resume.md` (fuera del árbol versionado; nunca ensucia PRs), autodetecta el flujo si no existe archivo y lee `rate_limits` del `statusLine` de Claude Code sin depender de `jq`.
- `bin/hooks/on-quota-stop.sh` y hook `Stop` en `.agents/hooks.json`: red de seguridad determinista (0 tokens) que guarda `resume.md` con ruta del transcript ante cierres por `429` / `RESOURCE_EXHAUSTED` / límite de cuota o tope de presupuesto, sin pisar un relevo recién escrito por la IA ni activarse en subagentes.
- `.claude/skills/pause/SKILL.md` (`/pause`) y `.claude/skills/continue/SKILL.md` (`/continue`): skills bajo demanda (`disable-model-invocation: true`, expuestas también en Antigravity vía `.agents/skills.json`) para pausar limpiamente y retomar en sesión nueva `/run-epic`, `/phase`, `/plan-epic`, `/plan-phase` y `/review` desde el paso exacto.

### Cambiado

- `bin/hooks/budget-tracker.sh`: detección preventiva de cuota de cuenta (5 h y 7 d, `QUOTA_PAUSE_5H=90` / `QUOTA_PAUSE_7D=95`) con antirrebote de 5 min en todas las ramas (incluida planificación en `main` / `chore/plan-*`), sin afectar el conteo de presupuesto de fase ni añadir procesos cuando no hay caché de cuota.
- `.claude/skills/{run-epic,phase,plan-epic,review}/SKILL.md`, `CLAUDE.md` y `docs/modos.md`: protocolo explícito ante `429` en subagentes (guardar estado y recomendar pausar para `/continue` antes de degradar a la misma sesión), pausa durante planificación y documentación del puente `statusLine`.

## [3.2.2] — 2026-12-17

### Corregido

- `bin/hooks/lib.sh` (`allow_exit`): vuelve a salir con código `0` y stdout vacío en `PreToolUse` (`guard-write.sh`, `guard-bash.sh`) para Antigravity en lugar de emitir `{}` (que Antigravity interpretaba como `allowTool: false`, denegando toda llamada a herramienta con motivo vacío).

## [3.2.1] — 2026-12-17

### Corregido

- `bin/hooks/lib.sh` (`agy_session_role`): en transcripts reales de Antigravity el subagente no incluye el texto de `.agents/agents/*.md`, sino `[Message] ... sender=<PARENT_UUID>` y el encargo del padre. Ahora extrae `PARENT_UUID` de `sender=<UUID>` (con respaldo en `agy-last-main-sid`), lee el transcript del padre (`agy-transcript-$PARENT_UUID`, prefiriendo `transcript.jsonl` si coexiste con `transcript_full.jsonl`) y resuelve con `awk` POSIX el `TypeName` del `invoke_subagent` que creó a `$SID` (`phase-runner`, `reviewer`, `explorer`, `medidor`), manteniendo respaldo por firmas del prompt inicial (`modo: fase`/`modo: arreglo`, `revisión:` + `base:`) y los encabezados sintéticos. Así `guard-bash.sh` §4 bloquea escrituras en `reviewer`/`explorer` reales y `budget-tracker.sh` cierra `perf_close_t0` para `phase-runner`.

## [3.2.0] — 2026-12-17

Correcciones de seguridad, telemetría y optimización de tokens en **Google Antigravity** (sin alterar el contrato de Claude Code).

### Corregido

- `bin/hooks/lib.sh` (`json_str`): decodificación POSIX/busybox-safe de escapes ASCII `\u00XX` de Go `protojson` (`\u0026`, `\u003c`, `\u003e`, etc.), restaurando la detección de redirecciones, heredocs, encadenamientos tras `git commit` y limpieza de comandos en `perf_t0`.
- `bin/hooks/{lib,guard-write,guard-bash}.sh`: salida JSON `{}` consistente vía `allow_exit` en `PreToolUse` allow para Antigravity.
- `bin/hooks/{lib,budget-tracker,phase-brief,guard-bash}.sh`: clasificación y aislamiento de sesión principal vs subagentes (`agy_session_role`, caché `agy-role-<sid>` con limpieza a 7 días y `agy-last-main-sid`); los subagentes dejan de ensuciar `budget-*`/`agy-last-transcript`, `phase-brief.sh` no se inyecta en subagentes, `phase-runner` sigue cerrando `t0` y `guard-bash.sh` §4 vuelve a hacer cumplir el modo solo lectura de `reviewer`/`explorer` en Antigravity.
- `bin/session-tokens.sh`: soporte de `transcript_full.jsonl` además de `transcript.jsonl`, desempate por fecha (`mtime`) frente a transcripts antiguos de Claude Code y deduplicación de subagentes en `--epic`.
- `bin/perf-log.sh`: `gate` prioriza `agy-last-main-sid` y `report` sintetiza filas `agent` (`## Agentes` y columna `ejecutor`) desde los transcripts de Antigravity cuando no hay eventos `SubagentStop`.

### Cambiado

- `.agents/hooks.json` y `bin/hooks/budget-tracker.sh`: `PostToolUse` excluye herramientas de UI (`update_focus`, `update_steps`, `manage_task`, `manage_subagents`) y `PreInvocation --emit` usa extracción rápida sin forks de `awk` ni `git` cuando no hay aviso pendiente.
- `.agents/agents/reviewer.md` y `.claude/agents/reviewer.md`: lectura selectiva por defecto de `.ai/project/` (enteros sólo `SENSITIVE-ZONES.md` y `ARCHITECTURE.md`), exclusión de `docs/contract/openapi.{json,yaml}` del diff completo y `.agents/agents/reviewer.md` autocontenido sin referenciar `.claude/agents/reviewer.md`.
- `.claude/skills/{review,run-epic,plan-epic,review-epic}/SKILL.md`: soporte de `AGY_EPIC_REVIEW_MAX_FILES` (defecto `80`), delegación `Model: "flash"` opcional en fases ligeras de `/run-epic`, refuerzo de `explorer` (`flash_lite`) en barridos iniciales y guía de modelos en `docs/modos.md`.
- `bin/end-session.sh`: salida silenciosa (`exit 0`) cuando se invoca en Antigravity sin variables de Claude Code.

## [3.1.0] — 2026-12-13

Soporte nativo, dual-harness y eficiente en tokens para **Google Antigravity** (sin romper ni duplicar el flujo de Claude Code), más ajustes inspirados en *Unhobbling agent harnesses*.

### Añadido

- `.agents/skills.json`: expone automáticamente las 11 skills de `.claude/skills/` en Antigravity sin duplicar archivos.
- `.agents/agents/{explorer,medidor,phase-runner,reviewer}.md`: subagentes nativos de Antigravity con tiering de modelos (`flash_lite` para `explorer`, `flash` para `medidor` y 1.ª pasada de `reviewer`, `inherit` para `phase-runner`, y `pro` para la 2.ª pasada sensible de `reviewer`), `subagent: true`, `mainAgent: false` y permisos de herramientas mínimos.
- `.agents/hooks.json` y modo dual-harness en `bin/hooks/{lib,guard-write,guard-bash,budget-tracker,phase-brief}.sh`: autodetección de payload camelCase/protojson de Antigravity, bloqueo de secretos en `read_file` (`guard-write.sh --read`) y de comandos críticos/de stack sin envoltorio en `guard-bash.sh`, inyección de `phase-brief.sh` en `SessionStart`, fast-path sin forks en `PreInvocation` (`budget-tracker.sh --emit`) y umbrales de contexto calibrados para ventanas de 1M (`AGY_BUDGET_MAX_CONTEXT=450000`, `AGY_EPIC_RELAY_CONTEXT=350000` en `bin/perf-log.sh`).
- `bin/session-tokens.sh`: detección y análisis de transcripts de Antigravity (`PLANNER_RESPONSE` + subagentes `invoke_subagent`) vía `.git/phase-runtime/agy-last-transcript` y `agy-transcript-<sid>`.

### Cambiado

- `.claude/skills/run-epic/SKILL.md`: revisión por tramo inteligente (revisa en intermedias sólo al alcanzar `EPIC_REVIEW_MAX_FILES` o al tocar rutas sensibles vía `bin/review-route.sh`, y siempre al llegar a `LISTA`), más equivalencias de herramientas/timeouts para Antigravity.
- `.claude/skills/{plan-epic,plan-phase,review-epic}/SKILL.md`: delegación a `explorer` y `medidor` opcional según contexto (barridos amplios o repos hermanos a subagente; 1–3 archivos conocidos se leen directo).
- `.claude/skills/{phase,review}/SKILL.md`, `.claude/skills/run-epic/fase.md`, `AGENTS.md`, `CLAUDE.md`, `bin/measure-context.sh`, `bin/check-docs.sh`: equivalencias breves de Antigravity y vigilancia de reglas `.agents/rules/` en el arranque.

## [3.0.0] — 2026-12-07

### ⚠ Cambio rompedor

**Se retiran `ESPERA_EVIDENCIA` y las casillas `[humano]`/`[entorno]` de fase** (`docs/plan-test-epic.md §Contrato nuevo`;
#350 y #341). Una fase sólo está pendiente, en curso o `HECHA`: nada queda esperando evidencia. La prueba funcional propia se
hace con `/test-epic <NN-slug>` (core 2.62.0), la evidencia de un tercero es una casilla del «Criterio de cierre» de la
épica, y lo que este servidor no pudo comprobar se declara en RESULTADOS como «No verificado aquí: <qué>», con fila de BACKLOG.

**Qué falla al subir (y la receta):**

1. Una fase en `ESPERA_EVIDENCIA` (en su cabecera o en el mapa de `.ai/STATE.md`): `bin/check-docs.sh` da error con la salida.
   Pásala a `HECHA` (cabecera `Estado:` y fila del mapa, con la fecha en `Cerrada`); su evidencia de un tercero va como casilla
   del «Criterio de cierre» de la épica, y lo que no se pudo comprobar, a «No verificado aquí» en RESULTADOS y a BACKLOG; quita
   su línea de `.ai/STATE.md §Esperando evidencia` (la sección ya no se regenera: bórrala a mano).
2. Una fase abierta (no `HECHA`) con casillas `- [ ] [humano]` o `[entorno]` en «Criterios de éxito»: `check-docs` y `check-plan`
   (P10) dan error. Quita la casilla (o llévala al Criterio de cierre de la épica / a `/test-epic`). Las fases ya `HECHA` no se
   miran: su historia no se reescribe.
3. Una épica `run-epic` con una fase `[humano]`/`[entorno]`: P10 la rechaza (las de operación/validación externa siguen yendo
   sólo al final).
4. Scripts propios que llamen a `close-phase.sh ESPERA_EVIDENCIA`: el argumento ya no existe.

### Quitado

- `bin/close-phase.sh`: el argumento `ESPERA_EVIDENCIA`, su salto en el puntero, el PR en borrador por evidencia pendiente, la
  sección «Evidencia pendiente» del cuerpo del PR y la regeneración de `§Esperando evidencia`.
- `bin/check-docs.sh`: el estado, `§Esperando evidencia` y la validación de las casillas `[humano]`/`[entorno]`.
- Skills y plantillas: `phase/cierre.md §Evidencia humana` (queda el punto 5 del Cierre de épica, la casilla tardía), la cola
  `[humano]`/`[entorno]` de `run-epic`, las menciones en `phase`, `close`, `review`, `reviewer`, `plan-phase` y `plan-epic`,
  `.ai/STATE.md §Esperando evidencia` y la sección «Evidencia pendiente» de `pull_request_template.md`.

### Cambiado

- `bin/check-docs.sh`: una fase en `ESPERA_EVIDENCIA` o con casillas `[humano]`/`[entorno]` pasa de aviso a **error**, con la
  salida y la remisión a `docs/plan-test-epic.md §Contrato nuevo`. `bin/check-plan.sh` (P10) rechaza las casillas.
- Tests: se borran los casos de espera (1e, 7e, 2y, 2z y la fixture de `ESPERA_EVIDENCIA`); 2h, 2w, 2x y P10 comprueban el rechazo.
- Los stacks suben de versión mayor y piden core `>=3.0.0 <4.0.0`.

## [2.63.0] — 2026-12-06

### Añadido

- Plantilla de runbook de prueba, `docs/runbooks/test-epic.template.md`: `n. <qué se hace> → <qué debe verse>`, sección
  «Entorno» y hueco «Error observado» por paso. Es el guion que `/test-epic` lee (la skill ya la nombra).

### Cambiado

- **Preparación de la retirada de `ESPERA_EVIDENCIA` y de `[humano]`/`[entorno]` de fase (core 3.0.0).** Aditivo: los dos
  mundos conviven y nada pasa a fallar. `bin/check-docs.sh` avisa, por cada fase en `ESPERA_EVIDENCIA` o con casillas
  `[humano]`/`[entorno]`, de que el contrato se retira, remite a `docs/plan-test-epic.md §Contrato nuevo` y dice cómo salir
  (pasar la fase a `HECHA`; la evidencia de un tercero, a casilla del «Criterio de cierre» de la épica; lo que no se pudo
  comprobar aquí, a «No verificado aquí» en RESULTADOS con fila de BACKLOG). `bin/check-plan.sh` (P10) avisa de lo mismo.
  Los avisos se imprimen pero no cuentan con `--strict`: hasta 3.0.0 no rompen ninguna CI. Una fase `HECHA` sin
  `ESPERA_EVIDENCIA` sigue siendo válida. `plan-phase` y `plan-epic` marcan las casillas como en desuso.
- Los stacks no cambian (su rango de core `>=2.60.0 <3.0.0` admite 2.63.0). Línea base de contexto: plan-fase +218
  caracteres (+0,3 %); el resto igual. Plan: `docs/plan-test-epic.md`, PR 1b-i.

## [2.62.0] — 2026-12-06

### Añadido

- `/test-epic <NN-slug>`: skill nueva, de invocación manual, que guía a la persona por la prueba manual de una épica
  cerrada (API, web o app) bloque a bloque: lee el Objetivo, los criterios y RESULTADOS de las fases y el runbook si hay;
  pregunta con `AskUserQuestion` (`n/total`, `1 Ok, 2 Ok, 3 Falla: motivo`); escribe
  `.ai/epics/<NN-slug>/evidence/test-session-<fecha>.md`, lleva lo que falla a `.ai/BACKLOG.md` y entrega en una rama
  `phase/<NN-slug>/test-<fecha>` con su PR, sin mergear. No bloquea fases ni el cierre; sólo marca una casilla con un sí expreso.
  Fila nueva en la tabla de `CLAUDE.md` (+117 caracteres para toda sesión) y comprobaciones en `tests/structure.sh`.
  Aditivo: los stacks no cambian (su rango de core `>=2.60.0 <3.0.0` ya lo admite). Plan: `docs/plan-test-epic.md`, PR 1a.

## [2.61.1] — 2026-12-06

### Corregido

- `/run-epic`: el ejecutor (`phase-runner`) y el orquestador pasan `timeout: 600000` a los verify, tests y builds. El de Bash
  es de 120 s y un `verify.sh --fast` llegó a 2 min 01 s en base-app: el límite podía cortarlo y dar un `ROJO` falso, y el
  `phase-runner` no tiene `Monitor` para esperar en segundo plano. `fase.md` (§Órdenes largas) y `SKILL.md` (§Última fase).

## [2.61.0] — 2026-12-06

`/run-epic` corre de principio a fin (PR B de `docs/plan-run-epic-2.md`): un orquestador lanza un ejecutor por fase y sólo
se para en un STOP & ASK. El relevo del gate deja de ser un corte de sesión y pasa a ser un checkpoint (push) que sigue.

### Añadido

- `.claude/agents/phase-runner.md`: el ejecutor de **una** fase (Sonnet, `maxTurns: 150`, sin `Agent` ni `AskUserQuestion`).
  Recibe épica, fase, hash de inicio y modo (`fase` o `arreglo`); devuelve `HECHA`, `LISTA`, `ARREGLADO`, `STOP` o `ROJO`.
  Nunca pregunta, empuja ni abre el PR.
- `.claude/skills/run-epic/fase.md`: el procedimiento del ejecutor (el antiguo «Bucle de fases», para una fase), con lecturas
  por trozos, `verify.sh --fast --related <inicio>` antes de las casillas de §5 y STOP & ASK como `STOP`.

### Cambiado

- `.claude/skills/run-epic/SKILL.md`: reescrita como orquestador (no implementa ni lee código; lanza un `phase-runner` por
  fase, revisa el tramo, pregunta ante `STOP`/`ROJO` y cierra). Del epic-plan sólo lee `## Fases`, `## Relevo` y
  `## Revisiones de tramo`. Reintenta una vez una salida parcial y luego pregunta si divide la fase. El cierre usa
  `session-tokens.sh --epic` y marca las casillas del Checklist de `epic-pr.md` que se cumplen.
- El `RELEVO` de `perf-log.sh gate` y los avisos de tope de `budget-tracker.sh` piden un **checkpoint** (`chore(epic-NN):
  checkpoint` y push) y seguir; ya no mandan abrir una sesión nueva. La primera palabra del gate no cambia.
  `phase-brief.sh`, `review/SKILL.md §Tramo`, `plan-epic/SKILL.md`, `CLAUDE.md` y `WORKFLOW.md §STOP & ASK` lo reflejan.
- `tests/structure.sh`: el tope de `maxTurns` de un subagente sube de 100 a 150 (el del ejecutor).

### Quitado

- `## Relevo → «abre una sesión nueva y lanza /run-epic»` y los `epic-tokens-<FF>.txt` por relevo.


## [2.60.0] — 2026-12-06

Mediciones fiables para `/run-epic` (PR A de `docs/plan-run-epic-2.md`): el log de desempeño deja de mezclar épicas y de
anotar órdenes que no lo son, mide al ejecutor por fase, y `session-tokens.sh` suma todas las sesiones de la épica.
`bin/verify-lib.sh` aprende `--related <rev>` (lo usan los `verify.sh` de los stacks).

### Añadido

- `bin/session-tokens.sh --epic <NN-slug>`: todas las sesiones del log de desempeño de la épica (con sus subagentes) en un
  informe: total sumado y desglose, por modelo, por tipo de origen (sesión, `phase-runner`, `reviewer`, otros) y las horas
  de cada sesión; después, el bloque de cada una. Sin log, usa la sesión actual y lo avisa. Compatible con `--out` y
  `--summary`.
- `bin/verify-lib.sh`: `verify_init` acepta `--related <rev>` (implica `--fast`; deja `RELATED`). Un `<rev>` que no existe, o sin
  valor, sale 2 con el uso.
- `bin/hooks/budget-tracker.sh`: el `PostToolUse` de un `phase-runner` (con o sin espacio de nombres) cierra el t0 de sus
  scripts y commits, sin contar llamadas ni medir contexto.

### Cambiado

- `bin/hooks/guard-bash.sh`: el t0 de un script se anota después de quitar los cuerpos de heredoc y sólo si `sh|bash bin/<x>.sh`
  está en posición de orden (al inicio, o tras `;`, `&&`, `||`, `|`, `(`, `$(`, un salto de línea, `timeout <n>` o `cd <dir> &&`);
  los argumentos se cortan en comillas, `\`, `;`, `&`, `|`, `>` o un salto de línea (`bin/verify.sh --fast 2>&1` registra
  `bin/verify.sh --fast`). Un subagente deja t0 sólo si es `phase-runner`.
- `bin/hooks/subagent-stop.sh`: el evento `agent` pasa a `dur/out/ctx` (`ctx` es el mayor input + cache_read + cache_creation
  de una `usage`) y no anota nada sin `agent_type` (agentes internos de Claude Code: eran las filas «?»).
- `bin/perf-log.sh report`: sólo la épica (commits desde el merge-base con `origin/main`, o `main`); una fase es el commit
  exacto `chore(phase-NN-FF): close` de la épica (un `close fix` no cuenta); la columna Δcontexto pasa a `ejecutor`
  (duración/salida/ctx máx del `phase-runner` de la fase); «Agentes» agrupa por tipo y modelo con `ctx máx`; «Eventos»
  añade el contexto del mayor ejecutor.


## [2.59.1] — 2026-12-06

Deja en verde el check `kit` de `main`. Sólo cambian los scripts del núcleo por dentro (sin cambio de comportamiento).

### Corregido

- `shellcheck -s sh` (`.github/verify.sh`) sale 0 en todo el árbol: se arreglan los avisos reales (`bin/check-docs.sh`,
  campos sin usar del `read` de `bin/perf-log.sh`, rutas sin entrecomillar en `tests/`) y el resto se silencia en su
  línea con el motivo (`bin/check-plan.sh`, `bin/hooks/*.sh`, `bin/phase-context.sh`).
- `tests/run.sh`: las pruebas de `perf-log report` hacen sus commits con identidad propia; en el runner de la CI,
  sin identidad global, fallaban con «fatal: empty ident name».

## [2.59.0] — 2026-12-06

El lote de fricciones #301-#351: avisos de cierre en `bin/check-docs.sh` (desde `CLOSE_FROM`), P3-P5 de
`bin/check-plan.sh` con todas las rutas de una viñeta, `bin/session-tokens.sh` que encuentra el transcript por su id, y
reglas de `/phase`, `/plan-phase`, `/review`, `/run-epic` y `/plan-epic`. Sin cambios: #344, #335 y #332 ya estaban
resueltos (2.56.0 y 2.52.0); #339 se descarta; #350, #341 y #315 quedan para otro lote.

### Añadido

- `.claude/skills/plan-epic/SKILL.md §Ejecución con run-epic`: convertir una épica ya planificada a run-epic (requisitos de P10, cambios y PR de planificación), y `/run-epic` lo ofrece en vez de mandar sólo a `/phase` (#349).
- `.claude/skills/phase/SKILL.md §Rama de la fase` y `cierre.md §Entrega`: si el Tech Lead manda ejecutar la fase en una rama que ya tiene PR, se queda en ella, el arranque no crea rama y la entrega no toca el cuerpo del PR (#330).
- `bin/check-docs.sh`, avisos de cierre (fallan con `--strict`, así que en `bin/verify.sh`), para lo cerrado desde `CLOSE_FROM`: una fila de `.ai/BACKLOG.md` abierta o diferida con `Destino` en una épica `CERRADA` (#337); una fase `HECHA` sin `evidence/<FF>-tokens.txt`, salvo en `/run-epic` (#340); y una viñeta de «Hallazgos fuera de alcance» que no cita su fila (`#NN`) ni dice «descartado» (#317). `CLOSE_FROM=AAAA-MM-DD` en `.ai/project/verify.conf`; por defecto, 2026-12-06.

### Cambiado

- `.claude/skills/run-epic/SKILL.md §Bucle de fases`, paso 3: antes de cerrar una fase intermedia, los tests de las carpetas de las features que tocó, no sólo los de su §5; lo que rompa es suyo (#351).
- `.ai/WORKFLOW.md §Cuando un gate se pone rojo por algo ajeno a la fase`: un aviso de dependencias ya rojo en la base va a una fase o un PR propios, antes de las demás, que suben sólo los paquetes afectados (#334).
- `.claude/skills/phase/SKILL.md §Commits durante la fase`: comprobar el ámbito antes del primer commit que lo usa, porque el gate `protocolo` lo rechaza con el commit ya hecho (#327). Sin hook: sacar el ámbito de un `git commit` con heredoc, `-F` o varios `-m` es frágil, y un falso positivo pararía todas las fases.
- `.claude/skills/phase/SKILL.md §Tope de la fase` y el aviso de `bin/hooks/budget-tracker.sh`: si el tope llega con todas las filas commiteadas y el verify completo en verde, el cierre se termina en la misma sesión (#336). El tope de 185k (2.56.0) ya cubre #335.
- `.claude/skills/phase/SKILL.md §Paso A`: con `phase-context.sh`, el §2 de la fase y los archivos de su §4 basta para empezar; el resto se lee cuando la escritura lo pide (#309).
- `.claude/skills/phase/cierre.md §Cierre de fase`, paso 14: el commit de cierre nombra `<FF>-tokens.txt`, que se generaba en §Reporte final, después de ese commit en el orden de lectura (#340).
- `.claude/skills/review/SKILL.md`, paso 7: un no bloqueante aplazado a una fase posterior de la misma épica lleva `Destino` = la épica y se cita en «Lo que la siguiente fase necesita saber» (#342).
- `.claude/skills/phase/cierre.md §Cierre de épica`, paso 2: lista las filas del backlog con `Destino` = la épica; las que hizo una fase se cierran y las demás vuelven a `Destino` `—` con una nota, para el triaje de `/plan-epic` (#303).
- `.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que añade, mueve o sustituye una pieza de una pantalla dice su sitio respecto a vecinos con nombre, qué queda de lo que la rodeaba y de dónde sale cada texto. Cuatro fases de `base-app` dejaron el orden, el layout o un texto a quien ejecutaba (#308, #311, #313).
- `.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`: los tests que fijan una cifra o un valor que la fase cambia (opciones de un filtro, un recuento de consultas, un código de error de ejemplo, una cifra del glosario) se buscan con `grep` y van en «Modificar» como cambio autorizado, igual que los que afirman una lista completa (#328, #318).

### Corregido

- `.claude/skills/phase/cierre.md §Cierre de fase`, paso 7, y §Archivo de la memoria: tras cerrar filas del backlog a mano, `sh bin/archive-memory.sh` antes de repetir un `bash bin/verify.sh`, o el gate `docs` sale rojo (#301).
- `bin/session-tokens.sh`: si la carpeta del proyecto no tiene el transcript de `CLAUDE_CODE_SESSION_ID`, lo busca en todas las de `<CLAUDE_CONFIG_DIR o ~/.claude>/projects/`; sin él, «sin transcript» dice dónde buscó, y `cierre.md §Reporte final` pide citarlo en la «Calibración» con el cliente y el modelo. Con la variable y sin transcript ya no toma el `.jsonl` más reciente, que sería otra sesión (#338).
- `bin/check-plan.sh` P3, P4 y P5: leen también las rutas encadenadas a la primera de una viñeta de «Crear», «Modificar» o «Borrar» (`` `a`, `b` ``, `` `a` y `b` ``), como ya hacía «No tocar». Antes, un archivo que crea una fase anterior y que otra cita en segundo lugar no se veía. P6 ya aceptaba el ámbito de una fase anterior pendiente desde 2.56.0 (#331).
- `.claude/skills/plan-phase/SKILL.md §Coherencia interna`: el ejemplo de ámbito de un commit de documentación es `docs(<ámbito>)`; `docs(backlog)` se leía como un ámbito registrado y el gate `protocolo` lo rechazaba (#329).

### Al actualizar un proyecto

- `bin/protocol-upgrade.sh` escribe `CLOSE_FROM=<hoy>` en `.ai/project/verify.conf` al cruzar core 2.59.0: lo cerrado antes no se mira. Las filas de `.ai/BACKLOG.md` que ya apuntan a una épica cerrada conviene revisarlas a mano (cerrarlas o pasarlas a `Destino` `—`).

## [2.58.1] — 2026-12-02

`/run-epic` sobre una épica a medias (fases ya cerradas con `/phase`).

### Corregido

- `bin/check-plan.sh` P10: las fases `HECHA` y `ESPERA_EVIDENCIA` no se validan (no se les exige `--fast` ni test focalizado) ni cuentan para `EPIC_MAX_PHASES`, y «última fase» y «cola» se miden sólo entre las pendientes. Antes, una épica de 10 fases con 2 hechas con `/phase` fallaba por tope y por intermedias.
- `bin/check-docs.sh`: una fase con `evidence/<FF>-pr.md` (cerrada con `/phase`) conserva «Revisión» y `<FF>-verify.txt` aunque la épica sea `run-epic`; la exención es sólo de las fases cerradas por `/run-epic`.
- `.claude/skills/run-epic/SKILL.md §Paso A`: qué hacer con una épica a medias (empieza por la primera pendiente; STOP & ASK ante `POSPUESTA`, `SIN_PLANIFICAR` o una fase empezada con `/phase`; las cerradas tienen que estar en `main`; con `Rama base`, se quita y se reanuda esa rama).

## [2.58.0] — 2026-12-02

Segunda mitad de `/run-epic` (el contrato y la skill). Aditiva: `/phase` y sus tests no cambian.

### Añadido

- `.claude/skills/run-epic/SKILL.md`: un único Paso A, el bucle de fases en una rama `epic/<NN-slug>`, la válvula de relevo (`bin/perf-log.sh gate`), el cierre único con un solo verify completo, `session-tokens`, `perf-log report --final`, la cola `[humano]`/`[entorno]` en `ESPERA_EVIDENCIA` con PR `--draft` y la reanudación.
- `bin/check-plan.sh` P10: elegibilidad de una épica `run-epic` (sin `Rama base`, `EPIC_MAX_PHASES`, `verify --fast` y tests focalizados en las intermedias, verify completo en el criterio de cierre, cola `[humano]`/`[entorno]` sólo al final).
- `bin/check-docs.sh`: las fases `HECHA` de una épica `run-epic` no necesitan `<FF>-verify.txt` ni «Revisión»; la épica `CERRADA` exige `evidence/epic-verify.txt` enlazado y `## Revisiones de tramo` con una revisión y sin bloqueantes abiertos.
- `bin/check-protocol.sh`: el ámbito `epic-<NN>`; en `epic/<slug>` run-epic vigila el kit como en una fase y compara contra `main`.
- `bin/close-phase.sh --epic-run`: sin `<FF>-pr.md`; al cerrar la última fase deja `evidence/epic-pr.md` con un resumen por fase.
- `/review` en modo tramo (`Último revisado`, partición por `EPIC_REVIEW_MAX_FILES`); el `reviewer` acepta `tramo` y `hasta`.
- Líneas condicionales en `plan-epic` y `plan-phase`, una nota en `.ai/WORKFLOW.md` (§2 intacto) y la fila de `/run-epic` en `CLAUDE.md`.

## [2.57.0] — 2026-12-02

Primera mitad de `/run-epic` (el runtime): una épica de 2–8 fases en una sola rama `epic/<NN-slug>` y un PR, con relevo de sesión por umbral y un log de desempeño. Esta versión es aditiva y no cambia `/phase`: el contrato (`check-plan`, `check-docs`, `check-protocol`, `close-phase`) y la skill llegan en el 2.58.0.

### Añadido

- `bin/hooks/lib.sh`: `in_epic_run()` (rama `epic/<slug>` y `> **Ejecución:** run-epic` en `.ai/epics/<slug>/epic-plan.md`; nunca mira `STATE.md`), `in_work()`, `fast_repo_info()` (R_TOP/R_BR/R_RT leyendo `.git/HEAD` sin lanzar git), `cfg_num()` (movida desde `budget-tracker.sh`), `perf_on()`, `perf_emit()` y `tool_use_id()`. `phase_file()` en `epic/*` devuelve el «Archivo de la fase» de `STATE.md` o vacío.
- `bin/perf-log.sh`: `gate <slug>` (¿toca relevar? `RELEVO`/`SEGUIR` según `EPIC_RELAY_CONTEXT` y `EPIC_RELAY_TOOLS`) y `report [--tramo|--final] <slug>` (fases entre `chore(epic-NN): start|resume` y `chore(phase-NN-FF): close`, scripts, agentes y eventos).
- `bin/hooks/subagent-stop.sh`: hook `SubagentStop` que anota un evento `agent` (tipo, modelo, duración y tokens del transcript).
- Log TSV en `.git/phase-runtime/perf-<rama>.tsv` (fuera del árbol), también en `phase/*/*`: eventos `script`, `commit`, `ctx`, `compact`, `ask`, `budget`, `relay` y `agent`. El t0 de cada script o commit va en `t0-<tool_use_id>` (PreToolUse lo escribe, PostToolUse lo lee y lo borra; los huérfanos de más de un día y los `perf-*.tsv` de más de 14 se barren). `PERF_LOG=0` lo apaga.
- `.claude/settings.json` (stacks): `allow` de `git push [-u] origin epic/*` y de `sh bin/perf-log.sh*`; hooks `SubagentStop` y `PostToolUseFailure` (éste marca `rc=1` en el evento `script`). Los `deny` sobre `main`, forzados, `:` y borrados no cambian.

### Cambiado

- `guard-write`, `guard-bash`, `budget-tracker` y `phase-brief` protegen y cuentan también en una rama `epic/<slug>` de `/run-epic` (el kit y el «No tocar» de la fase activa; secretos y deny críticos igual). Una `epic/<slug>` sin esa marca (la rama base del flujo por fases) no se protege. El contador del `budget-tracker` es por sesión y el estado guarda el último contexto medido y si el log está encendido; el aviso de tope en `run-epic` pide cerrar la fase y relevar. `phase-brief` usa `origin/main` como base en `epic/*`.
- Latencia medida: el log añade ≤ 3 ms por llamada de hook (PreToolUse no lanza ningún proceso extra; PostToolUse sólo `date` en un script y cada 5 llamadas). `budget-tracker` deja de lanzar un `mkdir` por llamada.

## [2.56.0] — 2026-12-02

Medido sobre las épicas cerradas de `base-api`, `base-web` y `base-app` tras el 2.55.0: el revisor escalaba a Opus en cada fase `CAMBIO AUTORIZADO` (25 revisiones, 12,8M tokens, 4× una de Sonnet), `/plan-epic` rebotaba en P6 con 300k de contexto en 6 de 9 épicas, los guardianes de escritura bloqueaban rutas que la prosa de «No tocar» sólo nombraba, y el aviso de 150k saltaba antes de cerrar en 13 de 33 fases.

### Añadido

- `bin/review-route.sh <base>`: imprime las rutas del diff que marca la sección opcional `## Rutas` de `.ai/project/SENSITIVE-ZONES.md` y las migraciones que añaden un drop, un rename o un `->change()` en `up()` (no en `down()`). POSIX `sh` + `awk`, sale siempre 0. La semilla de `SENSITIVE-ZONES.md` trae un ejemplo comentado.
- `.claude/agents/medidor.md`: subagente en Sonnet para las mediciones que escriben o ejecutan algo en una copia o en el scratchpad (lo que `explorer`, de sólo lectura, no puede hacer). Sustituye a `general-purpose`, que hereda el modelo de la sesión.
- `bin/check-plan.sh`, **P9** (error): una ruta de «Crear», «Modificar» o «Borrar» que cae en «No tocar» (su ruta líder o las encadenadas) nunca podría escribirse; una viñeta con «salvo» o «excepto» queda exenta.
- `bin/hooks/budget-tracker.sh`: `BUDGET_MAX_TOOLS` (150), `BUDGET_MAX_TOOLS_LIGHT` (80) y `BUDGET_MAX_CONTEXT` (185000), del entorno o de `.ai/project/verify.conf`, para afinar los topes por proyecto sin tocar archivos del kit.
- `tests/structure.sh` (chequeo 10): `/review` cita `bin/review-route.sh` y su paso 4 no decide el modelo por `CAMBIO AUTORIZADO`; `plan-epic`, `plan-phase` y `review-epic` mandan las búsquedas a `explorer` y las mediciones a `medidor`; ningún subagente lista `Agent`.

### Cambiado

- `/review` (paso 4): el revisor corre **siempre en Sonnet**. Opus es una segunda pasada, con la misma base y las rutas de `bin/review-route.sh`, sólo si el informe de Sonnet deja un bloqueante en ellas o sigue parcial. En los 25 casos medidos, ~20 se habrían quedado en Sonnet.
- `bin/check-plan.sh`, **P6**: un ámbito que registra una fase anterior de la épica que aún no está HECHA (su `COMMIT-SCOPES.md` en «Modificar» y el ámbito en su fila 1) vale para las siguientes.
- `/plan-epic` registra el ámbito de commit de la épica en su commit de planificación y corre `bin/check-plan.sh <NN-slug> 01` en cuanto existe la fase 01; `/plan-phase` ya no manda registrarlo otra vez.
- `bin/hooks/lib.sh`: de una viñeta de `### No tocar` sólo cuentan la ruta que la abre y las encadenadas a ella con «, », « y », « o » o « e »; una ruta a mitad de frase («Los 7 archivos de `app/` que…») es prosa y no bloquea.
- `bin/hooks/guard-bash.sh`: `.key` y `.pem` sólo cuentan con un nombre delante del punto, así que el selector `.key` de un programa de `jq` ya no se toma por una llave.
- `bin/hooks/budget-tracker.sh`: el aviso de contexto salta a **185k** tokens (antes 150k).
- `tests/structure.sh` (chequeo 7): «sin herramientas de escritura» pasa a ser sólo de `reviewer` y `explorer`.

### Al actualizar un proyecto

- Añade a `.ai/project/SENSITIVE-ZONES.md` una sección `## Rutas` con los globs de las zonas sensibles (la semilla trae un ejemplo comentado): sin ella el revisor no escala nunca a Opus.
- `bin/check-plan.sh` puede fallar con P9 en una fase ya escrita que lista una ruta en «Modificar» y en «No tocar».
- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/review-route.sh*)"` al `allow`.

## [2.55.0] — 2026-11-30

### Añadido

- `bin/check-plan.sh [--strict] [<NN-slug> [<FF>]]`: valida un plan de fase sin leerlo, de sólo lectura (POSIX `sh` + `awk`; sale 0, 1 o 2). Errores: un criterio de §5 que asigna `status=` o `path=` (P1) o lleva comillas invertidas dentro de la orden (P2); un archivo de «Crear» que ya existe (P3) o de «Modificar» y «Borrar» que no existe (P4); un archivo que se borra y que un documento de `.ai/` aún cita (P5); un ámbito de §9 sin registrar (P6). Avisos: una orden de §5 que deniega `.claude/settings.json` o rechaza `guard-bash.sh` (P7), y un `grep` con `$` sin `-F` (P8). Las fases redactadas por adelantado valen: lo que crea o borra una fase anterior aún no HECHA se da por bueno.
- `bin/measure-context.sh` suma las reglas de `.claude/rules/` sin `paths:` (se cargan al arrancar) a las sesiones que empiezan por `CLAUDE.md`.
- `tests/structure.sh` (chequeo 9): un puente `.claude/rules/<tema>.md` por cada `.ai/rules/<tema>.md`, con sólo `paths:`, sin `@` y de 600 bytes o menos.

### Cambiado

- `/plan-phase` pasa de 36,9 a unos 24,6 KB: sin anécdotas ni post-mortems, P1-P8 remitidos a `bin/check-plan.sh`, lo duplicado con `/plan-epic` citado, y lo propio de Laravel llevado a su `.ai/rules/arquitectura.md §Al planificar`. `/plan-epic` baja 1,2 KB. Los encabezados citados y la numeración de los pasos no cambian. En `plan-fase`, el contexto en frío baja de 81 205 a 69 246 caracteres en Laravel (−14,7 %); en `plan-epica`, 1 214.
- `/plan-phase` (paso 2) y `/plan-epic` (paso 4) piden `check-plan` en verde; `/phase` lo corre en el Paso A.
- `check-docs.sh` valida también los puentes de `.claude/rules/` entre los documentos normativos. `check-protocol.sh` acepta como ámbito `phase-<NN>-<FF><letra>` (una fase `02b`).

### Al actualizar un proyecto

- Si el proyecto cambió su `.claude/settings.json` (conflicto), añade a mano `"Bash(sh bin/check-plan.sh*)"` al `allow`.
## [2.54.0] — 2026-11-30

### Añadido

- `bin/hooks/`: las reglas mecánicas del protocolo las hace cumplir el harness (hooks de Claude Code), sin `jq` ni `python` (sólo `sh`, `awk`, `grep` y, como mucho, un `git` por llamada, ~15-25 ms; todos fallan abiertos ante un error de entorno).
  - `guard-write.sh` (PreToolUse de Edit, Write, MultiEdit y NotebookEdit): bloquea un secreto (`.env`, `.env.*`, `*.pem`, `*.key`, `id_rsa*`, `~/.ssh/*`… en cualquier repo y con ruta absoluta; `.env.example` y el `.env` de testing no), y en una rama `phase/*/*` un archivo `kit` de `.ai/protocol.lock`, el lock mismo y lo que lista `### No tocar` de la fase (los tokens entre comillas invertidas; comentarios y prosa no cuentan).
  - `guard-bash.sh` (PreToolUse de Bash): bloquea una orden que lee o copia un secreto; el `deny` crítico (push forzado o a main, `reset --hard`, `rm -rf`, `gh pr merge`, status a mano, `git remote`, `migrate:fresh`, `eas build|update|submit`) dentro de `bash -c`, `node -e`, `eval`, `xargs`…; en una fase, escribir por `fs`, `>`, `>>`, `tee` o `sed -i` un archivo `kit` o de «No tocar»; y al subagente `reviewer` o `explorer` (`agent_type`, también con espacio de nombres) cualquier orden que escriba o cambie el repo. `git commit` y `gh pr create|edit` sin otra orden encadenada, y los cuerpos de heredoc, son prosa y no se analizan.
  - `budget-tracker.sh` (PostToolUse): cuenta las llamadas de la sesión principal en una fase y avisa (sin bloquear) al 75 % del tope y al tope: 150 llamadas, 80 si la fase es `ligero`; y si el contexto pasa de 150k tokens (la última `usage` del transcript, cada 5 llamadas). La segunda vez que una rama llega al tope avisa de que la fase se divide. El estado vive en `.git/phase-runtime/`.
  - `phase-brief.sh` (PreCompact con `--resumen`, y SessionStart con matcher `compact`): el estado de la fase (rama, archivo, modo, puntero, commits, filas de §9 pendientes, presupuesto) en menos de 25 líneas, para que el resumen lo conserve y se reinyecte tras compactar.
- `docs/vps/sandbox.md`: por qué el kit no activa el `sandbox` de Claude Code en el VPS.

### Cambiado

- `phase/SKILL.md §Tope de la fase`: el hook cuenta y avisa; la skill sólo dice qué hacer al tope. `.ai/WORKFLOW.md §Archivos del protocolo` cita los hooks.
- `/plan-phase`: para los criterios del §5, `test -f`, `grep -q` y `jq -e` antes que `node -e`, y las ediciones con Edit/Write, nunca con `fs.writeFileSync`.
- `tests/structure.sh` (chequeo 8): el bloque `hooks` y el `deny` de secretos de los tres stacks son iguales; los hooks citados están en `core.json`.

### Al actualizar un proyecto

- `install.sh --upgrade` trae `bin/hooks/` y un `.claude/settings.json` con hooks. **Reinicia Claude Code** (los hooks se leen al arrancar) y revísalos en `/hooks`.
- Si el proyecto había cambiado su `settings.json` (conflicto), copia a mano el bloque `hooks` y los `Edit(...)` nuevos del `deny`.
- Un criterio `§5` o una orden que lea `.env` (no `.env.example`), o que escriba con `fs` un archivo `kit` o de «No tocar» desde una fase, ahora se bloquea: reescríbelo con Edit/Write.
- No hace falta `jq` ni `python3`. El `sandbox` sigue sin activarse (`docs/vps/sandbox.md`).

## [2.53.0] — 2026-11-29

### Añadido

- `bin/phase-context.sh`: el briefing en frío de una fase, en una sola orden de sólo lectura. Da la fase, el mapa de su épica y §Bloqueo activo; lo que dejó la anterior (`bin/handoff.sh`); `.ai/project/README.md` sin §Planificación; de `.ai/DOMAIN.md`, el proyecto, el glosario, las reglas, las decisiones pendientes (⛔ las que bloquean la épica), las de la épica enteras y un índice de títulos del resto, también de las archivadas; de `.ai/BACKLOG.md`, las filas de la épica enteras y una línea por cada otra abierta, planificada o diferida; y el siguiente `#` y `D`. `--decision <texto>` imprime una decisión por su título. Sin argumentos, la fase del puntero; con `<NN-slug> [<FF>]`, otra (una fase por planificar puede no existir).
- `.claude/agents/explorer.md`: un subagente de sólo lectura (`haiku`, `effort: low`, `maxTurns: 15`) que contesta preguntas cerradas sobre este repo o el código de un repo hermano, con `ruta:línea`, en 40 líneas como mucho. `/plan-epic`, `/plan-phase` y `/review-epic` le mandan las búsquedas ruidosas.
- `bin/session-tokens.sh`: la lectura de caché (`cache_read / (input + cache_creation + cache_read)`), el contexto máximo de un turno, los turnos de la sesión y de los subagentes y las llamadas por herramienta. `--summary`, el resumen de dos líneas. `--out <ruta>` escribe el informe en `.ai/epics/<NN-slug>/evidence/<archivo>.txt` (otra ruta sale 2 sin escribir), un bloque por sesión (repetirlo lo sustituye; una fase reanudada añade el suyo), e imprime el resumen. Sin archivo, el transcript de `CLAUDE_CODE_SESSION_ID` si existe, para no contar otra sesión abierta en otro worktree.
- `/plan-epic`, `/plan-phase` y `/review-epic` guardan sus tokens con `--out` antes de su commit (`plan-epic-tokens.txt`, `<FF>-plan-tokens.txt`, `review-epic-tokens.txt`); `/review-epic` lee lo que costó cada fase.

### Cambiado

- `CLAUDE.md §Orden de lectura`, `/phase` (Paso A), `/plan-phase` y `/plan-epic`: la memoria llega por `bin/phase-context.sh`, no leyendo enteros `.ai/DOMAIN.md`, `.ai/BACKLOG.md` y `.ai/project/README.md`. Una épica nueva cuya carpeta aún no existe lo lanza sin argumentos. Para escribir una decisión o una fila, `phase/cierre.md` lee sólo el final de la sección.
- `bin/archive-memory.sh`: también archiva las decisiones de planificación de una épica `CERRADA`. La épica sale del título (`fase NN/FF`, `épica NN`, `` `NN-slug` `` o `(NN-slug/FF)`) o de la primera línea del texto (`` Épica `NN-slug` ``, `` La épica `NN-slug` ``), con el slug de una carpeta de `.ai/epics/`. Si nombra varias, se archiva cuando todas están cerradas; las transversales se quedan. En base-web, `DOMAIN.md` pasa de 149k a 27k caracteres; en base-api, de 130k a 58k.
- `.ai/DOMAIN.md` (la semilla): el título de una decisión de planificación de una épica lleva «(épica NN)», y `/plan-epic` lo pide.
- `bin/measure-context.sh`: mide la salida de `bin/phase-context.sh` (`@phase-context`) y no la plantilla de fase, que el ejecutor no leía. `--detail` da una línea por archivo, y la de `@phase-context` dice lo que pesan enteros los tres archivos que sustituye. En una instalación limpia el ejecutor baja un ~18 %; en base-api, de 234k a 67k.
- `.claude/agents/reviewer.md`: `model: sonnet`, `effort: medium`, `maxTurns: 30` y `disallowedTools: Edit, Write, NotebookEdit`. `/review` lo lanza con `model: opus` si la fase dice `CAMBIO AUTORIZADO` o toca una zona sensible, y lo reanuda una vez si vuelve parcial.
- `phase/cierre.md`: los tokens se guardan con `sh bin/session-tokens.sh --out …/<FF>-tokens.txt`, sin redirección, y su salida es la línea del chat.
- Las skills mecánicas (`/sync-main`, `/end-session`, `/protocol-upgrade`) no fijan `model` ni `effort`: en una skill valen para el turno y cambiar de modelo a mitad de sesión vuelve a leer toda la conversación sin caché.

### Al actualizar un proyecto

- `bin/protocol-upgrade.sh` lanza `bin/archive-memory.sh` y el PR del upgrade lleva a `.ai/archive/DOMAIN.md` las decisiones de planificación de las épicas cerradas, con su línea en el índice. Revísalas en el diff: una que de verdad vale para todo el proyecto y nombra su épica al empezar se devuelve a `.ai/DOMAIN.md` quitando esa mención.
- Si las órdenes se aprueban a mano, `sh bin/phase-context.sh` necesita su permiso (ya está en el `.claude/settings.json` del stack).

## [2.52.1] — 2026-11-29

### Corregido

- `bin/check-docs.sh`, `bin/check-protocol.sh`, `bin/close-phase.sh` y `bin/session-tokens.sh`: las directivas de shellcheck que faltaban (las comillas invertidas del Markdown, una ruta por palabra, el `ls -t` del transcript más reciente). No cambia lo que hacen; la CI del kit (`kit.yml`) vuelve a pasar shellcheck.

## [2.52.0] — 2026-11-29

### Añadido

- `bin/verify-lib.sh`: la maquinaria de `bin/verify.sh` de cada stack. Los gates de un lote corren a la vez (`VERIFY_JOBS`: el entorno o `.ai/project/verify.conf`; si no, los núcleos, 4 como mucho; `1`, uno detrás de otro como antes) y salen en el orden en que se lanzaron. El log entero de cada gate en rojo queda en `$(git rev-parse --git-path verify-logs)/<gate>.log` (dentro de `.git`: no ensucia `git status` ni la firma, y cada worktree tiene el suyo), se vacía al empezar cada verify, y la consola enseña las 15 primeras y las 25 últimas líneas con la ruta.

### Cambiado

- `bin/verify-seal.sh`, sello v2: guarda también las métricas del verde (`MIN_TESTS=…`, `MAX_…=…`) y un hash de `.ai/project/verify.conf` sin las líneas de umbral literal. Subir `MIN_TESTS` o bajar un `MAX_*` dentro de lo que el verde sellado cumple ya no invalida el sello, así que la firma del commit de cierre no repite el verify completo. Cualquier otro cambio de `verify.conf`, un umbral no literal o un sello del formato anterior fuerzan el completo. `metrics` imprime lo sellado.
- `phase/SKILL.md §Paso B — Ejecución`: con el último `--fast` y los tests de los «Criterios de éxito» en verde, `/review` y después **un solo** `bash bin/verify.sh` completo, cuya salida es la evidencia del cierre. `review/SKILL.md`: los arreglos van antes de ese verify; los no bloqueantes, a `.ai/BACKLOG.md` salvo un ajuste trivial, y sólo antes del completo. `cierre.md`: el paso 1 remite al Paso B, el 3 no relanza el verify y el 10 dice que la baseline mejorada no pide otro.

### Al actualizar un proyecto

- El primer `bin/verify.sh` completo tras el upgrade corre entero: el sello de antes no vale.
- Un verify en rojo deja sus logs en `.git/verify-logs/` (o el de su worktree): léelos antes de relanzarlo.

## [2.51.0] — 2026-11-27

### Cambiado

- `bin/check-docs.sh`, chequeo de `.ai/BACKLOG.md`: la columna `Estado` tiene que ser `abierto`, `planificado — `, `diferido — `, `cerrado — ` o `descartado — `, y un `diferido —` en el Hallazgo con `abierto` en la columna falla (#298).
- `phase/cierre.md §Evidencia humana`, paso 4: `verify --fast` antes del commit, y el PR de evidencia sigue §Entrega entera (firma con `bin/signoff.sh`, cuerpo `evidence/<FF>-pr.md`); el reporte no dice «listo» sin la URL y el check `verify` en verde (#297).

### Al actualizar un proyecto

- Si `bin/check-docs.sh` falla por un `Estado` de `.ai/BACKLOG.md`, corrige la columna de esa fila (`—` no vale; una fila diferida lleva `diferido — <condición>`).

## [2.50.0] — 2026-11-25

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un archivo que la fase borra o mueve se busca en `.ai/`, y los documentos que lo citan entran en «Modificar» (#292).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un test que la fase borra se cuenta, y `.ai/project/verify.conf` entra en «Archivos» con la baja de `MIN_TESTS` autorizada (#294).
- `plan-epic/SKILL.md §Antes de dar la épica por lista` (paso 7, que citan `plan-phase` y `review-epic`): la última respuesta de la planificación lleva la URL completa del PR, no sólo su número (#293).
- `protocol-upgrade/SKILL.md §4`: con `✓ al día` o `✓ fusionado`, tras el reporte marca la sesión como terminada con `sh bin/end-session.sh protocol-upgrade`; con `✓ PR abierto` o `✗ …` no (#291).

## [2.49.0] — 2026-11-24

### Cambiado

- `review-epic/SKILL.md §5` y `plan-phase/SKILL.md §Antes de dar el plan por listo` (paso 7): la revisión de una épica y la planificación de una fase hacen la misma entrega que `plan-epic` (paso 7): commit, push, PR y `sh bin/signoff.sh`, sin mergear; el PR ya no queda con el `verify` en «Expected» (#289).
- `agents/reviewer.md` (punto 3): el revisor lee el diff del archivo de la fase en `chore(phase-…): start`; un cambio no mecánico de lo que observa un entregable o un criterio, sin la autorización del Tech Lead, es bloqueante (#288).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un mecanismo medido para unas operaciones de un entregable se mide para todas o se deja para todas (#284).

## [2.48.0] — 2026-11-19

### Cambiado

- `plan-epic/SKILL.md §Antes de dar la épica por lista` (paso 7): la sesión de planificación firma el `verify` de su PR con `sh bin/signoff.sh` y no mergea; si el modo auto lo deniega, deja `! sh bin/signoff.sh` para la persona (#279).
- `phase/SKILL.md §Paso A`: las órdenes de instalación pueden ser denegadas por el modo auto aunque estén en el `allow`; se piden a la persona con `! <orden>` en las viñetas (#280).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un elemento nuevo de un rol que un test existente busca con un selector por rol se lista en «Modificar» con el cambio de selector autorizado (#281).

## [2.47.0] — 2026-11-18

### Cambiado

- `plan-phase/SKILL.md §Coherencia interna`: cada ámbito del «Plan de commits», también el de un commit de documentación, es un transversal, `phase-<NN>-<FF>`, uno de `.ai/project/COMMIT-SCOPES.md` o uno que la primera fila registra (#270).
- `WORKFLOW.md §2.9` y `agents/reviewer.md` (punto 9): el estado de partida de un caso de zona sensible se alcanza por donde el sistema lo produce; si se fuerza, tiene que ser alcanzable y el caso lo dice, y el revisor lo comprueba (#271).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un ayudante compartido de los E2E (`e2e/*.ts`) cuenta como una función: su `grep` en los demás specs los lista y el §4 los nombra en «Archivos» (#272).
- `review-epic/SKILL.md §2` (Criterio de cierre): la revisión corre `bash bin/verify.sh --all` y cita el recuento de tests de su salida, no el de un sello (#273).
- `bin/check-docs.sh` (chequeo del estado de la épica): falla una épica `EN_CURSO` con todas las fases `HECHA` y todas las casillas del «Criterio de cierre» marcadas; `phase/cierre.md §Cierre de épica` dice cómo se cierra una cuya última casilla se cumple después de la última fase (#274).
- `plan-epic/SKILL.md §Épica` («Criterio de cierre»): cada cosa que cuenta una casilla (filas de un runbook, términos, casos) se contrasta con la fase que la crea, y esa fase la lista en sus «Archivos» (#275).
- `phase/cierre.md §Entrega` (paso 3): la URL que imprime `gh pr create` se guarda tal cual para la línea del reporte final (#276).
- `agents/reviewer.md` (punto 11): el idioma se comprueba en cada comentario y nombre añadido del diff, también en archivos fuera de `src/` (#277).

### Al actualizar un proyecto

- Una épica `EN_CURSO` con todas sus fases `HECHA` y todas las casillas de su «Criterio de cierre» marcadas hace fallar `bin/check-docs.sh`: ciérrala (`.claude/skills/phase/cierre.md §Cierre de épica`) (#274).

## [2.46.0] — 2026-11-14

### Cambiado

- `phase/SKILL.md §Paso A` («Bloqueos previstos»): antes de dar un servicio por faltante porque no hay Docker, se corre el `check`/`up` del script de servicios del proyecto y se busca el binario en el `PATH` (#268).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un criterio con `$` en el patrón usa `grep -F` con comillas simples (#267); cada columna o campo que la fase lee o escribe se localiza en la fase o migración que la crea (#266).
- `plan-epic/SKILL.md §Épica`: cada columna de «Migraciones» se contrasta con la fase que la crea (#266); el triaje lista las filas de `.ai/PROTOCOL.md` de alcance `proyecto` en `propuesta` (#262).
- `review-epic/SKILL.md §5` y `phase/SKILL.md §Commits durante la fase`: el commit de la revisión es `chore(planning): review epic <NN>`, porque `epic-<NN>` no es un ámbito registrado (#263, #265).
- `plan-phase/SKILL.md §Coherencia interna`: el ámbito de commit que la fase estrena se registra en la primera fila del Plan de commits (#264).

### Corregido

- `bin/close-phase.sh`: `--sync` copia el `**Cambio:**` de la fila del BACKLOG en «Pendientes en otros repos» y corta en una palabra entera, también en «Esperando evidencia» (#261).

## [2.45.0] — 2026-11-10

### Cambiado

- `plan-epic/SKILL.md §Épica` («Decisiones ya tomadas»): una medida del entorno de los E2E se contrasta también con el
  workflow de la CI que los corre, y si difiere la fase que lo estrena lo lista en sus «Archivos» (#259).
- `bin/check-protocol.sh`: en cualquier rama, el ámbito de cada commit tiene que ser un transversal de
  `.ai/RULES.md §Ámbitos de commit`, `phase-<NN>-<FF>` o uno de `.ai/project/COMMIT-SCOPES.md`; si no, falla (#258).
  La protección del protocolo sigue siendo sólo de las ramas de fase.
- `plan-phase/SKILL.md §Coherencia interna` («Archivos»): la fase que crea una feature o una entidad lista
  `.ai/project/COMMIT-SCOPES.md` entre sus «Archivos» (#258).

### Al actualizar un proyecto

- Un commit con un ámbito del dominio que no esté en `.ai/project/COMMIT-SCOPES.md` hace fallar el gate «protocolo» de
  `bin/verify.sh`: regístralo antes de usarlo (la regla ya estaba en `.ai/RULES.md §Ámbitos de commit`).

## [2.44.0] — 2026-11-08

Plan 1h, fase 6 (cierre): la redacción del ejecutor, a dieta.

### Cambiado

- `phase/SKILL.md`, `phase/cierre.md` y `WORKFLOW.md` dejan de repetir reglas y de contar incidentes: cada regla vive en
  un solo sitio y los demás la citan por su sección. No se quita ninguna regla ni ningún chequeo de `bin/check-docs.sh`.
  Medido con `bin/measure-context.sh` sobre una instalación limpia: el ejecutor baja de 68113 a 62658 (laravel), de
  70283 a 64828 (nextjs) y de 72627 a 67172 (expo), un ~8 %; `cierre.md`, de 19793 a 17714 caracteres.
- **Historia que salió del cuerpo:** la regla de las órdenes sueltas la fijó la fricción #201 (una orden
  encadenada no encaja con el `allow` y se deniega sin preguntar); el motivo del aviso sobre `ScheduleWakeup` y
  `CronCreate` (reinyectan un prompt en una sesión que ya terminó); y el `gh pr edit` que falla con `gh` 2.45 («Projects (classic) is
  being deprecated»), que ahora se explica en una línea de `§Entrega`.

## [2.43.0] — 2026-11-08

Plan 1h, fase 6: E2E, permisos de lectura y redacción.

### Añadido

- `bin/check-protocol.sh` avisa (sin fallar) de un workflow que lanza `playwright test` en `pull_request` sin el filtro
  de la etiqueta `e2e`.
- `phase/SKILL.md §Tope de la fase`: pasado un contexto de ~150k o unas 150 llamadas, la fase se cierra `BLOQUEADA` con
  lo que la siguiente sesión necesita.

### Cambiado

- `plan-epic` y `review-epic`: la suite E2E entera va en el criterio de cierre de la épica y en la revisión; las fases
  sólo corren los specs que crean o cambian.
- `phase/SKILL.md` deja de repetir la regla de las órdenes sueltas y su historia (vive en `cierre.md §Entrega`).

### Al actualizar un proyecto

- Si `bin/check-protocol.sh` avisa de un e2e en cada PR, el proyecto lo filtra por etiqueta (`tests.md §Tests`).

## [2.42.0] — 2026-11-08

Plan 1h, fase 5: el cierre mecánico, por script.

### Añadido

- `bin/close-phase.sh <ESTADO> [-m "línea"]`: con la fase activa, archiva la memoria, escribe el estado en la fase
  (con «Estado final» y «Fecha» del RESULTADO) y en el mapa con la fecha, mueve el puntero, regenera las zonas
  derivadas de `STATE.md` (contadores, §Pendientes en otros repos, §Esperando evidencia, §Pospuestas, §Bloqueo activo),
  añade la línea de `§Últimos movimientos` (10 como mucho) y deja el esqueleto de `evidence/<FF>-pr.md` desde la
  plantilla del PR y el RESULTADO. Idempotente. `--sync` sólo regenera el puntero y las zonas.

### Cambiado

- `cierre.md §Cierre de fase` pasa de 17 a 16 pasos: los mecánicos (memoria, zonas derivadas, estado final, puntero,
  movimientos, esqueleto del PR) son una orden, el paso 11. Los pasos 12 a 16 se renumeran (antes 13 a 17).
- `phase/SKILL.md §Sincronización post-lectura` remite a `close-phase.sh --sync`.

### Al actualizar un proyecto

- Nada que migrar. Los stacks piden núcleo `>=2.42.0` y permiten `sh bin/close-phase.sh`.

## [2.41.0] — 2026-11-08

Plan 1h, fase 4: la memoria que se lee en frío, a dieta.

### Añadido

- `bin/archive-memory.sh` (idempotente; `--check` sólo lista): las decisiones de épicas `CERRADA` pasan enteras a
  `.ai/archive/DOMAIN.md` y dejan una línea en `DOMAIN.md §Decisiones archivadas (índice)`; las `Reemplazada por` y las
  filas `respondida` van igual, sin índice; las épicas cerradas quedan en una fila del `§Mapa de fases` (`| épica | 01
  02 03 | CERRADA | fecha |`) y sus filas por fase van a `.ai/archive/STATE.md` (semilla nueva); las filas cerradas del
  backlog van a `.ai/archive/BACKLOG.md`. Sintético de 45 decisiones, 190 rutas de contrato y 60 filas: el ejecutor
  lee 192 457 → 72 215 caracteres.
- El contrato con el repo hermano vive en `.ai/project/CONTRACT.md §Contrato con el otro repositorio` (se lee cuando la
  fase toca el contrato). Un proyecto que lo tenía en `DOMAIN.md` lo mueve el script y deja un puntero.

### Cambiado

- `bin/check-docs.sh`: el mapa admite la fila colapsada de una épica `CERRADA`; el chequeo «memoria» falla si queda por
  archivar algo de una épica cerrada o si una línea del índice no tiene su texto en el archivo.
- `bin/protocol-upgrade.sh` lanza `bin/archive-memory.sh` antes del guardián; `cierre.md §Archivo de la memoria` lo
  pide en vez de mover a mano.

### Al actualizar un proyecto

- Lanza `sh bin/archive-memory.sh` y commitea (`protocol-upgrade.sh` ya lo hace). Quien cita
  `.ai/DOMAIN.md §Contrato con el otro repositorio` pasa a `.ai/project/CONTRACT.md`.

## [2.40.0] — 2026-11-08

Plan 1h, fase 3: `check-docs` incremental.

### Cambiado

- `bin/check-docs.sh`: la sección «2. Fases» salta las fases `HECHA` de épicas `CERRADA` cuyo archivo no cambió
  respecto a `origin/main` (o `main`); sólo comprueba que su cabecera sigue igual que el mapa, en una pasada. Nuevo
  `--all`, que las revisa todas (sin git ni rama base también se revisan). Las secciones 14 y 15 miran sólo las fases
  que tienen lo que comprueban (un `grep` sobre todas, y «Ver en staging» en una sola pasada de `awk`).
  25 épicas y 125 fases en el VPS: 49 s → 12 s.
- `bin/protocol-upgrade.sh` lanza el guardián con `--all`.

## [2.39.0] — 2026-11-08

Plan 1h, fase 2: `verify` según lo que cambió.

### Añadido

- `bin/verify-seal.sh`: sella en `.git/verify-green` el hash del árbol de código tras un `bin/verify.sh` completo en
  verde, y dice si desde entonces sólo cambiaron documentos. La lista de rutas de documentos vive sólo ahí.

### Cambiado

- `bin/signoff.sh`: si sólo cambiaron documentos desde el verde, el status dice «reutiliza el verde de `<sha>`».
- `phase/SKILL.md §Verificación` y `cierre.md §Entrega` explican el sello; la regla (`bash bin/verify.sh`) no cambia.

## [2.38.0] — 2026-11-08

Plan 1h, fase 1: las sesiones terminadas dejan de ocupar memoria.

### Añadido

- `bin/end-session.sh` y la skill `/end-session`: marcan la sesión como terminada
  (`~/.claude/session-close/<id>`); en el VPS, `rc-reaper.timer` la cierra cuando el turno acaba.
- `sync-main/SKILL.md §3`: tras un sync correcto, lanza `/end-session`. Los `settings.json` de los tres stacks
  permiten `sh bin/end-session.sh*`.

## [2.37.0] — 2026-11-08

Lote de fricciones de `base-web` y `base-api` (#243, #245, #246, #247, #248).

### Cambiado

- `reviewer.md §Qué devuelves` y `review/SKILL.md` (paso 4): el informe llega como el último bloque de texto de
  asistente del subagente, no como un registro `"type":"result"` (#248).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que compone un componente compartido se
  contrasta con sus props, y un dato nuevo que cruza `src/shared/`, con el esquema o el tipo que lo recibe (#247).
- `phase/SKILL.md §Qué fase se ejecuta` y `close/SKILL.md`: `/phase` reanuda sin preguntar una `EN_CURSO` si se
  está en la rama de la fase; sólo remite a `/close` si la persona lo pide o no se está en su rama (#246).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: quien pasa el dato a lo que el entregable muestra está en
  «Archivos» y cuenta en el tope (#245).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que acepta `null` con significado nombra qué
  hace `""` y lo pide en sus tests (#243).

## [2.36.0] — 2026-11-05

Lote de fricciones de `base-web` (#234, #235, #236, #237, #238, #239, #240).

### Cambiado

- `.ai/WORKFLOW.md §6`: un paso de preparación del repo hermano que exigen los E2E va en `bin/e2e-services.sh check` y
  en el workflow de la misma fase; `phase/cierre.md §Entrega`: tras empujar se mira `gh pr checks` y un check en rojo
  va al reporte (#240).
- `phase/SKILL.md §Qué fase se ejecuta` y `close/SKILL.md`: una fase `EN_CURSO` dejada a medias se reanuda con
  `/phase` si la persona lo pide, como una `BLOQUEADA`, sin pasar por `/close` (#238, #239).
- `phase/SKILL.md §Paso A`: el contraste de órdenes con el `allow` sólo vale en `dontAsk`/`default`; con permisos
  omitidos sólo cuenta el `deny` (#237).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: una fase que alarga una lista cerrada mide la suite con el
  elemento añadido y autoriza cada aserción que cuente esa lista (#236).
- `plan-epic/SKILL.md §Épica` y `plan-phase/SKILL.md`: un fallo intermitente se cierra con un test que falla en la base
  y pasa en la rama, no con N pasadas en verde (#235).
- `plan-phase/SKILL.md` y `plan-epic/SKILL.md §Épica`: cada «(hoy N)» sale de una salida real y una orden de «hoy»
  no numérico lo lleva literal (#234).

## [2.35.0] — 2026-11-04

### Cambiado

- El protocolo ya no exige un modelo concreto: `plan-epic` y `plan-phase` pierden su §Modelo (planificar ya no
  requiere Opus) y el agente `reviewer` ya no fija `model: sonnet`, así que hereda el de la sesión.

## [2.34.0] — 2026-11-04

Lote de fricciones de `base-web` y `base-api` (#225, #226, #227, #228, #229).

### Cambiado

- `plan-epic/SKILL.md`: las cifras del criterio de cierre que una fase posterior puede mover van como cota, y «ningún
  test existente cambia» exige un `grep` previo (#225).
- `plan-phase/SKILL.md`: lo que la fase afirma de una orden o un config se contrasta con el código (#228); la ruta de
  una evidencia es siempre `.ai/epics/<NN-slug>/evidence/<FF>-<nombre>.txt` (#229).
- `phase/cierre.md`: el reporte final lleva la URL completa del PR en una línea propia (#226); «Ver en staging» no añade
  casilla `[humano]` en una fase de código, que el guardián rechaza (#227).

## [2.33.0] — 2026-11-01

Lote de fricciones de `base-web` y `base-api` (#197, #198, #199, #201, #208, #209, #210, #212, #213, #214, #219, #220, #221).

### Añadido

- `bin/check-docs.sh`: una fila del backlog con otro número de celdas que su cabecera avisa (#208), el `#` de
  `.ai/PROTOCOL.md` es único entre la tabla y su archivo (#210), y una fase `HECHA` con «Ver en staging» rellenado
  exige una URL http(s) (#219). Casos `8c`, `13d`, `15u` y `15h` en `tests/lib.sh`.
- `.ai/project/README.md` (semilla): secciones «Staging» (dominios, despliegue al fusionar, semilla) y «Planificación»
  (#219, #221).
- `plan-epic/SKILL.md`: entrega de la planificación sin preguntar, con rama `chore/plan-epic-<NN-slug>`, commit y PR
  (#221); lectura por secciones y mediciones delegadas (#220); fase de corrección tras los E2E finales (#212); las
  afirmaciones de exclusividad observan todos los caminos (#209).
- `.ai/WORKFLOW.md §4`: cómo medir un fallo intermitente, que no gasta intentos (#197).

### Cambiado

- `phase/SKILL.md`: órdenes sueltas, `Write`/`Edit` y `run_in_background` desde el Paso A (#201); para si falta
  «Staging» y el cambio se ve. `phase/cierre.md`: «Ver en staging» lleva la URL completa y una casilla `[humano]`.
- `review/SKILL.md` paso 1: la base puede ser la rama desde la que se abrió la fase (#214); sin `$(…)` ni `--grep`
  (#198). `plan-phase/SKILL.md`: sin comillas invertidas en un criterio (#199) y lectura por secciones (#220).
- `.ai/WORKFLOW.md §2.8`: el permiso de una orden no sustituye el STOP & ASK de un `composer update` (#207).


## [2.32.0] — 2026-10-31

### Añadido

- `bin/session-tokens.sh` (`docs/plan-1g.md`): los tokens que gastó la sesión actual (total y desglose input, output,
  cache_creation y cache_read), por modelo y por origen (sesión y cada subagente) y los 5 turnos más caros con su
  herramienta. Lee el transcript de `~/.claude/projects/`, deduplica por `message.id` y no depende de nada más que
  `sh` y `python3`; sin transcript sale 0 y lo dice.
- `phase/cierre.md §Reporte final` y los finales de `plan-phase/SKILL.md` y `plan-epic/SKILL.md`: una línea con el
  total de tokens; el detalle va a `evidence/<FF>-tokens.txt`.

## [2.31.0] — 2026-10-31

### Añadido

- Bloque «Ver en staging» en el cierre de fase (`docs/plan-1f.md`): si el cambio se ve, el RESULTADO y el cuerpo del PR
  dan las URLs exactas, los pasos y los datos como pasos manuales (staging no tiene semilla), y cómo abrir la app
  móvil; «—» si no se ve. Valen tras el merge. Lo recogen `phase/cierre.md` (§Cierre de fase y §Reporte final) y
  `.github/pull_request_template.md`.
- `bin/check-docs.sh` (15): una fase `HECHA` con el encabezado «Ver en staging» no lo deja sin rellenar.

## [2.30.0] — 2026-10-30

### Cambiado

- `phase/SKILL.md §Paso A — Orientación`: ninguna fase espera ya un visto bueno. El ejecutor da sus tres viñetas y
  sigue por el Paso B en el mismo turno; sólo para si hay algo que la persona tiene que decidir o hacer antes (una
  pregunta abierta o un supuesto roto que no es mecánico, una orden que no cabe en el `allow`, un bloqueo previsto
  del entorno). Reanudar sigue la misma regla, y el título del Paso B pierde «sólo con visto bueno explícito». La
  persona dio «Adelante» a todas las fases hasta ahora: la parada no decidía nada y costaba un turno que volvía a
  cargar la fase. Lo recogen también `plan-phase/SKILL.md`, `phase/cierre.md`, `.ai/WORKFLOW.md`, `README.md` y
  `docs/guia.md`.
- `plan-phase/SKILL.md §Fases ligeras`: lo que distingue a una ligera es sólo su revisión y su cierre reducidos; no
  pararse en el Paso A ya vale para todas.
- `plan-phase/SKILL.md §Reglas de corte`: una fase llega a **unos 20 archivos de código** (eran 10) y se revisa en
  veinte minutos (eran diez).

## [2.29.0] — 2026-10-28

### Añadido

- Casilla `[entorno]` en «Criterios de éxito»: un criterio que se puede ejecutar tal como está escrito, pero no en el
  entorno donde corre la fase (Docker en un VPS). Vale en una fase de cualquier tipo, también de código: la pone la
  persona, no la IA, cuando el Paso A o el cierre descubre el bloqueo, y la fase cierra `ESPERA_EVIDENCIA` hasta que
  el criterio se ejecuta donde sí se puede. `bin/check-docs.sh` deja de exigir que una `ESPERA_EVIDENCIA` sea de
  operación o de validación externa: basta con una casilla `[humano]` o `[entorno]` abierta y ninguna otra sin
  marcar; `[humano]` sigue rechazada en una fase de código. Descrito en `phase/cierre.md §Evidencia humana`,
  `.ai/WORKFLOW.md §2.10`, `phase/SKILL.md`, `close/SKILL.md`, `plan-phase/SKILL.md`, `agents/reviewer.md` y la
  plantilla del PR. `tests/lib.sh` prueba las dos direcciones (casos `2y` y `2z`). Una fase ejecutada en un VPS sin
  Docker sólo pudo cerrar `BLOQUEADA`, tras dos STOP & ASK, por una causa del entorno y no del código (#185).

## [2.28.0] — 2026-10-28

### Cambiado

- `phase/cierre.md §Entrega` (paso 3): si `gh pr edit --body-file` falla (con `gh` 2.45: «Projects (classic) is being
  deprecated», y no cambia el cuerpo), el mismo cuerpo con `gh api -X PATCH …/pulls/<N> -F body=@<archivo>` (#189).
  `tests/structure.sh` comprueba ahora también esa orden frente al `allow` de cada stack.
- `phase/SKILL.md §Paso A — Orientación`: si la comprobación de los servicios que necesita un criterio sale con error,
  o la herramienta que pide no existe en el entorno (`docker: not found`), va en las viñetas como bloqueo previsto,
  con la orden y su salida. Una fase ejecutada en un VPS sin Docker descubrió al cierre que no podía levantar los
  servicios de sus E2E, tras dos STOP & ASK (#186).
- `review/SKILL.md` (paso 1): la base de la revisión es el merge-base de la rama de la fase con su rama base, no el padre
  del commit de arranque: un commit de la fase hecho antes del de arranque quedaba fuera del diff revisado (#187).
- `phase/cierre.md §Cierre de fase` (paso 5): lo que el RESULTADO deja para una condición futura lleva su fila
  `diferido — <condición observable>` en `.ai/BACKLOG.md`, y el RESULTADO la cita por su número. Tres fases dejaron «para
  R3» o «si aparece un cuarto» sólo en su prosa, y no llegó al BACKLOG hasta la revisión de la épica (#184).
- `plan-phase/SKILL.md §Fases redactadas por adelantado` y `phase/cierre.md §Cierre de fase` (paso 2): una fase no
  afirma en un test la ausencia de lo que una fase posterior de su épica va a añadir; si lo hace, la posterior lo
  nombra en su §4 como cambio autorizado, y «Lo que la siguiente fase necesita saber» nombra los casos que fijan un
  estado provisional. Una fase fijó «un admin no tiene menú» y las dos siguientes pararon a preguntar al ver que su
  trabajo lo deshacía (#183).

## [2.27.1] — 2026-10-28

### Corregido

- `bin/check-docs.sh` y `bin/sync-main.sh` vuelven a pasar `shellcheck`: fuera `has_phase`, que nadie llama desde que
  las referencias a fases se comprueban en una pasada de `awk` (2.27.0), y las directivas de lo que se parte o se
  escribe tal cual a propósito. Mismo comportamiento.

## [2.27.0] — 2026-10-28

### Cambiado

- `bin/signoff.sh` (paso 4, la CI en su lugar): cuando lanza `verify.yml`, dice que el PR sigue BLOCKED hasta que la
  CI publique el status, en vez de dar a entender que quedó firmado. Lo publica el último paso de `verify.yml`
  de cada stack (#179).
- `bin/check-docs.sh` lanza la mitad de procesos (de ~1.900 a ~550 por ejecución, de unos 3 s a 1,7 s en un proyecto
  de prueba): las referencias a secciones y a fases se comprueban en una pasada de `awk` y no con tres procesos por
  referencia, y el bucle por fase lee sus campos con un `sed` que para en la primera coincidencia, en vez de
  `sed | head`, y consulta el archivo de la fase sin comentarios en vez de pasarlo por una tubería cada vez. Mismos
  mensajes y mismos casos de `tests/lib.sh`. En un proyecto con muchas fases (70) pasaba de varios segundos a decenas.
- `install.sh`: `put` crea la carpeta de cada archivo sólo si falta y sin `dirname`, y `sha` no pasa por `cut`: ~200
  procesos menos por instalación.

## [2.26.0] — 2026-10-27

### Cambiado

- `bin/check-docs.sh` (chequeo «fases»): el corte de la evidencia de `bin/verify.sh` lo puede fijar el proyecto con
  `EVIDENCE_FROM=AAAA-MM-DD` en `.ai/project/verify.conf`; sin esa línea vale el del kit (2026-10-23). `tests/lib.sh`
  lo prueba con el caso 2ec (#176).
- `bin/protocol-upgrade.sh`: un proyecto que viene de antes de core 2.22.0 recibe `EVIDENCE_FROM=<día del upgrade>` en su
  `.ai/project/verify.conf`, y lo cerrado hasta entonces es historia: antes, el upgrade dejaba el guardián en rojo en
  un proyecto con fases `HECHA` cerradas tras el 2026-10-23, que habían resumido la salida de `verify.sh` en una línea
  (#176). `tests/run.sh` prueba los dos casos (con y sin la línea).

## [2.25.0] — 2026-10-27

### Añadido

- `bin/signoff.sh --fast`: firma el check «verify» con `bash bin/verify.sh --fast` (sólo los gates baratos) y lo dice
  en la descripción del status. `tests/run.sh` prueba el caso y el argumento desconocido (sale 2).

### Cambiado

- `bin/protocol-upgrade.sh` firma con `--fast`: el upgrade sólo toca archivos del protocolo, y el verify completo
  (instalar, tests, build y E2E del proyecto) tardaba minutos sin probar nada del upgrade. El cierre de una fase sigue
  firmando el verify completo.

## [2.24.0] — 2026-10-27

### Corregido

- `bin/sync-main.sh`: una rama sin PR (la de un worktree de sesión) que está limpia y es ancestro de `origin/main` se
  adelanta con `--ff-only`, sin cambiar de rama y saliendo 0; con commits propios sigue parando. `tests/run.sh` prueba
  los dos casos (#169).

### Cambiado

- `sync-main/SKILL.md`: la fila de la salida «sin PR: avanzada» y el aviso de que `git switch main` puede fallar en un
  worktree (#169).
- `phase/SKILL.md §Rama de la fase`: si la rama de la fase está sacada en otro worktree, se crea
  `phase/<NN-slug>/<FF>-<sufijo>` desde `origin/<base>` en vez de forzarla o empujar con `<rama>:<otra>` (#171).
- `phase/cierre.md §Entrega`: el push usa la rama con su nombre (sufijo incluido) y, si `sh bin/signoff.sh` se
  deniega, no se insiste ni se publica el status a mano: el reporte da a la persona el workflow `verify` o la orden
  (#168). La propuesta de meter `signoff.sh` en el `allow` ya estaba hecha en los stacks.

## [2.23.0] — 2026-10-27

### Corregido

- `bin/sync-main.sh` (paso 4): con la rama base sacada en otro worktree (sesiones de la nube), ya no falla con «no pude
  cambiar a main» tras un PR fusionado. Detecta el caso con `git worktree list --porcelain`, deja HEAD suelto en
  `origin/<base>`, borra la rama del PR como siempre, sale 0 y dice dónde está sacada la base. El error de
  `git switch` ya no se oculta (#167). `tests/run.sh` lo prueba con un worktree de `main`.

### Cambiado

- `phase/SKILL.md §Rama de la fase`: la rama de la fase se crea con `git switch -c phase/<NN-slug>/<FF> origin/<base>`
  tras el `git fetch`, en vez de `git switch <base>` y `git pull --ff-only`, que fallan en un worktree enlazado (#167).
- `sync-main/SKILL.md §2`: «base sacada en otro worktree» es un éxito, no un error de la persona (#167).

## [2.22.0] — 2026-10-22

### Añadido

- `bin/check-docs.sh` (chequeo «memoria»): falla si una fila de `.ai/BACKLOG.md` sigue `planificado — NN/FF` y esa fase
  está `HECHA`. `tests/lib.sh` lo prueba con los casos 13r (falla) y 13q (una fase que no está `HECHA`, pasa) (#152).
- `bin/check-docs.sh` (chequeo «fases»): una fase `HECHA` con `**Fecha:**` del 2026-10-23 o posterior cuya
  «Verificación» marca `bin/verify.sh` tiene que enlazar un archivo de `.ai/epics/<NN-slug>/evidence/`. Las cerradas
  antes no se exigen: en `base-web`, 19 de 73 fases `HECHA` no enlazan evidencia y pasarían a rojo. `tests/lib.sh` lo
  prueba con los casos 2ev (falla), 2ek (con su archivo) y 2eh (una fase anterior al corte) (#147).

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo` (primera viñeta): un criterio que cuenta los tests de un
  `--filter=<prefijo>` se ejecuta también con los archivos nuevos de la fase, o el filtro se nombra de modo que no los
  recoja: `--filter=UpdateTenant` pasó de 44 a 48 tests al crear la fase `UpdateTenantRequestTest` (#145).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (primera viñeta): un criterio con «hoy N» se ejecuta en la rama
  base y se copia su salida real, y un ancla que puede aparecer en el texto de otras fases (un número de fase) se ancla
  a `Origen:` o a un nombre propio: «`grep … | grep -c 'fase 06/06'` imprime 1 (hoy 0)» ya daba 1 al empezar (#157).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (viñeta de los tests que ya tiene la función): cuando la fase
  autoriza cambiar aserciones de tests existentes por un cambio de datos o de configuración, qué aserciones cambian se
  mide aplicando el cambio y corriendo esos tests, no leyéndolos, y la salida va al §2. Leerlos dejó tres aserciones de
  `permissions` fuera de lo autorizado (#155).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (misma viñeta): los tests que afirman el contenido completo de
  una lista, una tabla o un orden que la fase amplía se buscan al planificar y el §4 los nombra como cambio autorizado,
  con su aserción nueva, en vez de «sólo casos nuevos» (#151).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (viñeta nueva, tras la de las filas `diferido`): una fase que
  cambia una invariante lista las Actions, los Requests y los tests que ya la escriben o la suponen y decide cuáles toca,
  y cada fila abierta del BACKLOG cuyo `Destino` es su épica, o cuyo Hallazgo nombra la fase, sale en un entregable o
  en «No tocar» con su motivo. La propuesta decía «con la fase como destino»; el `Destino` del BACKLOG es una épica
  (#158).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (viñeta nueva, tras la de los documentos que cita el §2) y
  `plan-epic/SKILL.md §Épica` (Riesgos): los símbolos que la fase empieza a usar se buscan en `.ai/project/` y en las
  notas vendorizadas del stack, si las trae (`docs/vendor/`, sólo en nextjs: el núcleo no la cita como archivo); una
  frase con «hoy», «aún no» o «todavía» que la fase deja falsa entra en sus «Archivos», y un riesgo que dice cómo medir
  algo se contrasta con la «Trampas» de esa nota (#161).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (viñeta del archivo generado): los archivos que dejan de compilar
  al regenerar un tipo del contrato (fixtures tipados) van en la misma fila que lo regenera. Regenerar `schema.d.ts`
  dio `TS2741` en cinco fixtures que el plan arreglaba en otra fila (#149).
- `.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir tal como está escrito`: cuando el Tech Lead autoriza
  cambiar el comando de un criterio, la misma pregunta busca ese comando en el «Criterio de cierre» del epic-plan y
  propone el mismo cambio. En `base-api` 04/03 y 04/02 las casillas E4 y E5 siguieron igual hasta la 04/07 (#146).
- `phase/cierre.md` (paso 7 y §Archivo de la memoria): al dejar una fase `HECHA`, toda fila del BACKLOG `planificado —
  NN/FF` que la cita se cierra y se archiva en el mismo commit (#152).
- `phase/cierre.md` (paso 3): la salida de `bash bin/verify.sh` va siempre a `evidence/<FF>-verify.txt`, sin contar
  líneas. La fase 04/03 de `base-api` la resumió en una línea y el guardián no lo veía; el tope de 40 líneas sigue
  valiendo para el resto de criterios (#147).

### Corregido

- `bin/protocol-feedback.sh`: un `|` suelto en el texto de una fila (dentro de un bloque de código: `grep … | grep -c`)
  ya no parte la fila en columnas y corta el issue en ese punto; se vuelve a unir. Los issues #152 y #157 salieron sin
  propuesta por esto. `tests/run.sh` lo prueba con una fila que lleva el `|` antes de su propuesta (#152, #157).

### Al actualizar un proyecto

- Un `.ai/BACKLOG.md` con una fila `planificado — NN/FF` de una fase ya `HECHA` hace fallar `bin/check-docs.sh`: se
  cierra (`cerrado — NN/FF`) y se pasa a `.ai/archive/BACKLOG.md`, como cualquier fila cerrada.
- Una fase que se cierre `HECHA` desde el 2026-10-23 guarda la salida de `bin/verify.sh` en `evidence/<FF>-verify.txt`
  y la enlaza desde «Verificación»; si no, `bin/check-docs.sh` falla. Las fases ya cerradas no cambian.

## [2.21.0] — 2026-10-21

### Añadido

- `bin/protocol-feedback.sh --persona <alcance> <NN/FF> "<texto>"`: abre un único issue con lo que añade el Tech Lead
  al ver el PR, y no escribe ningún archivo. Con el PR ya empujado, una fila nueva de `.ai/PROTOCOL.md` pediría otro
  commit y otro verify firmado. `tests/run.sh` lo prueba con un `gh` simulado, con argumentos inválidos y sin `gh`.

### Cambiado

- `phase/cierre.md`: la retro desaparece como ceremonia. §Retro del protocolo pasa a §Fricciones del protocolo, de 7
  pasos a 4: se anotan al ocurrir, pasan a filas de `.ai/PROTOCOL.md` (paso 6 del cierre) y se envían **siempre y sin
  preguntar** (paso 14, `sh bin/protocol-feedback.sh`) antes del commit de cierre. Se acabaron las 5 categorías
  obligatorias («nada — porque…» en cada una), la pregunta bloqueante al Tech Lead antes de ver el PR y el commit
  `chore(phase-NN-FF): retro`: el cambio a `enviada — ai-protocol#N` entra en el commit `close`. El cierre pasa de 18
  pasos a 17 y el cuerpo del PR lista ya los issues enviados. §Reporte final ofrece al Tech Lead añadir algo desde su
  papel, en una línea del chat; si responde, `--persona`. El filtro de lo enviado lo hace `/kit-feedback`.
- `.ai/PROTOCOL.md` (cabecera), `.ai/WORKFLOW.md`, `.github/pull_request_template.md`, `README.md §Principios`,
  `docs/guia.md` y `docs/modos.md`: dicen «fricciones del protocolo» donde decían «la retro».

## [2.20.0] — 2026-10-21

### Añadido

- `bin/signoff.sh`: firma el check `verify` del PR con el verify local. Comprueba que el árbol está limpio (también
  lo no versionado) y que HEAD es lo que hay en origin, corre `bash bin/verify.sh` completo y publica el resultado
  en ese commit como el *commit status* `verify` (`success` o `failure`) con `gh api`. Si no puede publicarlo, lanza
  `gh workflow run verify.yml --ref <rama>`, que deja el mismo check, y si tampoco puede, imprime esa orden y sale 3.
  En octubre, la CI hospedada repetía en cada push el mismo verify que la sesión acababa de pasar: en base-web, 1.054
  minutos de Actions en 21 días, ≈154 por día. `tests/run.sh` lo prueba con un `gh` y un `bash` simulados.
  `tests/structure.sh` exige que §Entrega lo cite y que cada stack deniegue publicar un status a mano.

### Cambiado

- `phase/cierre.md`: la retro va **antes** de la entrega (pasos 16 y 17 de §Cierre de fase) y la fase se empuja una
  sola vez. §Entrega es push, `sh bin/signoff.sh` y PR, y lo que falle al entregar va al reporte final, sin otro
  commit. El push de la retro, que sólo tocaba documentos, relanzaba la CI entera del PR: 46 de 89 ramas de base-web
  tuvieron dos ejecuciones, y el 23 % de sus minutos fueron ejecuciones canceladas por ese segundo push.
- `bin/protocol-upgrade.sh` firma su PR con `bin/signoff.sh` después del push. La espera de la CI decide como antes:
  sin firma, el PR no tiene `verify`.
- `.github/pull_request_template.md`, `protocol-upgrade/SKILL.md` y `plan-phase/SKILL.md`: la firma, y Lighthouse
  confirmado por la pasada semanal.

### Al actualizar un proyecto

- El ruleset de `main` (y de `epic/*`) exige el check `verify` **sin origen fijo** (`docs/modos.md §Proteger main en
  GitHub`). Con el check atado a GitHub Actions, el status de `bin/signoff.sh` no cuenta.
- `gh` necesita permiso para escribir los statuses del repo: lo da un token clásico con `repo`, o uno de grano fino
  con *Commit statuses: write*.

## [2.19.0] — 2026-10-20

### Añadido

- `install.sh`: la clave `"moved"` de un manifiesto (`"<ruta anterior> <ruta nueva>"`) renombra una semilla que el
  kit cambió de nombre. `--upgrade` la renombra en el proyecto, con su contenido, antes de copiar semillas; sin
  ella la nueva se habría copiado al lado de la vieja, y las herramientas que buscan por nombre se quedan con una
  de las dos. Si el proyecto tiene las dos, avisa como conflicto y no toca ninguna. `--dry-run` lo cuenta sin
  escribir. `tests/structure.sh` comprueba que la nueva es una semilla del paquete y que el paquete ya no lista la
  anterior (#131).

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un criterio o una regla que depende del tiempo (un cupo,
  una ventana, «otra vez enseguida») se contrasta con la duración medida de la orden que lo ejercita, no sólo con su
  sintaxis. Una fase fijó el id de la pasada de los E2E en el minuto de arranque y pidió relanzarlos «nada más
  acabar»: la pasada dura unos 24 s, y la segunda repetía la IP (#132).
- `plan-phase/SKILL.md §Coherencia interna` («Plan de commits (§9)»): cada archivo de «Crear» y «Modificar», también
  un documento del proyecto, cae en una fila: la del entregable que lo causa (`con la fila N`) o una propia; «al
  cierre» sólo vale para lo que el cierre ya escribe. Una fase listó `FEATURES.md` y tuvo que improvisar un commit
  fuera del plan (#133).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: cada criterio de §5 se mide también contra el estado final
  previsto (lo que la propia fase crea o cambia), y se comprueba que ningún criterio contradice a otro. Dos criterios
  de una fase, un `grep` sin salida sobre `tests/` y las mismas funciones en `tests/Support/`, no se cumplían a la
  vez (#141).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un `grep` que cuenta definiciones no ancla el patrón con `^` si
  el código nuevo puede ir precedido de `export`, `async` o `default`. Un criterio con `^function first` esperaba las
  2 líneas del ayudante compartido y, al exportarse, imprimía 0 (#134).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que depende del efecto de una librería en un
  entorno concreto fija el criterio observable y deja el mecanismo al ejecutor, o pide medirlo con un cambio mínimo
  antes de prescribirlo. Una fase prescribió un middleware de `openapi-fetch` que Next 16 registraba al prerenderizar
  (0 mensajes sin él, 10 con él) y hubo que cambiar de mecanismo (#136).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: una fila que cambia algo de lo que se genera un archivo que
  un gate compara con el commiteado (el contrato, unos tipos) incluye su regeneración en la misma fila, y lo que el
  §2 afirma de ese archivo se mide ejecutando el generador con el cambio. Una fila que cambió un `authorize()`
  añadió un 403 al OpenAPI generado y `bash bin/verify.sh --fast` salió rojo hasta la fila siguiente (#142).
- `plan-epic/SKILL.md §Épica` («Criterio de cierre»): cada afirmación del Objetivo tiene al menos una casilla que la
  observa tal como está escrita (la línea de log entera, no un campo; todos los ayudantes del tipo que nombra); si no
  se puede observar, la afirmación se acota en el Objetivo. En una épica de corrección, contar filas archivadas no
  sustituye a esa casilla. Una épica cumplió su criterio y dos afirmaciones del Objetivo quedaron `parcial` (#138).
- `plan-epic/SKILL.md §Épica` («Criterio de cierre»): cada comando del criterio de cierre se mide también contra el
  estado final previsto de las fases, y un `grep -c` de un símbolo cuenta todas sus apariciones (el `use` y el
  `implements`). Dos de trece criterios de una épica no salieron como estaban escritos al cerrarla (#143).
- `phase/SKILL.md §Paso B` (punto 3): la entrada cerrada (`< /dev/null`) es para los CLI que pueden preguntar (shadcn,
  `init`, `create-…`). Una orden que el `allow` ya autoriza tal cual (`npm i --save-exact …`) se lanza sin redirección
  ni tubería. `npm i --save-exact -D eslint-plugin-jsx-a11y@6.10.2 < /dev/null | tail -8` se denegó, y la misma orden
  suelta pasó a la primera: el punto 3 y `cierre.md §Entrega` chocaban en una orden que no pregunta (#135).
- `.ai/WORKFLOW.md §2.10`: un criterio de éxito mal escrito de forma mecánica (un ancla, una errata, un número que dejó
  la fase anterior), que se corrige sin cambiar lo que observa ni su umbral, se arregla y va a «Divergencias
  documentación ↔ código» con la orden original y su salida; todo lo demás sigue parando. `phase/SKILL.md §Paso A`
  remite a esa definición. Hasta ahora §2.10 mandaba parar siempre y el Paso A dejaba corregir lo mecánico: una fase
  quitó un `^` en el cierre y lo declaró sin STOP & ASK (#139).

## [2.18.0] — 2026-10-20

### Cambiado

- `plan-phase/SKILL.md §Modelo` y `plan-epic/SKILL.md §Modelo`: planificar (una fase, una épica o un paquete de
  tareas) exige Opus 5.5 o un modelo superior. Si la sesión corre con Haiku, Sonnet u otro modelo inferior, la skill
  no planifica: pide a la persona que cambie de modelo (`/model`) y para. Un plan flojo no falla al escribirlo, falla
  en cada fase que se ejecuta sobre él. Es una regla del texto y no un `model:` del frontmatter: éste fijaría Opus
  incluso a quien planifica con un modelo superior.

## [2.17.0] — 2026-10-19

### Añadido

- `.claude/skills/review-epic/SKILL.md` (`/review-epic`): revisa una épica `CERRADA` en una sesión nueva. Contrasta
  cada afirmación del «Objetivo» con el repo (el «Criterio de cierre» sólo prueba lo que se escribió como comando),
  la coherencia entre fases y cómo se ejecutó, y escribe «## Revisión de la épica» en el epic-plan con un veredicto
  (`CUMPLIDA`, `CON AJUSTES`, `NO CUMPLIDA`). Cada hallazgo acaba con destino: una fila de `.ai/BACKLOG.md` (ajustes y
  mejoras) o de `.ai/PROTOCOL.md` (proceso), y la skill **pregunta** si se planifica una épica de corrección en
  lugar de esperar al umbral de 25 filas. Hasta ahora esa revisión se hacía a mano y sus hallazgos no tenían un
  camino al plan.

### Cambiado

- `phase/cierre.md §Cierre de épica`: al cerrar la épica, el reporte menciona `/review-epic`.
- `plan-epic/SKILL.md §Épica` (triaje del backlog): las filas que dejó una `/review-epic` y que la persona llevó a
  una épica de corrección son su base y reciben su `Destino` al planificarla.
- `CLAUDE.md §Qué hace cada sesión`: la fila de `/review-epic`.

## [2.16.0] — 2026-10-19

### Cambiado

- `plan-phase/SKILL.md §Reglas de corte`: el tope de «unos 10 archivos» cuenta sólo archivos de código: el código,
  los tests, las migraciones, la configuración y los `.md` que cambian el comportamiento del protocolo
  (`.ai/rules/`, `.claude/skills/`, las plantillas). No cuentan la documentación (`docs/`, `.ai/project/`, la propia
  fase, `STATE.md`, `BACKLOG.md`), los archivos generados (baselines, lockfiles, snapshots) ni las traducciones. La
  regla original decía «con lógica nueva» y se perdió al pasar a la skill; en la práctica, las excepciones que se
  aprobaron eran siempre por archivos de ese tipo, y los `.md` se revisan en mucho menos tiempo que el código.

## [2.15.1] — 2026-10-19

### Cambiado

- `phase/SKILL.md §Paso 0` (punto 0): si la persona lanzó `/compact` y `/sync-main` por su cuenta antes de `/phase`,
  eso cuenta como la petición expresa de seguir en la sesión y no se le pide nada más. El texto no decía si lanzarlos
  sin que se le pidieran era esa petición, y el ejecutor lo tuvo que interpretar (#128).

## [2.15.0] — 2026-10-18

### Cambiado

- `reviewer.md §Qué lees` y `§Qué compruebas` («Alcance»): el revisor lee también «Preguntas abiertas» (§8) de la
  fase, y no marca bloqueante un archivo fuera de los «Archivos» que una respuesta de la persona ahí autoriza. Un
  archivo autorizado en un STOP & ASK de esa sección se marcó bloqueante (B1) porque el revisor no lee §8 (#125).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que es un trait, una interfaz o una clase
  sin usuario en el código de producción comprueba si el análisis estático del stack lo acepta, y si no, lista su
  archivo de configuración en «Modificar». Un trait cuyo único usuario era una fixture de test falló el gate de
  PHPStan y el arreglo no estaba en los «Archivos» (#124).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: el chequeo de `GLOSSARY.md` (#68) cubre también un
  concepto nuevo del dominio que sólo aparece al nombrar un archivo o una clase del §4, no sólo los términos del
  objetivo y los entregables. `CurrentTenant`, nombrado así, no listó `GLOSSARY.md` y la revisión lo señaló
  después (#123).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que hace fallar una configuración inválida
  dice si es al arrancar la aplicación o al primer uso, porque con un binding perezoso no son lo mismo. Un
  entregable que sólo decía «al arrancar» se interpretó distinto al ejecutar y se declaró en «Decisiones tomadas
  durante la ejecución» (#122).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: el chequeo de #101 (una función que cambia lo que
  devuelve) nombra explícitamente que una factoría de test es una función a estos efectos. Una fase que cambió lo
  que crea por defecto `UserFactory` rompió los tests de fases anteriores que la usaban, y no estaban en los
  «Archivos» (#121).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que castea una columna de un pivote
  comprueba si la relación lo admite directamente o necesita una clase auxiliar (en Eloquent, una clase `Pivot`
  propia), y la lista en «Archivos». Una fase que casteaba el `role` de un pivote sin preverla tuvo que parar y
  preguntar (#120).

## [2.14.1] — 2026-10-17

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo`: la viñeta de #101 (una función que cambia de dónde lee su
  entrada) cubre también lo que la función devuelve y el entorno de los tests (`test.env`). Si un test existente
  tendría que cambiar, se le pregunta al Tech Lead al planificar (`WORKFLOW.md §Un test existente tendría que
  cambiar`), y la respuesta va al §7 y al §4. Una fase decía de `env.test.ts` «casos nuevos; los que hay no
  cambian», pero añadir `LOG_LEVEL` a `serverEnvSchema` y a `test.env` hacía que `readServerEnv()` devolviera ese
  campo y rompía un `toEqual`; se vio en el Paso A y costó una pregunta (#116).

## [2.14.0] — 2026-10-16

### Cambiado

- `plan-phase/SKILL.md §Coherencia interna` («Plan de commits»): si el arreglo de lo que marca una regla sólo sale con
  la regla activa (un `--fix` automático), regla y arreglo van en la misma fila. El #109 pedía lo mismo que #105
  (el arreglo antes que la regla) y este caso, en el que ese orden no se puede cumplir (#109).
- `plan-phase/SKILL.md §Coherencia interna` («Archivos»): una fase que instala una dependencia lista
  `.ai/project/DECISIONS.md` en «Modificar». `WORKFLOW.md §Dependencia nueva` manda la fila, pero la fase no listaba
  el archivo y costó una pregunta en el Paso A (#110).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: lo que la fase sube como artefacto de una herramienta en la CI
  se mide ejecutándola con `CI=true`, y la fase dice qué archivos produce allí y con qué opción. Una fase pedía
  `npx playwright test` en la CI y subir su informe, pero en la CI la herramienta usa el reporter `dot`, sin informe,
  y la configuración era de «No tocar»; se interpretó en el arranque (#111).
- `plan-phase/SKILL.md §Coherencia interna` («Nombres»): los comentarios y los nombres de un workflow o un script del
  proyecto van en inglés (`RULES.md §Lista negra`, regla 11); el runbook y el README, en el idioma de la documentación.
  Una fase de operación copió el idioma del `verify.yml` del kit, que va en español, y la revisión lo marcó como
  bloqueante (#112).

### Añadido

- Estado `POSPUESTA` para una fase que la persona decide no hacer todavía (`phase/SKILL.md §Estado de una fase` y
  `§Qué fase se ejecuta`). Sólo desde `LISTA_PARA_EJECUTAR`; la cabecera lleva `> **Pospuesta:** AAAA-MM-DD — <motivo>`
  y el puntero la salta como salta `ESPERA_EVIDENCIA`. `/phase <epica> <FF>` la reactiva y sigue por el Paso A. La
  épica no se cierra mientras tenga una (`cierre.md §Cierre de épica`). Antes había que reordenar a mano las filas del
  mapa y del epic-plan, y volver a moverlas al reactivarla. `bin/check-docs.sh` acepta el estado, exige la línea
  `Pospuesta:` (y sólo en ella), que el puntero la salte y que `STATE.md §Pospuestas` coincida con el mapa, y avisa
  si una fase pendiente la cita en «Depende de» (chequeo 16). Una épica sin empezar no cuenta como empezada por tener
  una pospuesta. `.ai/STATE.md` (semilla) trae la sección y `close/SKILL.md` la nombra. Casos `po`, `1p`, `2o`,
  `2b`, `7o`, `2d` y `3o` en `tests/lib.sh` (#113).

## [2.13.0] — 2026-10-16

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo`: el valor concreto que una fase da a una variable que ya valida
  código de una fase anterior se pasa por esa validación al planificar. Una fase mandó `SITE_URL=http://localhost:3000`
  en el E2E, Lighthouse y el README, pero la fase anterior lo validaba con `z.httpUrl()` y lo rechazaba: el E2E salió
  en rojo en el Paso B y hizo falta preguntar por tocar un archivo de «No tocar» (#103).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` y `phase/SKILL.md §Paso A`: montar fuera del repo la copia
  para una comprobación que escribe archivos (`mkdir`, `rsync`, `du`, `df`) pide órdenes que el `allow` no trae, y se
  denegó. Si no se puede montar con las órdenes permitidas, la medición es la primera fila del Plan de commits (o el
  primer paso del Paso B) y las viñetas lo dicen, en vez de medir en el árbol con un cambio temporal. No se añade
  permiso a ningún stack (#104).
- `plan-phase/SKILL.md §Coherencia interna` («Plan de commits»): si una fase activa una regla de linter (o un gate) y
  arregla lo que marca, la fila del arreglo va antes que la de la regla. Una fase ponía primero la que activa las reglas
  recomendadas de `jsx-a11y` y después la de los dos avisos que dan; con `verify --fast` obligatorio por fila, la
  primera no podía pasar sola y se invirtió el orden al ejecutar (#105).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que es un test que recorre estados (un menú o un
  diálogo abierto, un error) mide también esos estados al planificar, y el §2 pone el resultado. Una fase midió las
  pantallas cerradas y el entregable pedía además el menú del tema abierto: el análisis de accesibilidad falló en el
  Paso B (`aria-hidden-focus`), con la restricción 6 prohibiendo desactivar reglas, y hizo falta una pregunta (#106).
- `plan-phase/SKILL.md §Antes de dar el plan por listo` (misma viñeta que #106): los estados que se miden incluyen la
  pantalla que pide sesión, con un usuario registrado contra el otro repositorio, levantado como diga
  `.ai/rules/tests.md`. Una fase pedía que el panel pasara axe y ni el plan ni el Paso A lo midieron; falló en el
  Paso B (`color-contrast`, 4,34:1) y el arreglo (`src/app/globals.css`) no estaba en los «Archivos», así que hizo
  falta otra pregunta (#107).

## [2.12.0] — 2026-10-16

### Cambiado

- `plan-phase/SKILL.md §Antes de dar el plan por listo` y `phase/SKILL.md §Paso A`: una comprobación del §2 que
  escribe archivos (un spec mínimo para probar un segundo `webServer`) no se pone «en el Paso A», que es sin escribir
  código. La mide quien planifica, fuera del repo, o es la primera fila del Plan de commits; el ejecutor que se la
  encuentra la hace como primer paso del Paso B (#97).
- `phase/SKILL.md §Paso 0` (punto 0) y `CLAUDE.md §Qué hace cada sesión`: la sesión nueva sigue siendo lo primero,
  pero si la persona no puede abrirla (trabaja desde el teléfono) y pide expresamente seguir en la misma, lanza
  `/compact` ella y, con el PR fusionado y `/sync-main` hecho, se abre la fase siguiente. La regla frenaba a una
  persona hasta que dio la excepción a mano (#98).
- `agents/reviewer.md §Qué devuelves`: la revisión lleva siempre una línea «Comprobado» (entregables, criterios,
  reglas y zonas sensibles que contrastó con el diff), también sin hallazgos, donde antes sólo devolvía la cabecera.
  Una revisión limpia de 5 llamadas y 14 s no se distinguía de una superficial. Una línea, no una lista, para no
  deshacer lo que abarató #95. `bin/check-docs.sh` no cambia (caso 2k de `tests/lib.sh`) (#99).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un entregable que cambia de dónde o cómo una función lee su
  entrada se contrasta con los tests existentes de esa función, y el §2 nombra los que no pueden cambiar. Una fase
  redactada por adelantado mandaba leer todo con `readServerEnv()`, lo que rompía los tests de `clientIp`, que no
  definen `API_URL`; se vio en el Paso A y costó una corrección (#101).
- `phase/SKILL.md §Paso A` y `plan-phase/SKILL.md §Antes de dar el plan por listo`: la comparación de las órdenes con
  el `allow` es por lectura. Las que llevan una variable delante (`VAR=valor orden`) no encajan con un `allow` de la
  orden sola, así que el plan no las escribe así si el entorno puede fijarse en la configuración del proyecto; y el
  ejecutor lista lo dudoso como «puede pedir permiso», no como «no cabe». Un Paso A avisó de que una orden no cabía y
  la orden corrió, porque la persona tenía más permisos que el `allow` del kit (#100). No se añade permiso al stack:
  `nextjs/.ai/rules/tests.md §Tests` ya fija el entorno en `webServer.env`, para que la orden encaje.

## [2.11.0] — 2026-10-16

### Añadido

- `bin/check-docs.sh`, chequeo «fases»: las revisiones de la sección «Revisión» van numeradas 1, 2, 3… sin huecos
  (casos 2g y 2m de `tests/lib.sh`). Una fase tenía la revisión 1 y la 3: la 2 no se escribió y lo notó el revisor
  de la siguiente, no el guardián (#87). Ninguna fase cerrada de los proyectos conocidos tiene un hueco.

### Cambiado

- `.claude/skills/review/SKILL.md` (paso 1 y 4) y `.claude/agents/reviewer.md §Qué devuelves`: `/review` resuelve la
  base a un hash corto (`git rev-parse --short <arranque>^`) y se la pasa ya resuelta al revisor, que la escribe tal
  cual en el rango. Una revisión salió con un rango cuya base no existía, porque el revisor recibió la expresión
  `<arranque>^` y la resolvió él (#83).
- `.claude/skills/review/SKILL.md` (paso 7): un seguimiento sin bloqueantes cierra la revisión, y sus no bloqueantes
  van al backlog en lugar de arreglarse, salvo que el Tech Lead pida otra cosa. Tres vueltas sobre el mismo script
  de 215 líneas trajeron 2, 2 y 4 no bloqueantes nuevos, y arreglar los del alcance obligaba a otra vuelta (#86).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un criterio que afirma algo del contenido de la salida de una
  orden lleva la opción que la imprime y se ejecuta una vez para verlo. Un criterio pedía que «su salida incluye los
  casos nuevos» con `npx vitest run`, cuyo reporter por defecto sólo imprime el total: no lo cumplía tal como estaba
  escrito y costó una pregunta al cierre (#88).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: el criterio se ejecuta tal como está escrito y en el shell
  de la persona, y no usa nombres que un shell reserva (`status`, `path` en zsh). La prueba de un build usaba
  `status=$?`, que en zsh es de sólo lectura: la orden no se pudo ejecutar, dejó una página temporal sin borrar y
  costó un turno con la persona (#90).
- `phase/SKILL.md §Paso A`: las viñetas listan las órdenes del §3 y del §5 que `.claude/settings.json` no permite,
  cada una con el permiso que hay que abrir, antes del visto bueno. Una fase autorizaba `server-only@0.0.1` y pedía
  `npx next build` dos veces: la herramienta denegó ambas aunque la persona las autorizó en el chat, y cada
  denegación paró la fase (#91). El stack nextjs ya permite las dos órdenes; queda la regla general.
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: cada orden del §3 y del §5 se contrasta con
  `.claude/settings.json` al planificar, y la que no encaja se anota en el §2 con el permiso que hay que abrir. En la
  fase 03/07 de base-web la persona tuvo que intervenir varias veces (instalar la dependencia, correr `next build`
  dos veces) por permisos que faltaban (#92).
- `.ai/BACKLOG.md` (comentario de cabecera), `plan-epic/SKILL.md §Épica` y `plan-phase/SKILL.md §Antes de dar el plan
  por listo`: un estado `diferido — <condición observable>` para lo que se deja fuera porque aún no tiene consumidor.
  No cuenta para el umbral de 25 del triaje, y al planificar una épica o una fase se contrasta con su alcance. Ocho
  funcionalidades aplazadas (sonner, `global-error.tsx`, estados vacíos…) se acercaban al umbral sin que hubiera nada
  que corregir. `bin/check-docs.sh` no cambia: no cuenta filas abiertas, y el caso 13f de `tests/lib.sh` comprueba
  que acepta la fila (#89).
- `phase/SKILL.md §Paso 0` y `§Rama de la fase`: una sesión que ya cerró una fase no abre otra («fusiona el PR,
  `/sync-main` y abre una sesión nueva»), y dentro de una fase no se programa un reinicio de la sesión
  (`ScheduleWakeup`, `CronCreate`). Y si la fase anterior sigue sin fusionar, la opción recomendada para la rama es
  esperar al merge; apilar sobre ella queda como segunda opción. Una sesión con la fase 03/08 cerrada y su PR abierto
  recibió un segundo `/phase`, lanzado por la propia sesión con un `ScheduleWakeup` mientras esperaba al revisor, y
  avanzó hacia la 04/01 recomendando la rama de la fase sin fusionar (#93).

### Al actualizar un proyecto

- `.ai/BACKLOG.md` es de la memoria del proyecto y el upgrade no la toca: copia a mano a su comentario de cabecera
  la línea nueva de `· Estado:` (`diferido — <condición observable>`) si quieres usar el estado (#89).

## [2.10.0] — 2026-10-16

### Cambiado

- `.claude/agents/reviewer.md`: el revisor corre en Sonnet (`model: sonnet` en su frontmatter). Hasta ahora heredaba
  el modelo de la sesión que lo lanzaba, que suele ser el más caro, para una tarea acotada: comparar un diff con
  reglas escritas y citarlas. Si una revisión se queda corta, se sube aquí, en el kit, no en un proyecto.
- `.claude/agents/reviewer.md §Qué lees`: el diff se lee de lo barato a lo caro (`--stat` primero) y sin los
  lockfiles, que son lo más largo de un diff y no dicen nada que su manifiesto no diga; un lockfile que cambia sin
  su manifiesto sí se abre, porque es una dependencia sin declarar.
- `.claude/skills/review/SKILL.md` (pasos 2, 6 y 8) y `.claude/agents/reviewer.md §Qué lees`: la segunda
  revisión de una fase es un **seguimiento** que sólo lee `desde..HEAD` (lo que entró desde la anterior) y comprueba
  que cada bloqueante «resuelto en `<hash>`» lo está. Antes releía la fase entera en cada vuelta. Y el arreglo de un
  no bloqueante que está en el alcance, toca sólo archivos ya revisados (ni tests existentes, contrato,
  dependencias, migraciones ni zonas sensibles) y cambia 30 líneas o menos, pasa con `bin/verify.sh` en verde, sin
  revisión nueva. Cualquier otro commit de código después de la última revisión sigue pidiendo la suya.
- **Revisión reducida** (`.claude/skills/review/SKILL.md` paso 3, `.claude/agents/reviewer.md §Qué lees`,
  `.claude/skills/phase/cierre.md §Cierre de fase`): una fase ligera, de operación o de validación externa se revisa
  con el mismo criterio, pero el revisor sólo abre de `.ai/project/` lo que el diff toca (siempre
  `SENSITIVE-ZONES.md`). La revisión lo dice en su primera línea (` · reducida`) y `bin/check-docs.sh` rechaza una
  «reducida» en una fase de código en modo normal (casos 2q y 2p de `tests/lib.sh`). La que ya tenía una fase
  cerrada no cambia.

## [2.9.0] — 2026-10-15

### Cambiado

- `tests/e2e-nextjs.sh`: Vitest se instala en el último parche de su versión mayor, resuelto al correr
  (`npm view 'vitest@5' version`), como pide `.ai/rules/tests.md §Tests` del stack. Con `vitest@5.0.4` fijo, el e2e
  reventó con `Cannot read properties of null (reading 'edgesOut')` el día que salió la 5.0.5.
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: un `ls` de cada archivo de «Crear»; el que ya existe va a
  «Modificar». Y `§Coherencia interna` («Archivos»): lo que cambia cómo se llega a algo (un elemento que pasa a un
  desplegable) busca sus usos en el código y en los tests como un renombrado, y ningún archivo que lo usa queda en
  «No tocar». Una fase de base-web listó en «Crear» un E2E que existía y dejó en «No tocar» el que usaba el elemento
  que movía: tres preguntas en el Paso A, y ya había pasado antes (#80).
- `plan-epic/SKILL.md §Épica` («Criterio de cierre»): un criterio que repite el de una fase usa su
  misma orden y lo que necesita (los servicios, el entorno). El de una épica de base-web lanzaba
  `npx playwright test` sin la variable que llevaba el de la fase, y cinco pruebas fallaron al cerrarla (#79).
- `bin/protocol-upgrade.sh` imprime, tras las versiones, lo que cada versión nueva pide al proyecto: las secciones
  «Al actualizar un proyecto» de su `CHANGELOG.md`. `/protocol-upgrade` las pone en su reporte, y lo que sea trabajo
  del proyecto se planifica como una fila de `.ai/BACKLOG.md`. Hasta ahora sólo iban en el cuerpo del PR, que se
  fusiona solo: base-web no se enteró de que nextjs 3.7.0 le pedía `bin/e2e-services.sh` (#78).

## [2.8.0] — 2026-10-13

### Añadido

- `bin/check-docs.sh`, chequeo «entorno» (el 15): una fase `HECHA` con `.env.example` en «Archivos tocados
  realmente» tiene que decir en «Entorno local» qué cambia la persona en su `.env` (o `ninguno — <motivo>`). Sólo
  mira las fases que ya tienen ese encabezado del RESULTADO, que traen las plantillas de los stacks: las cerradas
  antes son historia. `phase/cierre.md §Cierre de fase` lo pide en el paso 8, junto al manifiesto de despliegue, y
  §Reporte final lo nombra en la línea 4. Una fase de la API cambió `APP_LOCALE` en `.env.example` sin decirlo, y
  dos días después el E2E del repo hermano falló contra el `.env` local de antes (#73).

### Cambiado

- `phase/cierre.md §Cierre de fase`: el paso 2 dice que el estado de la fase y del mapa no cambia hasta el paso 12.
  Con `HECHA` puesta antes de rellenar el RESULTADO y marcar las casillas, el `verify` de cierre sale rojo y cuesta
  otra pasada (#70).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: cada término del negocio del objetivo y de los entregables
  se busca en `.ai/project/GLOSSARY.md`; el que falta es una fila nueva y §4 lista el archivo. La regla ya estaba en
  §Coherencia interna («Nombres»), pero nadie la medía y el revisor la marcó bloqueante (#68).
- `CLAUDE.md §El otro repositorio`: «cambiar» el repo hermano es tocar sus archivos versionados, su `.env` o su
  esquema; levantar su servidor de desarrollo para un E2E no lo cambia, y cómo se hace lo dice `.ai/rules/tests.md`
  del stack. Antes, una fase no sabía si podía arrancarlo y cada arranque costaba una sesión aparte (#72).
- `plan-phase/SKILL.md §Antes de dar el plan por listo`: quien provee lo que un criterio necesita y la fase no
  levanta es quien diga `.ai/rules/tests.md`; si es la persona, el §2 lo escribe como un bloque «para la persona»,
  listo para pegar, sin «quien ejecuta». La contradicción de #72 nació al planificar (#72).
- `phase/SKILL.md §Paso A — Orientación`: si un criterio necesita servicios que la fase no levanta, el Paso A
  comprueba su salud y su configuración efectiva (sólo leyendo, con la orden de `.ai/rules/tests.md` o del §2) y, si
  no están como pide la fase, las viñetas traen ya el bloque para la persona o para la sesión del repo hermano. El
  ejecutor vio los servicios apagados en el Paso A y no lo dijo hasta la fila del E2E (#71).
- `tests/structure.sh` (permisos): cada orden `sh bin/…` o `bash bin/…` que cita un archivo de un stack tiene que
  estar permitida en el `.claude/settings.json` de ese stack, como ya pasaba con las del núcleo (#72).

## [2.7.0] — 2026-10-13

### Añadido

- `bin/sync-main.sh`: después de fusionar un PR, el repo en su rama base al día. Busca el PR de la rama actual (o el
  número que se le pasa), cambia a su rama base (`main` o la de la épica), la avanza a `origin` sólo en línea recta,
  borra la rama local del PR si no tiene commits que el PR no llevara y dice la fase activa de `.ai/STATE.md`. Con
  `--wait [<min>]` espera a que pase la CI y la persona lo fusione (30 minutos por defecto), y para si la CI falla o
  el PR se cierra. En `main` sin PR, sólo la pone al día. No fusiona ni empuja nada: el merge sigue siendo del Tech
  Lead.
- `/sync-main` (`.claude/skills/sync-main/SKILL.md`): lanza el script y lee cómo terminó. `CLAUDE.md §Qué hace cada
  sesión` la lista, y `phase/cierre.md §Reporte final` la recuerda junto al PR.

### Cambiado

- `tests/context-baseline.txt`: la sesión «cualquiera» sube de 4112 a 4300 caracteres, por las filas de
  `/protocol-upgrade` y `/sync-main` en `CLAUDE.md §Qué hace cada sesión`.

## [2.6.0] — 2026-10-13

### Añadido

- `bin/protocol-upgrade.sh`: el upgrade del protocolo, de `main` a `main`. Comprueba que se puede (árbol limpio, en
  `main`, al día con `origin` por `git pull --ff-only` y ninguna fase `EN_CURSO` ni `BLOQUEADA`), y trae el kit él
  mismo: lo clona con `gh` de `AI_PROTOCOL_REPO` (por defecto `wilcarjose/ai-protocol`, su rama por defecto o
  `--ref <etiqueta>`) o usa la copia local de `AI_PROTOCOL_DIR`, sin depender de dónde está el kit en cada máquina.
  Si el kit trae otra versión del script, le pasa el control. Rechaza un kit sin publicar (`-dev`) o más viejo que el
  lock, y un conflicto lo para antes de tocar nada. En la rama `protocol/upgrade-core-X.Y.Z-<stack>-X.Y.Z`: el
  `install.sh --upgrade`, las filas de `.ai/PROTOCOL.md` que resuelve marcadas «aplicada — kit core X.Y.Z +
  <stack> X.Y.Z» y archivadas en `.ai/archive/PROTOCOL.md`, el guardián, el commit
  `chore(protocol): upgrade ai-protocol to core X.Y.Z + <stack> X.Y.Z`, el push y el PR, con los cambios del
  `CHANGELOG.md` de cada paquete. Espera a la CI y, si pasa, lo fusiona y deja `main` activa y al día con `origin`.
  Lo deja abierto, con el motivo, si la versión es mayor, si `PROTOCOL_AUTO_MERGE` (`minor`, por defecto; `patch`;
  `never`) no lo permite, con `--no-merge`, con la CI en rojo o sin CI. `--dry-run` dice qué haría.
- `/protocol-upgrade` (`.claude/skills/protocol-upgrade/SKILL.md`): lanza el script entre fases, lee cómo terminó y
  se ocupa de lo que pide criterio (un conflicto, el guardián o la CI en rojo), sin parchear nunca un archivo del
  kit. `CLAUDE.md §Qué hace cada sesión` la lista.

### Cambiado

- README §Principios: el código del kit ya se revisó en su PR, así que el del upgrade de un proyecto sólo tiene que
  pasar su CI; las versiones menores y los parches se fusionan sin la persona, y las mayores esperan a que las
  revise. El título del PR pasa a `chore(protocol): upgrade ai-protocol to core X.Y.Z + <stack> X.Y.Z`.

### Al actualizar un proyecto

- Esta versión llega una última vez a mano, porque el proyecto aún no tiene el script:
  `sh <ruta del kit>/install.sh --upgrade --target .` en una rama, y su PR. Desde ahí, `/protocol-upgrade`.
- Sin `PROTOCOL_AUTO_MERGE` en `.ai/project/verify.conf`, vale `minor`; para revisar cada upgrade, añade
  `PROTOCOL_AUTO_MERGE=never`.

## [2.5.0] — 2026-10-13

### Cambiado

- `tests/structure.sh` comprueba contra los permisos de cada stack también las órdenes `sh bin/…` y `bash bin/…`
  de cualquier archivo del núcleo, no sólo las de git y gh: con `"defaultMode": "dontAsk"`, la retro no podía
  ejecutar `sh bin/protocol-feedback.sh` (`phase/cierre.md §Retro del protocolo`) y las filas se quedaban en
  `propuesta` (#64).
- `phase/SKILL.md §Rama de la fase`: si tras traer el remoto la rama base (la de la épica o `main`) ya apunta a la
  fase, la rama de la fase se crea desde ella sin preguntar y se dice en una línea; sólo se pregunta si no apunta,
  entre la de la fase anterior y la actual (#63).
- `review/SKILL.md`, paso 6: si después de la última revisión entra cualquier commit de código, también el arreglo
  de un no bloqueante, vuelven `bash bin/verify.sh` y otra revisión antes del cierre (#62).
- `plan-phase/SKILL.md §Coherencia interna`, «Archivos»: antes de cerrar el §4 se contrasta con los supuestos que
  ya no valen del traspaso de la fase anterior y con todo lo que el §2 o el §3 mandan escribir (#61).
- `phase/SKILL.md §Estado de una fase` y `§Paso B`: un STOP & ASK que se responde en el acto no cambia el estado,
  y queda con su respuesta en las «Preguntas abiertas» de la fase; `BLOQUEADA` es para la pregunta que queda sin
  respuesta al terminar el turno (#60).
- `plan-phase/SKILL.md §Coherencia interna`, «Contrato»: con `CAMBIO AUTORIZADO`, el plan decide el orden de
  despliegue entre los dos repos, como entregable: su fila en `docs/runbooks/release.md §Pasos por fase` y el
  `**Despliegue:**` del traspaso (#41).

## [2.4.0] — 2026-10-12

### Añadido

- `install.sh` añade al `.gitignore` del proyecto, al instalar y al hacer `--upgrade`, las líneas que le falten del
  «gitignore» del `stack.json`: lo que generan las herramientas del stack y no se versiona. Nunca quita ni reordena
  nada, y `/x/`, `/x`, `x/` y `x` cuentan como la misma línea (#46).

### Cambiado

- `phase/SKILL.md §Paso B`: un CLI que genera o instala se lanza primero con `--dry-run` si lo tiene, y siempre con
  la entrada cerrada (`< /dev/null`) y con el tope de tiempo de la herramienta, no con `timeout` delante, que la
  saca de los permisos: con `-y` también puede preguntar, y con la salida en una tubería se cuelga sin enseñar la
  pregunta (#48).
- `phase/SKILL.md §Rama de la fase`: antes de proponer la rama base, `git fetch` siempre, no sólo en la nube; si la
  rama base local va por detrás de `origin`, `git switch <rama base>` y `git pull --ff-only`, y si no avanza en línea
  recta, STOP & ASK. Una sesión en frío ya no crea la rama de la fase desde un `main` sin la fase anterior fusionada.
  Cada stack permite `git pull --ff-only` en su `.claude/settings.json`, y `tests/structure.sh` comprueba también
  las órdenes de esta sección (#50).
- `/plan-epic §Antes de dar la épica por lista`: las dependencias que trae un generador se autorizan con la lista
  de su `--dry-run` al planificar, o como «lo que pida `<cli>@<versión>`», nunca escritas de memoria; y
  `.ai/WORKFLOW.md §Dependencia nueva` dice que esa autorización es lo que imprime el `--dry-run` del CLI (#49).
- `/plan-phase §Coherencia interna`: ningún criterio de éxito depende de la CI del PR, que corre después del cierre;
  lo que mide un job de la CI se pide con la misma orden, ejecutada en la sesión (#54).
- `/plan-phase §Antes de dar el plan por listo`: cada documento que cita el §2 de la fase (una nota vendorizada,
  p. ej.) se comprueba con un `grep` de lo que la fase le atribuye, y un criterio con un presupuesto se mide también
  en la rama base, con el margen anotado en el §2 si ya lo roza (#55).

## [2.3.0] — 2026-10-12

### Cambiado

- `.ai/WORKFLOW.md §Dependencia nueva`: una dependencia que la épica o la fase ya autorizan se instala con su
  versión exacta, sin parar; si el permiso deniega la orden, la persona la lanza con la orden exacta (#42).

## [2.2.0] — 2026-10-11

### Añadido

- `install.sh --new-project --target <dir> [--dry-run]`: deja como un proyecto nuevo un repo creado desde una
  plantilla, que trae el protocolo instalado con su lock. Las semillas del núcleo vuelven a ser las del kit, con sus
  `{{RELLENAR}}`: la memoria (`STATE`, `DOMAIN`, `BACKLOG`, `PROTOCOL`, `.ai/archive/`, `.ai/epics/` y
  `docs/runbooks/release.md`) y, de `.ai/project/`, `README.md` y `SENSITIVE-ZONES.md`. Borra lo que el kit no trae en
  `.ai/archive/`, `.ai/epics/`, `.ai/stages/` y `.ai/handoffs/`. No toca lo que el proyecto hereda de la plantilla
  (el resto de `.ai/project/`, las semillas del stack y el código), los archivos del kit ni el lock. Pide el kit en la
  versión del lock, y al terminar lista los marcadores que quedan: el guardián no deja pasar `bin/verify.sh` hasta
  rellenarlos.
- `bin/protocol-feedback.sh`: abre un issue en el kit (`AI_PROTOCOL_REPO`, por defecto `wilcarjose/ai-protocol`) por
  cada fila de `.ai/PROTOCOL.md` con alcance `núcleo` o `stack` en `propuesta`, con su origen, evidencia, propuesta
  y alcance, y deja la fila en `enviada — ai-protocol#N`. Sin `gh` o sin acceso, imprime el texto y no cambia nada
  (#34).
- `phase/cierre.md §Retro del protocolo`: la retro del ejecutor, obligatoria y al final, después de la entrega, en
  su propio commit `chore(phase-NN-FF): retro` empujado al mismo PR (#29). Por categorías fijas (fricción,
  ambigüedad, contradicción, herramientas y permisos, lo que el protocolo no cubría), cada una con evidencia y el
  archivo y la sección que propone cambiar, o «nada» justificado. Se anota cuando ocurre, en «Qué mejorarías del
  protocolo» del RESULTADO, cuyo encabezado no cambia. Termina con `bin/protocol-feedback.sh` y la sección
  «Protocolo» del PR (#34).
- `.github/pull_request_template.md`: la sección «Protocolo», con las filas nuevas de `.ai/PROTOCOL.md`.
- `install.sh --upgrade` avisa, al terminar, de las filas `enviada — ai-protocol#N` de `.ai/PROTOCOL.md` que
  resuelve la versión nueva: las que tienen su `#N` en el `CHANGELOG.md` de un paquete entre la versión del lock y
  la nueva. Sólo avisa: la fila la marca el proyecto, como `aplicada — kit core X.Y.Z + <stack> X.Y.Z`, y la archiva
  (#34).

### Cambiado

- `phase/cierre.md §Cierre de fase`, en otro orden. La revisión es el paso 1, justo después del `verify` completo y
  antes de escribir el RESULTADO o la memoria (#25). Las zonas derivadas de `.ai/STATE.md` se regeneran en cuanto la
  memoria está escrita, antes de cualquier otro `verify`, y el estado y el puntero van después del último: el
  `verify` del cierre ya no sale en rojo por un contador sin sincronizar (#31). El paso de la baseline dice que
  endurece el gate y que, si la herramienta lo deniega, se le pide la línea exacta a la persona (#26). El cierre
  ligero y `/close` citan los pasos nuevos.
- `phase/cierre.md §Entrega` y §Retro del protocolo: el push, `gh pr create` y `gh pr edit` van sueltos, sin `&&`,
  tuberías ni heredocs, escritos tal como encajan con `.claude/settings.json`, y con el cuerpo del PR en
  `.ai/epics/<NN-slug>/evidence/<FF>-pr.md` (`--body-file`), que entra en el commit de cierre y en el de la retro. Si
  una orden se deniega, se reintenta suelta antes de dar la orden a la persona (#30).
- `/review` acepta cambios sin commitear dentro de `.ai/`: la memoria del cierre y una revisión anterior no hacen
  falta guardarlas con `git stash` para revisar otra vez (#25).
- `/plan-phase`: un criterio sobre el texto de una respuesta (un error, un mensaje traducido) se mide con una
  petición real contra la aplicación (#22); si la fase retira o renombra algo, sus usos en el código y en los tests
  entran en sus «Archivos» (#24); y una fase que lee cabeceras, la IP o la identidad de quien llama lista
  `.ai/project/CONTRACT.md` en su §2 (#28).
- El revisor (`.claude/agents/reviewer.md`) sabe que corre antes del RESULTADO: comprueba que el diff permite cumplir
  cada criterio, no su evidencia, y no señala que el RESULTADO esté vacío, el no bloqueante que repetía en cada
  revisión (#32).
- La pregunta del cierre a la persona es opcional y va dirigida a su papel, después de enseñarle la retro del
  ejecutor: «Como Tech Lead, ¿falta algo, sobra algo, o algo de esta fase te costó a ti?». El paso de «Qué
  mejorarías del protocolo» de `phase/cierre.md §Cierre de fase` ya no escribe la retro: la deja para después de
  §Entrega (#34).
- `.ai/PROTOCOL.md` (semilla) y `.ai/archive/PROTOCOL.md`: la columna `Alcance` (`núcleo` · `stack` · `proyecto`)
  antes de `Estado`, y los estados `enviada — ai-protocol#N` y `aplicada — kit core X.Y.Z + <stack> X.Y.Z`. El chequeo «memoria» de
  `bin/check-docs.sh` falla con un alcance que no es ninguno de los tres; una tabla sin la columna sigue pasando
  (#34).
- `.ai/WORKFLOW.md §Archivos del protocolo`: los archivos del kit sólo cambian con `install.sh --upgrade`. Un
  archivo del kit nunca se parchea en el proyecto: el arreglo va al kit (#34).
- Los textos para el usuario ya no se dan por hechos en español: el revisor (punto 11 de
  `.claude/agents/reviewer.md`), `/plan-phase` («Nombres», en su coherencia interna) y la semilla
  `.ai/project/GLOSSARY.md` los ponen, con los slugs públicos y los datos semilla, en el idioma de
  `.ai/project/CROSS-CUTTING.md §Idiomas`. El código sigue en inglés.
- El revisor marca además un texto para el usuario fuera de las traducciones, salvo la excepción de rendimiento que
  la fase autorice con su medición: los textos pasan siempre por las traducciones, aunque el proyecto tenga un solo
  idioma.
- `.ai/project/CROSS-CUTTING.md §Idiomas` (semilla) pide el idioma por defecto, los demás, la librería, dónde viven
  las traducciones y cómo va el idioma en la URL (o cómo llega, en una API). Ya no ofrece «Un solo idioma: los
  textos van en el código».

### Corregido

- El chequeo «traspaso» de `bin/check-docs.sh` busca la fila del traspaso también en `.ai/archive/BACKLOG.md`.
  Hasta ahora sólo miraba `.ai/BACKLOG.md`, así que al cerrar un traspaso y archivar su fila, como pide el chequeo
  «memoria», la fase que lo dejó volvía a fallar («cambia el contrato y nada lo traspasa»). Visto en `base-api`
  (plan 1c, fase 3) (#21).

### Al actualizar un proyecto

- `.ai/PROTOCOL.md` es memoria y el upgrade no la toca: sin la columna `Alcance`, sus filas no se envían. Para usar
  el canal, añade la columna antes de `Estado`, con el alcance de cada fila, y pasa a `.ai/archive/PROTOCOL.md` las
  que estén aplicadas o descartadas.
- `.ai/project/` es del proyecto y el upgrade no la toca. Si `CROSS-CUTTING.md §Idiomas` dice «Un solo idioma: los
  textos van en el código», escribe lo que pide la semilla nueva y pasa esos textos a las traducciones: el revisor ya
  no los acepta en el código. El comentario de `GLOSSARY.md` que pone los textos en español queda desfasado.

## [2.1.0] — 2026-10-06

### Añadido

- `phase/cierre.md §Cierre de fase` (paso 7): una sola pregunta a la persona, con opciones, sobre lo que le estorbó,
  le faltó o le sobró del protocolo en la fase. Su respuesta va a `.ai/PROTOCOL.md` con `De` = `persona — fase NN/FF`,
  en la misma tabla que las propuestas del agente; sin respuesta, el cierre sigue. La hacen `/phase`, el cierre
  ligero y `/close`, que sigue el cierre desde su paso 3. No cambia el arranque del ejecutor.
- `.ai/PROTOCOL.md` (semilla): su cabecera dice quién escribe cada fila (`fase NN/FF` o `persona — fase NN/FF`).
  Sólo cambia en las instalaciones nuevas; en las que ya existen, la tabla sirve igual.

### Cambiado

- `bin/check-protocol.sh`: sin `PROTOCOL_BASE` ni la CI, la base es `origin/epic/<NN-slug>` u `origin/main` antes que
  la rama local del mismo nombre. En un worktree (el modo VPS de `docs/modos.md` del kit), el `main` local del
  checkout principal suele ir por detrás, y el gate «protocolo» marcaba commits ya fusionados de otras fases.

## [2.0.0] — 2026-10-06

### Añadido

- `.ai/project/GLOSSARY.md` (semilla): cada término del negocio y su nombre en el código, que va en inglés. Lo leen
  `/plan-epic` y `/plan-phase` para nombrar lo que crea una fase, y el revisor comprueba que el diff usa esos nombres
  y que no hay código en español (punto 11 de `.claude/agents/reviewer.md`).
- El PR de una fase lleva el título en inglés y en Conventional Commits, porque al fusionar con squash es el mensaje
  del commit, y la descripción en español (`phase/cierre.md §Entrega` y `.github/pull_request_template.md`).
- `.ai/project/FEATURES.md` (semilla): el mapa de funcionalidades, con sus carpetas, archivos clave y tests. Lo usa
  quien planifica: `/plan-phase` pide que la fase cite en su §2 las filas que toca. El ejecutor no lo lee al arrancar.
- `bin/check-protocol.sh`: en una rama `phase/<NN-slug>/<FF>`, falla si un commit sin ámbito `protocol` toca un
  archivo que `.ai/protocol.lock` marca `kit` (o el propio lock), contra la base de la rama (la del PR en la CI,
  `epic/<NN-slug>` o `main` en local, o `PROTOCOL_BASE`). Los `verify.sh` de los stacks lo corren en su gate
  «protocolo». La regla vive en `.ai/WORKFLOW.md §Archivos del protocolo`.
- `.github/pull_request_template.md`: la plantilla del PR de cada fase (fase, tarea externa, estado, checklist,
  evidencia pendiente y lo que el Tech Lead tiene que mirar).
- `phase/cierre.md §Entrega`: toda fase termina con el push de su rama y un PR (en borrador si cierra
  `BLOQUEADA` o `VERIFICACION_ROJA`); `/close` también, porque sigue el cierre desde su paso 3.
- `.claude/skills/`: `/phase` (`phase/SKILL.md`: pasos, rama, estados, sincronización, commits y verificación;
  `phase/cierre.md`: cierre de fase y de épica, archivo de la memoria, traspaso, evidencia humana y reporte final),
  `/close`, `/plan-epic` (épicas, numeración, rama base y entrada desde un paquete de tareas), `/plan-phase` (corte,
  tipos de tarea, fases ligeras y coherencia) y `/review`. `/phase` y `/close` llevan
  `disable-model-invocation: true`.
- Revisor IA: `.claude/agents/reviewer.md`, subagente de solo lectura que compara el diff de la rama con los
  entregables, los criterios y su evidencia, las reglas, `.ai/project/`, las zonas sensibles y el alcance. `/review`
  lo lanza y escribe sus hallazgos, bloqueantes (`- [ ] **B<n>**`) y no bloqueantes, en la sección «Revisión» de la
  fase. `/phase` lo ejecuta en el cierre (`phase/cierre.md`, paso 3) y no cierra con bloqueantes abiertos.
- Paquetes de tareas: `.ai/stages/README.md` con el formato (tabla de ID, tarea, repo, criterio de aceptación y
  dependencias, y las decisiones vigentes). Cada fase que sale de uno lleva `> **Tarea externa:** <ID>` y su criterio
  literal.
- Tipos de tarea (`> **Tipo:** código | operación | validación externa`), con casillas `[humano]` para la evidencia
  que sólo aporta la persona, y el estado `ESPERA_EVIDENCIA`: el puntero lo salta y `STATE.md §Esperando evidencia`
  (semilla) lo nombra. `/phase <epica> <FF>` completa la evidencia (`phase/cierre.md §Evidencia humana`) con el
  commit `chore(phase-<NN>-<FF>): evidence`.
- Fases ligeras (`> **Modo:** ligero`): uno o dos entregables, sin parada en el Paso A si no hay preguntas ni
  supuestos rotos, y cierre reducido (`phase/cierre.md §Cierre ligero`).
- `bin/check-docs.sh`, chequeo 14 «tareas»: toda «Tarea externa» es una fila de un paquete de `.ai/stages/` y su
  criterio está, literal, en «Criterios de éxito» de la fase.
- `bin/check-docs.sh`, chequeo «fases»: «Tipo» y «Modo» válidos (sin ellos, código y modo normal); una fase ligera,
  con uno o dos entregables, sin cambio de contrato ni migraciones; `[humano]` sólo fuera del tipo código; una
  `ESPERA_EVIDENCIA`, de operación o validación externa y con sólo casillas `[humano]` abiertas; una `HECHA` o
  `ESPERA_EVIDENCIA` con sección «Revisión», revisada y sin bloqueantes abiertos.
- `bin/check-docs.sh`: el puntero salta las fases en `ESPERA_EVIDENCIA`, y el chequeo «contadores» cuadra
  `STATE.md §Esperando evidencia` con el mapa.
- `bin/handoff.sh <NN-slug> <FF>`: imprime sólo «Lo que la siguiente fase necesita saber» de una fase.
- `.ai/archive/` (semilla): `BACKLOG.md`, `DOMAIN.md` y `PROTOCOL.md` con lo cerrado de la memoria. La fila «Protocolo
  instalado» de `PROTOCOL.md` nace ya archivada.
- `bin/check-docs.sh`, chequeo 13 «memoria»: ni filas cerradas o descartadas en `BACKLOG.md`, ni decisiones
  reemplazadas o respondidas en `DOMAIN.md`, ni mejoras aplicadas o descartadas en `PROTOCOL.md`, ni más de 10 líneas
  en `STATE.md §Últimos movimientos`, ni ids de `BACKLOG.md` o `DOMAIN.md` repetidos en el archivo.
- `bin/check-docs.sh`, chequeo «fases»: cada evidencia enlazada (`.ai/epics/<NN-slug>/evidence/…`) existe.
- `core.json`: nombre, versión y archivos del núcleo, en dos listas: `files` (los del kit, que `install.sh --upgrade`
  actualiza) y `seed` (los que sólo se copian si faltan: memoria, capa del proyecto, manifiesto de despliegue).
- `.ai/project/`: la capa del proyecto, que el instalador nunca toca. `README.md` (contexto operativo y repos
  hermanos), `DECISIONS.md` (versiones del stack e infraestructura), `ARCHITECTURE.md`, `CONTRACT.md`,
  `SENSITIVE-ZONES.md`, `CROSS-CUTTING.md` y `COMMIT-SCOPES.md`.

### Cambiado

- «Nunca `git push`» pasa a «nunca a `main`, forzado ni borrando ramas»: la fase empuja su rama
  (`phase/SKILL.md §Commits durante la fase`).
- La evidencia humana de una fase cuyo PR ya se fusionó va en una rama nueva, `phase/<NN-slug>/<FF>-evidence`, con
  su PR (`phase/cierre.md §Evidencia humana`).
- La baseline que mueven las fases pasa de `bin/verify.sh` a `.ai/project/verify.conf` (`phase/cierre.md`, pasos 11
  y 14).
- «No modificar el protocolo desde una fase» vive sólo en `.ai/WORKFLOW.md §Archivos del protocolo`; `CLAUDE.md`,
  las cabeceras de `RULES.md`, `PROTOCOL.md` y el revisor la citan.
- `.ai/protocol.lock` marca cada archivo como `kit` o `project` (antes, `seed`, que se sigue leyendo).
- `CLAUDE.md` mínimo (de 21 017 a 4 028 caracteres): orden de lectura, qué hace cada skill, alcance, el otro
  repositorio, prohibiciones y punteros. El ciclo de fase, las ramas, los commits y el cierre pasan a las skills.
- `.ai/WORKFLOW.md` sin `§Plantilla del reporte final` ni el resumen de cinco frases: el RESULTADO de la fase es el
  único reporte, y el chat lo resume en cinco líneas (`phase/cierre.md §Reporte final`). Una salida de más de 40
  líneas va a un archivo de evidencia que el RESULTADO enlaza.
- `bin/check-docs.sh` busca los ids `D<n>` también en `.ai/archive/DOMAIN.md`, cuenta como normativos `.ai/rules/` y
  las skills, y valida las citas a sus secciones.
- `bin/measure-context.sh` mide la sesión «cierre» (lo que añade el Paso C, con `/review`) aparte del arranque del
  ejecutor, separa al planificador en «plan-epica» y «plan-fase», y mide la sesión «revisor».
- Las semillas `BACKLOG.md`, `DOMAIN.md`, `PROTOCOL.md` y `STATE.md` explican qué pasa a `.ai/archive/` y el tope de
  «Últimos movimientos».
- `CLAUDE.md` deja de tener `{{RELLENAR}}`: el título es genérico, y el contexto operativo y los repos hermanos pasan
  a `.ai/project/README.md`, que entra en `§Orden de lectura`.
- `bin/check-docs.sh` lee los repos hermanos de `.ai/project/README.md` y las versiones de
  `.ai/project/DECISIONS.md §Stack y versiones exactas`; exige una versión por cada paquete de
  `.ai/RULES.md §Stack y versiones exactas`, busca marcadores en `.ai/project/` y valida las citas a sus secciones.
- `bin/measure-context.sh` cuenta `.ai/project/README.md` en las sesiones de ejecutor y planificador.
- `.ai/WORKFLOW.md §Documentación` lista `.ai/project/` y quién la escribe.

### Retirado

- `.claude/commands/phase.md` y `.claude/commands/close.md`: ahora son skills. `install.sh --upgrade` los retira, con
  su carpeta si queda vacía.
- `.ai/PLANNING.md`: ahora son las skills `/plan-epic` y `/plan-phase`.

## 1.x

El kit antes de separarse en paquetes: una carpeta completa por stack que se copiaba con `cp -Rn`, con la «Versión del
kit» como fecha (la última, 2026-10-04). Los proyectos instalados así se actualizan con `install.sh --upgrade --stack
<stack>`.
