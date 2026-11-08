# Plan 1h — Fases más rápidas y más baratas

> **Origen:** el encargo del Tech Lead del 8 de noviembre de 2026: hacer el protocolo más eficiente en tiempo y en
> tokens sin perder calidad, sobre todo al ejecutar una fase. Ideas suyas de partida: el e2e de la CI no en cada fase,
> sino en la revisión de la épica, y un `verify` que no lance todo con cada cambio, ni siquiera con un `.md`.
> **Base:** núcleo 2.37.0, Next.js 4.10.0, Laravel 3.8.0 y Expo 1.x. Las fases 2 a 6 cambian el núcleo y los tres
> stacks: cada una lleva su versión y su `CHANGELOG`. La fase 1 sólo toca `docs/vps/`.
> **Medido el 8 de noviembre de 2026** en el VPS, sobre `base-web` y `base-api` (§Registro).

## Estado

| Fase | Objetivo | Depende de | Estado | PR |
|---|---|---|---|---|
| 1 | Cerrar las sesiones que ya terminaron (`/end-session`, `/sync-main` y un reaper) | — | hecha | #251 |
| 2 | `verify` según lo que cambió, y `signoff` que reutiliza el verde | — | hecha | #252 |
| 3 | `check-docs` incremental y cachés de las herramientas | 2 | hecha | #253 |
| 4 | La memoria que se lee en frío, a dieta | — | hecha | #254 |
| 5 | El cierre mecánico, por script | 4 | hecha | #255 |
| 6 | E2E, permisos de lectura y redacción del kit | 2 | hecha | #256 y el de `plan-1h/fase-6b` |

El orden es el del impacto medido. La 1 no depende de ninguna y es la que más tiempo devuelve; la 4 y la 2 se pueden
ejecutar en cualquier orden entre sí.

## Cómo se ejecuta una fase

Igual que en `docs/plan-1a.md §Cómo se ejecuta una fase`, con la rama `plan-1h/fase-N`. Una fase por sesión
(`feedback-one-phase-per-session`). Antes de añadir algo, busca lo mínimo que cumple el objetivo, y mide antes y
después: cada fase pega en su PR la medición que la justifica (tiempo de la orden, caracteres de
`bin/measure-context.sh`, o tokens de `bin/session-tokens.sh`).

## Decisiones que no se reabren

- **La calidad no se toca.** Se quedan la revisión con subagente (corre en su propio contexto y no infla el de la
  fase), un `bin/verify.sh` completo antes de la revisión, el check `verify` firmado en cada PR y la suite E2E entera
  al cerrar una épica.
- **Lo decide un script, no la IA.** Qué gates corren, si una firma se puede reutilizar o qué fases revalida el
  guardián lo calcula el script a partir de `git`; ninguna regla nueva pide a la IA juzgar «esto sólo toca docs».
- **Ante la duda, el camino completo.** Si un script no puede demostrar que nada del código cambió (sin el sello,
  historia reescrita, un archivo fuera de las listas), corre todo, como hoy.
- **Lo que deja de leerse en frío no se borra:** se mueve a un sitio que se lee cuando hace falta (`.ai/archive/`,
  la épica, `.ai/project/`), y el guardián lo sigue encontrando.
- **Sin dependencias nuevas** en los proyectos ni en el VPS: `sh`, `awk`, `git` y lo que cada stack ya trae.
- **Una sesión sin marca de `/end-session` se cierra a las 72 h de inactividad** (24 h si falta RAM): lo decidió el
  Tech Lead el 8 de noviembre de 2026, para no cerrar una fase que espera su revisión o el límite de uso.
- **Ningún script ni test pasa de 2 minutos** (`feedback_scripts_max_2_minutes`).

## Fase 1 — Cerrar las sesiones que ya terminaron

**Objetivo.** Que una sesión de Remote Control que terminó su trabajo deje de ocupar memoria en el VPS, sin cerrar
nunca una que sólo está esperando: a la persona (una fase lanzada por la noche que se revisa 7 h después) o al límite
de uso (el de 5 h o el semanal).

**Por qué.** Cada `remote-control@<proyecto>.service` lanza un proceso por sesión abierta desde claude.ai, y ese
proceso no termina cuando la sesión deja de usarse. El 8 de noviembre había 52 procesos (~7,5 GB de 8 GB, 3 GB de
swap); 47 llevaban más de 12 h inactivos, algunos 10 días. Con la RAM llena, `tsc`, `eslint`, `phpstan` y `pest`
tiran de swap, y dos `verify` a la vez pasan de ~4 a ~12 min. `base-web` tenía 29 de las 32 sesiones que admite
`--capacity`. Cerrarlas a mano liberó 5,2 GB (§Registro).

