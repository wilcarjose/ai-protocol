# Plan run-epic 2 — que `/run-epic` corra de principio a fin, y que mida bien

> **Origen:** primer uso real de `/run-epic` en `base-app` (épica `09-notifications`, 6 fases, base-app#105): 3 sesiones
> (2 relevos de la propia skill por `EPIC_RELAY_CONTEXT`), ~4,4 M de tokens por fase frente a ~3,1 M de `/phase`, un
> `--fast` que dejó cerrar una fase con tests rotos y un `perf-log.sh report --final` que mezcla fases de otras épicas.
> **Base:** núcleo 2.59.1, Next.js 5.3.0, Laravel 3.25.0, Expo 1.18.0.
> **Plan técnico completo:** el del Tech Lead en `~/.claude/plans/` (prevalece); aquí sólo el estado y el registro.

## Estado

| PR | Contenido | Versión | Estado |
|---|---|---|---|
| A | Mediciones y tests relacionados: t0 de scripts sólo con órdenes reales (`guard-bash`), t0 del ejecutor (`budget-tracker`), `subagent-stop` sin filas «?» y con `ctx`, `perf-log report` sólo de la épica, `session-tokens --epic`, `verify.sh --related <rev>` | core 2.60.0, expo 1.19.0, laravel 3.26.0, nextjs 5.4.0 | mergeado (#354) |
| B | Orquestador y ejecutor por fase: agente `phase-runner`, `run-epic/fase.md`, skill reescrita, checkpoint en lugar del relevo | core 2.61.0, expo 1.20.0, laravel 3.27.0, nextjs 5.5.0 | mergeado (#355) |

## Decisiones (resumen)

- La compactación es la red de seguridad, no el mecanismo: un orquestador con un subagente ejecutor (`phase-runner`) por
  fase; el `RELEVO` del gate pasa a ser un checkpoint que no para.
- Un subagente no puede usar `AskUserQuestion`: pregunta el orquestador (`STOP`).
- Se mide por ejecutor: la columna Δcontexto del reporte pasa a `ejecutor` (duración/salida/ctx máx).
- `verify.sh --related <rev>` implica `--fast` y no toca `MIN_TESTS`; Laravel no tiene equivalente fiable.
- Una fase por sesión: PR A y PR B no se encadenan.

## Registro

- (6 de diciembre de 2026) **PR A (mediciones y tests relacionados), núcleo 2.60.0, expo 1.19.0, laravel 3.26.0, nextjs 5.4.0** —
  rama `feat/run-epic-metrics` desde `origin/main` (con #353 dentro; versiones de partida comprobadas: 2.59.1, 1.18.0,
  3.25.0, 5.3.0). Hecho, por pasos del plan:
  - **A1 `guard-bash`:** `perf_t0` corre tras quitar los heredocs (el original queda en `ORIG` sólo para el nombre del
    commit, que sale de `-m` y puede ir dentro de un `$(cat <<EOF …)`). `sh|bash bin/<x>.sh` exige posición de orden (bucle de
    expansiones de parámetros, sin procesos nuevos); los argumentos se cortan en `` ` `` `"` `'` `\` `;` `&` `|` ` 2>` ` >` y salto
    de línea. Los subagentes dejan t0 sólo si son `phase-runner` (con o sin espacio de nombres).
  - **A2 `budget-tracker`:** el bloque de cierre del t0 es la función `perf_close_t0`; el `phase-runner` sólo la ejecuta
    (rama de trabajo, `in_work`, `perf_on`) y sale, sin crear ni tocar `budget-<sid>`.
  - **A3 `subagent-stop`:** sin `agent_type` no anota nada. Causa, según `hooks.md` (consultado con un subagente, resumen
    del modelo y no cita literal): `agent_type` llega vacío «cuando la sesión corre sin uno», y es el caso de los agentes
    internos de Claude Code (sugerencias de prompt, `/btw`), que además no traen transcript: las 7 filas «?» de base-app. El
    evento pasa a `dur/out/ctx`.
  - **A4 `perf-log report`:** ventana `merge-base(HEAD, origin/main | main)..HEAD` (sin base, o estando en ella, el historial
    entero); fase = `chore(phase-NN-FF): close` exacto de la épica; columna `ejecutor` (cada evento `phase-runner` se asigna
    a **una sola** fase: la primera cuya ventana `(inicio, close + 300 s]` lo contiene, para que no cuente dos veces el de
    una fase que cierra justo antes de empezar la siguiente); «Agentes» por tipo y modelo con `ctx máx` (los eventos viejos
    de dos partes salen con «—»).
  - **A5 `session-tokens --epic`:** el Python se reorganiza en funciones (`build`, `report`, …) y el modo de una sola sesión
    produce la misma salida (los tests existentes no cambian). El tipo de origen sale de `agent-<id>.meta.json`
    (`agentType`) o de la primera línea del transcript del subagente; si no, «otros». Con `--out` el modo épica **sustituye**
    el archivo entero (el de sesión sigue añadiendo bloques). El TSV se localiza con `git rev-parse --git-dir`.
  - **A6 `verify.sh --related <rev>`:** la opción se parsea en `verify_init` de `bin/verify-lib.sh` (núcleo), no en cada
    `verify.sh`, para no repetir el análisis ni la comprobación del `<rev>` (sale 2 con el uso). Por eso los tres stacks suben su
    rango a núcleo `>=2.60.0`. En expo y nextjs el gate sigue siendo el único `tests` (`tests_gate` delega en
    `related_gate` si hay `RELATED`): `tests/structure.sh` compara los `run '<gate>'` con `stack.json` con `comm`, y un
    segundo `run 'tests'` contaba como gate no declarado. En laravel, un `run 'tests'` dentro de un `if` en una línea
    imprime el aviso y sale 0.
  - **Tests:** en el grupo de perf-log (A1: 6 casos + `phase-runner`/`reviewer`; A2; A3 con `ctx` y `agent_type` vacío no
    anotado; A4: ventana con otra épica cerrada en `main`, «close fix», columna `ejecutor` y evento viejo), en el de
    `session-tokens` (fixture `tests/fixtures/session-tokens/epic/`: dos sesiones y dos subagentes; total = suma, tipos, sin
    log → aviso, slug raro → 2) y en `test_verify_deps` (`--related` con un `<rev>` inexistente o ausente sale 2, en los tres
    stacks; `related_gate`, extraída tal cual y con un `npx` de mentira: «nada que probar» sin cambios, y sólo los `.ts` cuando
    los hay, en expo y nextjs).
- (6 de diciembre de 2026) **Divergencias plan ↔ código (PR A):**
  - El plan pedía el parseo de `--related` en cada `verify.sh`; se hizo en `verify-lib.sh` (ver A6). Cambia el rango del núcleo
    en los stacks, no el diseño.
  - Los tests de `--related` con herramientas reales (`jest --findRelatedTests`, `vitest related`) **no se pueden probar sin
    `node_modules/` ni en local** (sin e2e en el VPS): quedan a la CI de los e2e. Lo que sí está probado aquí es el parseo, el
    `<rev>` inexistente y la lógica de `related_gate` con un `npx` de mentira.
  - `sh tests/run.sh expo` en verde (0 fallos). Con los grupos en paralelo y la máquina cargada, `run_kit expo` tardó 173 s, `guardian_cases` 157 s,
    `test_upgrade` 150 s y `test_structure` 104 s: pasan de 2 min como ya pasaban antes (239 s en el registro del plan anterior); los tests
    nuevos de este PR cuestan unos segundos (`test_perf_log` 48 s, `test_verify_deps` 11 s). Sin shellcheck en el VPS: scripts probados con `dash -n` y la CI hace el resto.
  - Pendiente para el PR B: `perf-log report` ya lee eventos `phase-runner` y `ctx` por ejecutor, pero ningún agente existe aún
    (`core/.claude/agents/phase-runner.md` es del PR B); hasta entonces la columna `ejecutor` sale «—».
- (6 de diciembre de 2026) **PR B (orquestador y ejecutor por fase), núcleo 2.61.0, expo 1.20.0, laravel 3.27.0, nextjs 5.5.0** —
  rama `feat/run-epic-orchestrator` desde `origin/main` (con el PR A, #354, dentro). Hecho, por pasos del plan:
  - **B1 `phase-runner.md`:** frontmatter del plan (`maxTurns: 150`, sin `Agent`/`AskUserQuestion`), alta en `core.json`; cuerpo
    breve: qué recibe, qué nunca hace y las cinco primeras palabras de su respuesta.
  - **B2 `run-epic/fase.md`:** el «Bucle de fases» para una fase, con lectura por trozos, `--fast --related <inicio>`, cierre
    sólo si no es la última (`LISTA` si lo es), STOP como `STOP`/`ROJO` y modo `arreglo`. Alta en `core.json`.
  - **B3 `run-epic/SKILL.md`:** orquestador. Bucle con `HECHA`/`STOP`/`ROJO`/parcial/`LISTA`, checkpoint en lugar del corte,
    última fase (revisión, verify completo hasta 3 intentos, close antes del reporte) y cierre único con `session-tokens --epic`
    y el Checklist de `epic-pr.md` marcado. Sin «abre una sesión nueva».
  - **B4 textos:** gate de `perf-log.sh` (`RELEVO (…): checkpoint (push) y sigue`), avisos del `budget-tracker`, `phase-brief`,
    comentarios `EPIC_RELAY_*` de los tres `verify.conf` (de ahí el minor de los stacks), `review/SKILL.md §Tramo`,
    `plan-epic/SKILL.md`, `CLAUDE.md` y `WORKFLOW.md §STOP & ASK` (en run-epic pregunta el orquestador).
  - **B5 tests:** `tests/structure.sh` (agente, `fase.md`, alta en `core.json`, `maxTurns`, sin `Agent`/`AskUserQuestion`, sin
    «sesión nueva» en la skill); `test_hooks` (`phase-runner` commitea y verifica; `guard-write` le sigue protegiendo «No tocar» y
    el kit; el secreto sigue vetado); piloto sintético (el gate sigue diciendo `RELEVO` y su texto es un checkpoint; el
    `chore(epic-02): checkpoint` no rompe el resto del piloto, `check-docs` ni `check-protocol`).
- (6 de diciembre de 2026) **Divergencias plan ↔ código (PR B):**
  - `tests/structure.sh` limitaba `maxTurns` de un subagente a 100; el plan pide 150. Se subió el tope a 150 (es un límite del
    lint, no cambia el diseño).
  - El plan escribía el verify completo como `bash bin/verify.sh > … 2>&1; tail …`: `structure.sh` exige órdenes sueltas en las
    skills (sin `;`, `>` ni `|`). La skill lo dice en prosa (redirigido, y `tail` aparte).
  - Los `STOP`/`ROJO` del ejecutor y el reintento por salida parcial son contrato de skill, no de código: no hay test de
    comportamiento del agente (sin e2e en local). El primer uso real en `base-app` es la verificación de punta a punta del plan.
  - `sh tests/run.sh expo` en verde (0 fallos), 3 min 20 s en total con los grupos en paralelo (como en el PR A: los grupos pesados
    ya pasaban de 2 min antes). Sin shellcheck: `dash -n`/`bash -n` y el resto, a la CI.
- (6 de diciembre de 2026) **Revisión posterior a los PR A y B, núcleo 2.61.1** — rama `fix/run-epic-bash-timeout`. El PR B se
  contrastó con el plan y con los datos reales de la épica 09 de base-app (`perf-log report`, `session-tokens --epic`, payloads
  de `guard-bash`): cumple. Hallazgo: el `timeout` de Bash es de 120 s y un `verify --fast` llegó a 2 min 01 s (el completo,
  5 min); el `phase-runner` no tiene `Monitor`. Corregido en `fase.md` y `SKILL.md` (`timeout: 600000`). Quedan abiertos: el
  `maxTurns: 150` sin probar y que el gate casi nunca dirá `RELEVO` (mide la sesión principal, ahora corta); se ven en la primera
  épica real con `/run-epic`.