**Por qué una marca y no sólo la inactividad.** El transcript no distingue una sesión acabada de una que espera: una
fase parada por el límite de uso no deja rastro en él (no hay ningún error de límite en los transcripts del VPS), y
una que espera la revisión de la mañana tiene la misma inactividad que una abandonada. Quien sabe que la sesión
terminó es el propio flujo: tras `/sync-main`, el PR está fusionado y el repo en su rama base, y el Paso 0 de
`/phase` ya manda abrir una sesión nueva.

**Qué hace.**

1. **`bin/end-session.sh` y la skill `/end-session`** (no `/close`, que ya rescata fases interrumpidas). Escribe la
   marca `~/.claude/session-close/<CLAUDE_CODE_SESSION_ID>` con `CLAUDE_PID`, la fecha y el motivo. Las dos
   variables las da Claude Code a cada orden de Bash de la sesión. No mata el proceso: haría perder la respuesta del
   turno en curso. Sin esas variables (otra herramienta, fuera de Claude Code), no hace nada y lo dice.
2. **`/sync-main` la lanza al final**, sólo si terminó bien (la rama base al día y la rama del PR borrada) y no con
   `--wait` sin fusionar. Su mensaje final dice que la sesión se cerrará sola y que la siguiente es nueva. Se lanza
   también a mano en las sesiones que no acaban en `/sync-main` (las del kit, una pregunta suelta).
3. **`docs/vps/rc-reaper.sh`, con `rc-reaper.timer` cada 10 minutos.** Recorre los hijos de cada
   `claude remote-control` y encuentra el transcript de cada uno por el directorio
   `/tmp/claude-<uid>/<proyecto>/<id>/tasks` que tiene abierto.
   - **Con marca:** la cierra en cuanto su transcript lleva 5 minutos sin escribirse (el turno terminó) y no tiene
     procesos hijos. Comprueba que el `CLAUDE_PID` de la marca sigue siendo esa sesión (un pid se reutiliza).
   - **Sin marca, la red de seguridad:** 72 h de inactividad (pasa una noche, un fin de semana y el límite de 5 h; el
     semanal puede durar más, pero lo hecho está en git y una fase `EN_CURSO` se reanuda en una sesión nueva). Si
     `MemAvailable` baja de 1 GB, 24 h, las más viejas primero.
   - **Nunca:** una sesión con procesos hijos (está ejecutando algo), la que el servidor crea al arrancar (sin
     transcript) ni una con actividad más reciente que el umbral.
   - `SIGTERM`, y `SIGKILL` si a los 10 s sigue viva. Una línea por sesión en el journal: proyecto, id, motivo
     (marca o inactividad), horas y MB. `--dry-run` sólo lista.
4. **`docs/vps/doctor.sh`** avisa si el timer no está activo o si hay más de 10 sesiones vivas en un servidor.

**Comprobar al ejecutar.** Si una sesión cerrada se puede retomar escribiendo en ella desde claude.ai (el proceso se
lanza con `--resume=<url>`): si sí, la red de seguridad puede bajar; el resultado va al §Registro. Que `/sync-main`
desde el móvil no pide permiso para `sh bin/end-session.sh` (va al `allow` de los tres stacks).

**Archivos probables:** `core/bin/end-session.sh`, `core/.claude/skills/end-session/SKILL.md`,
`core/.claude/skills/sync-main/SKILL.md`, `core/CLAUDE.md` (fila de la skill), `stacks/*/.claude/settings.json`,
`docs/vps/rc-reaper.sh`, `.service` y `.timer`, `docs/vps/admin-setup.sh` (los instala), `docs/vps/doctor.sh`,
`docs/modos.md §VPS`, el comentario de `docs/vps/remote-control@.service`, tests, `CHANGELOG` y versión del núcleo.

**Criterios.** `rc-reaper.sh --dry-run` lista lo que cerraría y coincide con un recuento a mano; una sesión de prueba
que lanza `/end-session` desaparece en la siguiente pasada y una sin marca inactiva 1 h no; ninguna con hijos cae; el
script tarda menos de 5 s.

**Fuera de alcance.** Bajar `--capacity` (rechazaría sesiones), reiniciar los servicios por la noche (mata las
activas, y el servidor recupera las que servía) y archivar sesiones en claude.ai.

## Fase 2 — `verify` según lo que cambió, y `signoff` que reutiliza el verde

**Objetivo.** Que una fase corra el verify completo una vez sobre su código, no 4 o 5, y que un cambio que sólo toca
documentos no relance los tests ni el build.

**Por qué.** En las sesiones medidas, cada fase corre `bash bin/verify.sh` completo de 3 a 5 veces (antes y después
de la revisión, y tras escribir la memoria del cierre) y `bin/signoff.sh` lo repite otra vez sobre un commit cuyo
código no cambió: el de cierre sólo trae `.md`. En `base-api` son ~4,5 min cada uno, ~20–25 min por fase.

**Qué hace.**

1. **El sello.** Cuando `bin/verify.sh` completo sale en verde, escribe en `.git/verify-green` (no se versiona) el
   hash del árbol de código: `git` sobre lo que hay en disco, sin las rutas de documentos. La lista de rutas de
   documentos vive en un solo sitio del núcleo (`.ai/`, `docs/`, `evidence/`, `*.md` de la raíz, `.claude/`), la
   misma que hoy usa el job `changes` de los `e2e.yml`.
2. **El alcance.** `bin/verify.sh` y `--fast` comparan el árbol de ahora con el del sello. Si sólo cambiaron
   documentos, corren `docs`, `protocolo` y `secretos` y lo dicen en una línea («sólo documentos desde el verde de
   `<sha>`: tests y build reutilizados»). Si cambió cualquier otra cosa, o no hay sello, todo, como hoy.
   `--all` lo fuerza siempre.
3. **La firma.** `bin/signoff.sh` hace lo mismo sobre el commit empujado: con el sello válido, corre sólo los gates
   de documentos y publica el status con «reutiliza el verde de `<sha>`» en la descripción; sin él, el completo.
4. Las skills (`phase/SKILL.md §Verificación`, `review/SKILL.md` paso 6, `cierre.md`) no cambian de regla: siguen
   pidiendo `bash bin/verify.sh`; sólo se quita lo que hoy explica cuándo repetirlo, porque ya es barato.

**Comprobar al ejecutar.** Que el sello no se puede reutilizar entre ramas con distinto código (el hash es del
árbol, no de la rama); que un archivo no versionado fuera de los documentos invalida el sello; que la CI semanal
(`verify.yml`) corre siempre completo (no hay sello en un runner limpio).

**Archivos probables:** `stacks/*/bin/verify.sh`, `core/bin/signoff.sh`, quizá un `core/bin/doc-paths.sh` (o una
función compartida), las tres skills citadas, tests de los tres casos (sólo docs, código, sin sello), `CHANGELOG`s y
versiones.

## Fase 3 — `check-docs` incremental y cachés de las herramientas

**Objetivo.** `--fast` por debajo de 1 minuto y `bin/check-docs.sh` por debajo de 15 s en un proyecto con 25 épicas.

**Por qué.** `check-docs.sh --strict` tarda 41 s en `base-web`, y se lanza solo entre 6 y 20 veces por fase, además
de dentro de cada verify. El perfil por secciones: «2. Fases» se lleva 26 s porque revalida las 125 fases de 24
épicas, casi todas de épicas `CERRADA` que no cambian; «15. El entorno local» 6 s. En el `--fast` de `base-web`,
además: `eslint .` 40 s sin caché, `tsc --noEmit` 13 s sin incremental, gitleaks 9 s.

**Qué hace.**

1. **Fases cerradas, una vez.** La sección 2 salta las fases `HECHA` de épicas `CERRADA` cuyo archivo no cambió
   respecto a la rama base (o, sin base, a `main`). `--all` las revisa todas: lo usan la CI semanal, `/review-epic`,
   `bin/protocol-upgrade.sh` y `tests/run.sh`.
2. **La sección 15**, perfilada y bajada (una sola pasada de `awk` en vez de una por fase, si es lo que cuesta).
3. **Cachés:** `eslint --cache --cache-location node_modules/.cache/eslint/`, `tsc --incremental` con su
   `tsBuildInfoFile` en `node_modules/.cache/`, la caché de `phpstan` en su sitio, y `pest --parallel` si con la RAM
   del VPS (tras la fase 1) baja el tiempo de verdad. Nada fuera de `node_modules/` o `vendor/`, que no se versionan.
4. **gitleaks** sólo sobre los commits nuevos de la rama (`--log-opts`) en `--fast`; el historial entero en el
   completo.

**Criterios.** Las mediciones de antes y después de cada gate, en el PR. `tests/run.sh` sigue en verde y por debajo
de 2 minutos.

## Fase 4 — La memoria que se lee en frío, a dieta

**Objetivo.** Que el arranque de una fase lea la mitad de caracteres, sin perder nada de lo que decide.

**Por qué.** Una fase típica de `base-web` gasta 4–8 M de tokens, y cada llamada ya empieza con 110–130k de contexto.
Lo que se lee en frío son 213k caracteres (`bin/measure-context.sh`, sesión «ejecutor»); de ellos, `.ai/DOMAIN.md`
tiene 118k (~30k tokens, que se pagan en cada una de las ~60 llamadas de una fase: ~25 % del total). Crece sin límite:
45 decisiones, casi todas de épicas cerradas, y 190 líneas del contrato con el repo hermano.

**Qué hace.**

1. **`DOMAIN.md` en frío:** qué es el proyecto, el glosario, las reglas vigentes, las decisiones pendientes y un
   **índice** de una línea por decisión tomada (fecha, título, épica, dónde está el texto). El texto de las decisiones
   de épicas `CERRADA` se mueve, entero, a `.ai/archive/DOMAIN.md`; el guardián ya busca ahí sus ids. Las de la épica
   activa se quedan enteras.
2. **El contrato con el repo hermano**, de `DOMAIN.md` a `.ai/project/CONTRACT.md`, que ya existe y se lee cuando
   la fase toca el contrato. (Pregunta abierta: confirmar con el Tech Lead.)
3. **`STATE.md §Mapa de fases`:** las épicas `CERRADA` en una fila cada una (épica, fases, fecha de cierre); las
   filas de sus fases, al archivo.
4. **`BACKLOG.md` en frío:** sólo las filas abiertas (el Paso A ya sólo busca lo que afecta a la fase).
5. **La migración** la hace un script del núcleo (`bin/archive-memory.sh`, idempotente) que lanza
   `bin/protocol-upgrade.sh`, y que el cierre de épica vuelve a lanzar: archivar es mecánico, no se le pide a la IA.
6. `bin/check-docs.sh` aprende el índice (cada id del índice existe en `DOMAIN.md` o en el archivo) y
   `tests/context-baseline.txt` baja.

**Criterios.** `bin/measure-context.sh` en `base-web` antes y después (objetivo: «ejecutor» por debajo de 120k
caracteres); `check-docs --strict` en verde tras la migración en una copia de `base-web` y de `base-api`.

## Fase 5 — El cierre mecánico, por script

**Objetivo.** Que el cierre de una fase cueste las vueltas de escribir el RESULTADO y la revisión, no las de cuadrar
contadores.

**Por qué.** El cierre tiene 17 pasos, y muchos son mecánicos: el estado en la fase y en el mapa, el puntero, las
zonas derivadas de `STATE.md`, `§Últimos movimientos`, archivar la memoria y el archivo de tokens. La IA los hace a
mano y los cuadra relanzando `check-docs` (en una sesión medida, ~20 veces seguidas: 14 min sólo de guardián).

**Qué hace.** `bin/check-docs.sh --fix` (o un `bin/close-phase.sh <estado>`; se decide al planificar) regenera lo
derivado: las zonas de `STATE.md` (`phase/SKILL.md §Sincronización post-lectura`), el estado de la fase en el mapa y
el puntero, la línea de `§Últimos movimientos` y el archivo de la memoria (fase 4), y deja el esqueleto de
`<FF>-pr.md` desde el RESULTADO. Lo que no es derivable (RESULTADO, revisión, decisiones, fricciones) sigue siendo de
la IA. `cierre.md` pasa de 17 pasos a los que piden juicio, más una orden.

**Criterios.** Una fase de prueba en una copia de `base-web` cierra con `check-docs --strict` en verde a la primera
tras `--fix`; `cierre.md` baja de tamaño (medido).

## Fase 6 — E2E, permisos de lectura y redacción del kit

**Objetivo.** Quitar lo que gasta sin aportar señal.

1. **El e2e de la CI.** `nextjs` 4.1.0 ya dice que un `e2e.yml` del proyecto no corre en cada PR (sólo con la
   etiqueta `e2e`, a mano o el lunes), pero `base-web` lo sigue corriendo en cada PR (7–10 min), y en la épica 24 se
   fusionaron 5 PR con el e2e en rojo. `bin/check-protocol.sh` avisa si un workflow que lanza `playwright test`
   corre en `pull_request` sin el filtro de la etiqueta. El arreglo de `base-web` es de su sesión de planificación.
2. **El e2e en la fase.** Cada fase corre sólo los specs que crea o cambia (`npx playwright test <spec>`, con
   `--repeat-each=5` los nuevos); la suite entera, en el criterio de cierre de la épica y en `/review-epic`
   (`stacks/*/.ai/rules/tests.md`, `plan-epic/SKILL.md`, `review-epic/SKILL.md`).
3. **Leer sin `node -e`.** En la fase 24/12 la IA lanzó 100 `node -e` sólo para leer trozos de archivos, porque
   `sed -n`, `head`, `tail`, `wc` y `jq` no están en el `allow`. Se añaden, de sólo lectura, a los
   `.claude/settings.json` de los tres stacks.
4. **Tope por fase.** Las fases 24/12 y 24/13 gastaron 48 M y 52 M de tokens (441 y 476 mensajes), más que las 20
   fases anteriores juntas. `phase/SKILL.md`: pasado un contexto de ~150k o unas 150 llamadas, la fase se cierra
   `BLOQUEADA` con lo que la siguiente sesión necesita, y se sigue en una nueva.
5. **Redacción.** `phase/SKILL.md`, `cierre.md` y `WORKFLOW.md` (56k entre los tres) repiten reglas (las órdenes
   sueltas, en 4 sitios) y cuentan incidentes en el cuerpo. La regla se queda en un sitio; la historia, en el
   `CHANGELOG`. Objetivo: un 20 % menos en lo que lee el ejecutor, medido con `bin/measure-context.sh`.
6. **La CI del kit:** `e2e-expo` falla en todos los PR desde el 3 de noviembre; se arregla o se saca del PR hasta
   que pase.

## Preguntas abiertas

- Ninguna.

## Registro

- (8 de noviembre de 2026) Plan escrito a petición del Tech Lead. Mediciones en el VPS (4 núcleos, 8 GB):
  - **Memoria:** 52 procesos de Claude Code, ~7,5 GB RSS, 3 GB de swap usados. 47 llevaban ≥ 3 h sin escribir en su
    transcript (6,9 GB): 29 de `remote-control@base-web`, 15 de `ai-protocol`, 4 de `base-api`, 4 de `base`. Los
    lanza `claude remote-control --spawn same-dir` (`docs/vps/remote-control@.service`), cada uno con
    `--resume=<url>` en sus argumentos. El transcript de cada proceso se encuentra por el directorio
    `/tmp/claude-<uid>/<proyecto>/<id>/tasks` que tiene abierto.
  - **Verify:** el completo, firmado por `signoff.sh` en los últimos PR, tarda 3 min 9 s – 4 min 51 s en `base-web`
    y 4 min 4 s – 4 min 50 s en `base-api`. Secuencia real de una fase (d = check-docs, f = `--fast`, V = completo,
    R = revisión, c = commit, S = signoff): `dVVdfEdfcfcVRdfcVVddVVdcS`.
  - **Gates de `base-web`:** `check-docs --strict` 41 s (sección «2. Fases» 26 s, «15» 6 s; 125 fases, 24 épicas,
    ~2 900 procesos lanzados, unos 6 s), `eslint .` 40 s, `tsc --noEmit` 13 s, gitleaks 9 s,
    `contract.sh --check` 5 s, `eslint --print-config` 5 s, `check-protocol` 0,2 s.
  - **Tokens:** fases de `base-web` entre 3,2 M y 16 M (mediana ~6 M); 24/12 y 24/13, 48 M y 52 M. La llamada más
    cara de cada fase, 110–245k. Lectura en frío del ejecutor en `base-web`: 213 597 caracteres; `DOMAIN.md`
    118 604, `BACKLOG.md` 19 701, `WORKFLOW.md` 19 198, `phase/SKILL.md` 17 230, `STATE.md` 13 464 (130 filas de
    mapa), `RULES.md` 12 431. `cierre.md` (20 126) se suma en el Paso C.
  - **CI:** el `e2e.yml` de `base-web` corre en cada PR, 6–10 min; en la épica 24 falló en las fases 06 a 10 y esos
    PR se fusionaron. En el kit, `e2e-expo` falla en los PR de los días 3, 4, 5 y 8 de noviembre.
- (8 de noviembre de 2026) Cerradas a mano, con permiso del Tech Lead, las 47 sesiones de Remote Control con más de
  12 h sin escribir en su transcript y sin procesos hijos (`SIGTERM`; todas terminaron solas). Antes: 625 MB
  disponibles y 2,3 GB de swap; después: 6,1 GB disponibles y 509 MB de swap. Quedaron vivas la sesión que lo hizo,
  dos con actividad en las 3 h anteriores y las dos que cada servidor crea al arrancar. Ningún servidor relanzó las
  cerradas. Cada orden de Bash de una sesión recibe `CLAUDE_PID` (el proceso de la sesión) y
  `CLAUDE_CODE_SESSION_ID` (el id de su transcript): es lo que usa `/end-session`.
- (8 de noviembre de 2026) **Fase 1 hecha** (núcleo 2.38.0, laravel 3.9.0, nextjs 4.11.0, expo 1.3.0).
  `rc-reaper.sh --dry-run` tarda 0,5 s y, con el umbral a 0 h, lista las 3 sesiones sin hijos que hay vivas (la
  propia, con hijos, no). `tests/run.sh nextjs`: 1 min 54 s, verde, con la prueba nueva `test_reaper` (procesos de
  mentira: marca con turno acabado, marca reciente, 1 h y 80 h sin marca, con hijos, pid ajeno, sin transcript).
  Cómo encuentra la sesión: es hija de `claude remote-control` y mantiene abierto
  `/tmp/claude-<uid>/<proyecto>/<id>/tasks`; su transcript es `~/.claude/projects/<proyecto>/<id>.jsonl`.
  `bootstrap.sh` instala y activa el timer; un VPS ya preparado necesita copiarlo a mano (`docs/modos.md §VPS`).
  **Sin comprobar:** si una sesión cerrada se retoma desde claude.ai (`--resume`) y que `/sync-main` desde el móvil no
  pide permiso para `end-session.sh`: lo primero requiere cerrar una de verdad. Queda para la persona; hasta
  entonces la red de seguridad se queda en 72 h.
- (8 de noviembre de 2026) **Fase 2 hecha** (núcleo 2.39.0, laravel 3.10.0, nextjs 4.12.0, expo 1.4.0; los stacks
  piden núcleo `>=2.39.0`). `bin/verify-seal.sh` (`write`, `scope`, `tree`) guarda en `.git/verify-green` el hash del
  árbol de código tras un verde completo; las rutas de documentos viven sólo ahí (`.ai/`, `docs/`, `evidence/`,
  `.claude/` y `*.md` de la raíz). **Decisión al implementar:** `.ai/project/verify.conf` y `docs/contract/` cuentan
  como código, porque un gate los lee (la baseline y el contrato). Los tres `verify.sh` saltan en `run()` todo gate
  salvo `docs`, `protocolo` y `secretos` cuando el alcance es «docs», y `--all` lo fuerza; `signoff.sh` sólo añade
  «reutiliza el verde de `<sha>`» al status, porque el `verify.sh` que lanza ya decide solo. El hash es del árbol,
  no de la rama; un archivo suelto fuera de los documentos invalida el sello; en un runner limpio no hay sello, así
  que `verify.yml` corre completo. `verify-seal.sh tree` tarda ~0,1 s. `tests/run.sh nextjs`: 1 min 57 s, verde, con
  7 comprobaciones nuevas en `test_signoff` (sin sello, sólo documentos, archivo suelto, `verify.conf`, código y la
  firma). Con un proyecto de mentira se vio que, con el sello y sólo un `.md` nuevo, corren 3 gates y con `--all`
  los 12. **Sin medir** en `base-web`/`base-api` (ahorro esperado ~4,5 min por repetición): lo mide la primera fase
  que cierre allí con el kit nuevo.
- (8 de noviembre de 2026) **Fase 3 hecha** (núcleo 2.40.0, laravel 3.11.0, nextjs 4.13.0, expo 1.5.0; los stacks
  piden núcleo `>=2.40.0`). Medido en el VPS (lento: ~10 ms por proceso) sobre una instalación nextjs sintética con
  26 épicas y 135 fases, 24 de ellas `CERRADA`, en un repo git (`/tmp/mkbig.sh`, no versionado): `check-docs
  --strict --all` 49 s → `--strict` 12 s. Lo que costaba era el número de procesos, no el cómputo: la sección 2 pasó de
  9 s a 1,2 s (las fases saltadas comparan su cabecera con el mapa en una sola pasada de `awk`), la 14 sólo recorre
  las fases con «Tarea externa» y la 15 revisa «Ver en staging» con un `awk` para todas. **Decisión al implementar:** el
  guardián sin opciones extra (`--strict`) es el incremental y `--all` el completo; `verify.sh` pasa `--all` con
  `--all` o con `CI` definida (el runner no tiene historia fiable que comparar), `protocol-upgrade.sh`, `tests/run.sh` y
  los e2e también. Sin git o sin `origin/main`/`main`, se revisa todo. Cachés: `eslint --cache` y `tsc --incremental`
  en `node_modules/.cache/` (nextjs y expo); `gitleaks` con `--log-opts=<base>..HEAD` sólo en `--fast`. **No se hizo:**
  `pest --parallel` (necesita `brianium/paratest`, una dependencia nueva; decisión §sin dependencias) ni una caché
  de `phpstan` (ya guarda la suya en el directorio temporal). **Sin medir** `eslint`/`tsc`/`gitleaks` antes y después
  (no hay `base-web` en el VPS): lo mide la primera fase que corra allí con el kit nuevo. `tests/run.sh nextjs`:
  ~2 min, verde, con 3 comprobaciones nuevas (`test_incremental`).
- (8 de noviembre de 2026) **Fase 4 hecha** (núcleo 2.41.0, laravel 3.12.0, nextjs 4.14.0, expo 1.6.0; los stacks piden
  núcleo `>=2.41.0`). **Decisión del Tech Lead:** el contrato con el repo hermano sale de `DOMAIN.md` a
  `.ai/project/CONTRACT.md`. `bin/archive-memory.sh` (`--check` lo usa el guardián) mueve: decisiones de épicas
  `CERRADA` (por «fase NN/FF» o «épica NN» en el título; las de «sesión de planificación» se quedan) con índice en
  `DOMAIN.md`, las reemplazadas y respondidas, el contrato, el mapa de las épicas cerradas (una fila; las demás a
  `.ai/archive/STATE.md`) y las filas cerradas del backlog. El mapa colapsado se expande en el guardián a filas `HECHA`,
  así que el resto de chequeos no cambió. `protocol-upgrade.sh` lo lanza; el cierre de épica, según `cierre.md`.
  **Medido** en un proyecto sintético (45 decisiones de ~2,2k, 190 rutas de contrato, 60 filas de mapa; no hay
  `base-web` en el VPS): `measure-context` del ejecutor 192 457 → 72 215 caracteres (objetivo < 120k). Las líneas base
  de una instalación limpia suben un ~2 % (`cierre.md`). `tests/run.sh nextjs`: ~2 min, verde, con `test_archive`
  (6 comprobaciones). **Sin probar** sobre copias reales de `base-web`/`base-api`: lo hace la primera actualización
  de cada uno (`protocol-upgrade.sh`), que falla si el guardián no queda en verde. **Fase 5:** `--fix` puede llamar a
  `archive-memory.sh`.
- (8 de noviembre de 2026) **Fase 5 hecha** (núcleo 2.42.0, laravel 3.13.0, nextjs 4.15.0, expo 1.7.0; los stacks
  piden núcleo `>=2.42.0`). **Decisión al implementar:** un script aparte, `bin/close-phase.sh <ESTADO> [-m línea]`
  (y `--sync` sólo para el puntero y las zonas), no `check-docs --fix`: el guardián sigue siendo de sólo lectura y
  quien escribe y quien comprueba no son el mismo archivo. Archiva la memoria, escribe el estado en la fase (también
  «Estado final» y «Fecha» del RESULTADO) y en el mapa, mueve el puntero, regenera los contadores y las secciones
  derivadas de `STATE.md`, añade la línea de `§Últimos movimientos` (10 como mucho, sin repetirla) y deja el esqueleto
  de `evidence/<FF>-pr.md` desde la plantilla del PR (sólo si no existe). `cierre.md` pasa de 17 a 16 pasos (el 11 es
  la orden) y de 20 879 a 19 793 caracteres (−5 %); los pasos 12 a 16 eran 13 a 17. **Probado** en la instalación
  sintética del kit (`test_close`, 5 comprobaciones): cierra una fase `BLOQUEADA` con `check-docs --strict` en verde
  a la primera, es idempotente, `HECHA` mueve el puntero y `--sync` repara un contador. `tests/run.sh nextjs`
  ~2 min, verde. **Sin probar** sobre copias reales de `base-web`/`base-api` ni con épicas que se cierran en el mismo
  cierre (§Cierre de épica sigue a mano, y después `archive-memory.sh`): lo mide la primera fase que cierre allí.
- (8 de noviembre de 2026) **Fase 6 hecha** (núcleo 2.43.0, laravel 3.14.0, nextjs 4.16.0, expo 1.8.0; los stacks piden
  núcleo `>=2.43.0`). (1) `check-protocol.sh` avisa de un workflow con `playwright test` en `pull_request` sin
  `labels.*.name` (`test_e2e_warning`, 2 comprobaciones); el arreglo de `base-web` es de su sesión de planificación.
  (2) `tests.md` (nextjs), `plan-epic` y `review-epic`: specs propios en la fase, suite entera al cerrar la épica.
  (3) `sed -n`, `head`, `tail`, `wc` y `jq` en el `allow` de los tres stacks. (4) `phase/SKILL.md §Tope de la fase`.
  (5) **Redacción: pasó a la fase 6b** (abajo). (6) `e2e-expo` fallaba porque
  `create-expo-app` trae un SDK que espera `expo-sqlite` 58.0.15 y `jest-expo` 58.0.14 (la fixture fijaba 58.0.14 y
  58.0.13): subidas en `tests/fixtures/expo/package.json`; se confirma con la CI del PR.
- (8 de noviembre de 2026) **Fase 6b hecha** (núcleo 2.44.0, laravel 3.15.0, nextjs 4.17.0, expo 1.9.0; los stacks piden
  núcleo `>=2.44.0`): cierra lo que dejó pendiente la 6. **Redacción, medida** con `bin/measure-context.sh` sobre una
  instalación limpia de cada stack (el ejecutor lee `phase/SKILL.md` y `WORKFLOW.md`; `cierre.md` entra en la sesión
  «cierre»):

  | Sesión | Antes | Después | Cambio |
  |---|---|---|---|
  | ejecutor, laravel | 68 113 | 62 658 | −8,0 % |
  | ejecutor, nextjs | 70 283 | 64 828 | −7,8 % |
  | ejecutor, expo | 72 627 | 67 172 | −7,5 % |
  | `cierre` (cualquier stack) | 25 093 | 23 047 | −8,2 % |

  Por archivo: `phase/SKILL.md` 17 821 → 15 266, `cierre.md` 19 793 → 17 714, `WORKFLOW.md` 19 198 → 16 204 (de
  56 812 a 49 184, −13,4 %). **No se llegó al −20 % del plan:** el ejecutor baja un ~8 %. Lo que queda son reglas y
  chequeos que `bin/check-docs.sh` busca y que no se quitaron; recortar más habría sido quitar reglas, no repetirlas.
  Los incidentes del cuerpo pasaron al `CHANGELOG` del núcleo; las líneas base de `tests/context-baseline.txt` bajan.
  **`e2e-expo`** seguía en rojo tras la 6, pero ya no por las versiones: el caso «AUDIT_ALLOW vacío» esperaba el aviso
  `GHSA-mrhx-c7xc-m3w5`, que afecta a `zod < 4.6.6`, y la fixture fijaba 4.6.7; ahora fija 4.6.5
  (`tests/fixtures/expo/package.json`).
  **Sin medir, porque no hay `base-web` ni `base-api` en el VPS:** el ahorro del `verify` según lo que cambió y de las
  cachés (fases 2 y 3), la migración de memoria de la fase 4, el cierre mecánico de la fase 5 sobre una fase real y los
  tiempos de `gitleaks`, `eslint` y `tsc` antes y después. Los mide la primera fase que cierre allí con el kit nuevo.
  **Sigue sin comprobarse** si una sesión cerrada se retoma desde claude.ai (`--resume`). **No es del kit:** la sesión
  de planificación de `base-web` debe filtrar su `e2e.yml` por la etiqueta `e2e`, y un VPS ya preparado copia a mano
  el timer del reaper (`docs/modos.md §VPS`).
