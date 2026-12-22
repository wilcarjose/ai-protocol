---
name: plan-epic
description: Crea o cambia una épica del plan (.ai/epics/), también desde un paquete de tareas de un plan externo (.ai/stages/). Para planificar, no para ejecutar una fase.
argument-hint: "[<NN-slug> | .ai/stages/<id>.md]"
---

# /plan-epic — épicas

> Para quien **crea o cambia** una épica, sea humano o IA. Las fases se escriben con `/plan-phase`
> (`.claude/skills/plan-phase/SKILL.md`); la ejecución sigue `/phase`, y esta guía no entra en su lectura en frío.
>
> No repite reglas que viven en otros archivos: dice qué comprobar y remite a donde vive cada una. Si choca con
> `.ai/RULES.md`, `.ai/WORKFLOW.md`, la skill `/phase` o `CLAUDE.md`, ganan ellos y hay que corregir esta guía.

Argumentos: `$ARGUMENTS`. Una épica que ya existe (`<NN-slug>`), un paquete de tareas (`.ai/stages/<id>.md`,
§Desde un paquete de tareas) o nada: si no hay épica activa, antes de preguntar qué épica lee `## Revisión de la épica`
de la última épica `CERRADA` de `.ai/STATE.md §Mapa de fases`; si su decisión es opción **a)** y las filas
`Revisión de la épica <NN>` que abrió siguen abiertas sin `Destino` en `.ai/BACKLOG.md`, propón directamente esa épica
de corrección con esas filas. Si no, pregunta qué épica.

## Antes de escribir

- **Lee por secciones, no documentos enteros.** Cada llamada a una herramienta vuelve a leer todo el contexto, y una
  épica que lee la hoja de ruta, `.ai/DOMAIN.md` y `FEATURES.md` completos los paga en cada turno. De `.ai/DOMAIN.md`
  y `.ai/BACKLOG.md`, el índice y una línea por fila de `sh bin/phase-context.sh --compact` (el contrato con el repo hermano está
  en `.ai/project/CONTRACT.md`), y enteras sólo las entradas que cita la épica (`--decision`) y las filas de su área
  (`grep`); de `FEATURES.md`, `GLOSSARY.md` y `CONTRACT.md`, sólo las filas/secciones de su área (**nunca** `read_file` sin rango de líneas sobre `ROADMAP*.md`, `CONTRACT.md`, `FEATURES.md` ni `GLOSSARY.md`). Las búsquedas amplias o ruidosas —barridos
  iniciales de `.ai/BACKLOG.md` (filas abiertas/diferidas), `FEATURES.md`, búsquedas transversales de símbolos, conteos
  o explorar un repo hermano— van al subagente `explorer` (Haiku / `flash_lite`, sólo lee; en paralelo si son frentes
  independientes) antes de hacer `grep`/`read_file` masivos en el hilo principal; pero si ya conoces los 1–3 archivos
  exactos léelos directo sin delegar. Las mediciones que escriben archivos (copia temporal, build, servidor, sondas) van
  al subagente `medidor`
  (Sonnet / `flash`) con un encargo cerrado (dónde, qué medir y qué devolver: la salida de cada orden y su conclusión),
  y las sondas de una misma copia van en un solo script, no una orden por turno. `general-purpose` no: hereda el modelo
  de esta sesión y encarece cada medición.
- Haz la lectura en frío de `CLAUDE.md §Orden de lectura` con `sh bin/phase-context.sh --compact <NN-slug>`; **si la épica es
  nueva y su carpeta aún no existe, sin argumentos** (con un slug que no existe sale 1). Además, `.ai/PROTOCOL.md` y
  el epic-plan si la épica ya existe. Para una fase, `sh bin/phase-context.sh --compact <epica> <FF>` trae lo que dejó la anterior.
- **Agrupa las preguntas a la persona al inicio** (antes de acumular >120k tokens): en Antigravity la caché implícita expira tras pausas ≥55–60 s, así que cada espera intermedia vuelve a pagar el contexto entero sin caché.
- **El ámbito de commit de la épica se decide aquí, no en la última fase.** Lee `.ai/project/COMMIT-SCOPES.md` (es
  corto): si el área de la épica ya tiene ámbito, úsalo. Si estrena uno (`legal`, `exports`…), regístralo tú, con su
  línea, en el commit de planificación; las fases lo usan sin registrarlo. `bin/check-plan.sh` falla (P6) con un
  ámbito que ni está registrado ni registra una fase anterior, y hacerlo al final cuesta lo de seguir 100k tokens más.
- **Consulta `.ai/project/GLOSSARY.md` y la hoja de ruta (`ROADMAP*.md`) de forma selectiva**: no los leas enteros
  en el hilo principal (pueden pesar 40–120KB). Usa `grep` por los términos del área o delega el barrido a `explorer`
  (`flash_lite`) para recibir sólo el extracto de esta épica. Los nombres del código van en inglés y, si la épica
  introduce un término nuevo, lo indica para que la fase que lo crea añada su fila.
- **Lee el código real** de la zona que se va a tocar y mide lo que se pueda medir (`grep`, conteos,
  `bash bin/verify.sh`). Un plan escrito sin mirar el código asume cosas falsas.
- Si la duda es del contrato con el otro repo, lee también su código (`CLAUDE.md §El otro repositorio`). Lo que la
  fase necesite del otro repo va escrito dentro de la fase como hecho observable, o copiado a
  `.ai/handoffs/<AAAA-MM-DD>-<tema>/`. Nunca un enlace a un documento del otro repo.

## Épica

Archivo `.ai/epics/<NN-slug>/epic-plan.md`, a partir de `.ai/templates/epic-plan.template.md`. `NN` son dos dígitos
y el slug, kebab-case.

- **Objetivo** en lenguaje de negocio; **Por qué ahora** (el coste de no hacerlo); **Fuera de alcance** explícito:
  lo que alguien podría creer razonablemente que entra.
- **Contrato HTTP**: exactamente uno de `SIN CAMBIOS`, `CAMBIO AUTORIZADO` (campo por campo) o
  `REQUIERE DECISIÓN` (la épica se bloquea hasta decidir). Cambiar una URL, un verbo, un status, una clave o un
  mensaje **es** cambiar el contrato, aunque sea para cerrar un agujero (`.ai/RULES.md §Contrato HTTP`). Todo
  `CAMBIO AUTORIZADO` necesita antes una decisión fechada en `.ai/DOMAIN.md §Decisiones tomadas`; si contradice una
  anterior, se escribe como enmienda de esa.
- **Los campos propios del stack** que traiga la plantilla (p. ej. migraciones) se rellenan según `.ai/RULES.md`.
  Cada columna que liste «Migraciones» se contrasta con la fase que la crea: si la fase que la usa no es la que la
  crea, la que la crea la lista en sus «Archivos». Una columna que sólo está en el epic-plan acaba en una migración
  `add_*` aparte.
- **Decisiones pendientes**: cada una se crea primero como fila de `.ai/DOMAIN.md §Decisiones pendientes`, con
  `Bloquea` en la forma `NN/FF` (épica/fase) o `NN` (épica completa). El epic-plan sólo nombra los ids y, si
  aporta, la recomendación argumentada. **Nunca una tabla propia**: una copia de `DOMAIN.md` acaba contradiciéndolo.
- **Decisiones ya tomadas**: sólo lo específico de la épica; lo general vive en `.ai/DOMAIN.md`. La que esta sesión
  escribe allí para la épica lleva «(épica NN)» en el título, y `bin/archive-memory.sh` la archiva al cerrarla; sólo la
  transversal va con «(sesión de planificación)» a secas.
  Una medida del entorno de los E2E (un enlace, un servicio, una variable) se contrasta también con el workflow de la
  CI que los corre; si difieren, la fase que lo estrena lista ese workflow en sus «Archivos».
- **Fases**: tabla con número, qué cubre y de qué depende. Cada fase se escribe con `/plan-phase`; numeración en
  §Numeración.
- **Corte de fases con E2E.** Si los E2E de la épica van en una sola fase al final, planifica detrás una fase de
  corrección con hueco, o adelanta un E2E mínimo de cada recorrido a la fase que lo construye: un fallo que sólo
  enseña el navegador aparece cuando ya no queda fase que lo arregle.
- **Riesgos conocidos**: dónde esperas que la ejecución se bloquee o se equivoque. Un riesgo que dice cómo se mide
  algo se contrasta con la «Trampas» de la nota vendorizada de esa herramienta, si el stack la trae (`docs/vendor/`),
  y con `.ai/project/` (`grep -rn "<símbolo>" .ai/project docs/vendor`).
- **El e2e en el criterio de cierre**: si el stack tiene suite E2E, el criterio de cierre de la épica incluye una
  casilla con la suite entera (`npx playwright test`); las fases sólo corren los specs que crean o cambian.
- **Criterio de cierre**: una cifra literal que una fase posterior puede mover (25 `X-Request-Id`, 5 filas de un
  runbook, medidas en un prototipo) se escribe como cota (`≥ 25`) o con la cuenta del final de la épica. Y antes de
  afirmar «ningún test existente cambia», un `grep` de los tests que aserten sobre lo que la épica cambia, con su salida
  en el epic-plan. Y cada cosa que una casilla cuenta (las filas de un runbook, unos términos, unos casos) se
  contrasta con la fase que la crea, y esa fase la lista en sus «Archivos», como las columnas de «Migraciones»: una
  fila que llegó fuera de una fase deja la casilla sin quien la cumpla. Comandos que se pueden cumplir, medidos contra el repo al escribirlos
  (`.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`) y contra el **estado final previsto** de las
  fases, que es contra el que los ejecuta quien cierra la épica. Un `grep` que exige que desaparezca un texto que
  otro entregable obliga a conservar no se cumplirá nunca, y un `grep -c` de un símbolo cuenta todas sus apariciones.
  Un criterio que repite el de una fase (un E2E) usa su misma orden y lo que necesita, no una versión corta. **Cada afirmación del
  Objetivo tiene al menos una casilla que la observa tal como está escrita**: la línea de log entera, no uno de sus
  campos; todos los ayudantes del tipo que nombra, no sólo los de las filas del backlog. Si no se puede observar, la
  afirmación se acota en el Objetivo. En una épica de corrección, que sus filas estén archivadas no sustituye a esa
  casilla. Lo comprueba, casilla a casilla, quien cierra la última fase: escríbelo para que se pueda comprobar sin
  interpretar.
- **Una afirmación de exclusividad** del Objetivo («sólo», «nunca») nombra los caminos que conceden lo exclusivo (el
  token, la sesión, un correo verificado o no), y su casilla del criterio de cierre los observa **todos**.
- **Cada «(hoy N)» de un criterio** se copia de una salida real, y una orden cuyo «hoy» no es un número ni un texto
  (una versión, un código de salida) lleva también su «hoy …» literal (`.claude/skills/plan-phase/SKILL.md §Antes de dar
  el plan por listo`).
- **Un fallo intermitente** (`.ai/WORKFLOW.md §Cuando un gate se pone rojo por algo ajeno a la fase`) no se cierra con
  «N pasadas seguidas en verde». La casilla que observa el arreglo es un test que reproduce la causa medida (falla en la base, pasa en la rama); las
  N pasadas sólo valen si en la base fallaron al menos una vez con la misma orden.
- **Estado**: nace `SIN_EMPEZAR`; después lo mueve el ejecutor (`.claude/skills/phase/SKILL.md §Estado de una fase`).
- **Triaje del backlog.** Al planificar una épica, revisa las filas abiertas de `.ai/BACKLOG.md` de su área y ponles
  `Destino` (la épica que las cerrará) o déjalas en `—` a sabiendas. Cuando las filas abiertas **sin** `Destino`
  pasen de **25**, la siguiente épica que se planifique es de corrección. Las filas `diferido — <condición>` no
  cuentan para ese umbral, pero sí se contrastan: si el alcance de la épica cumple la condición de una (de cualquier
  área), pasa a `Destino` de la épica o se nombra en su «Fuera de alcance».
  Las filas que abrió una `/review-epic` (su Hallazgo empieza por «Revisión de la épica») y que la persona decidió
  llevar a una épica de corrección son su base: se les pone `Destino` aquí, en cuanto la épica existe.
  **Las filas de `.ai/PROTOCOL.md` de alcance `proyecto` en `propuesta`** se listan junto a las del backlog y se
  pregunta a la persona cuáles se aplican en esta planificación: las de `núcleo` y `stack` salen por
  `bin/protocol-feedback.sh`, pero éstas sólo avanzan si la planificación las recoge. Las duplicadas se descartan.
- Añade una fila por fase a `.ai/STATE.md §Mapa de fases`, en estado `SIN_PLANIFICAR` mientras no exista el archivo
  de la fase.

## Desde un paquete de tareas

Un **paquete** es la parte de un plan externo (una etapa, un tramo) que la persona copia en `.ai/stages/<id>.md`, con
el formato de `.ai/stages/README.md`. Sus tareas **ya están planificadas**: aquí no se discuten ni se parten, se
convierten.

1. **Las tareas de este repo.** Las filas cuyo `Repo` es este repo. Las de un repo hermano no entran: si una tarea de
   aquí depende de una de allí, la fase lo dice en su §2 como condición, con el hecho observable que espera.
2. **Una épica por paquete**, con el `Objetivo` del paquete y, en «Decisiones ya tomadas», la cita
   `.ai/stages/<id>.md §Decisiones vigentes`: no se copian a `.ai/DOMAIN.md` ni se vuelven a preguntar.
3. **Una fase por tarea**, en el orden de sus dependencias, con `/plan-phase`. En su cabecera,
   `> **Tarea externa:** <ID>`; su objetivo es la tarea; en su §5, el criterio de aceptación **copiado literal**
   seguido del comando o los comandos que lo prueban (`- [ ] <criterio> — \`<comando>\``). El chequeo «tareas» de
   `bin/check-docs.sh` falla si el ID no está en un paquete o el criterio no aparece tal cual.
4. **El tipo de cada fase** sale de la tarea (`.claude/skills/plan-phase/SKILL.md §Tipos de tarea`): lo que se
   hace fuera del repo es operación; lo que confirma un tercero, validación externa.
5. **Si falta una decisión** que ni el paquete ni `.ai/DOMAIN.md` resuelven, o una tarea no cabe en una fase
   (`.claude/skills/plan-phase/SKILL.md §Reglas de corte`): STOP & ASK (`.ai/WORKFLOW.md §STOP & ASK`). No se
   inventa la respuesta ni se parte la tarea por tu cuenta: partirla es cambiar el plan externo.

Si el plan externo cambia una tarea, la persona actualiza el paquete y la fase se replanifica: mientras el criterio
de la fase no coincida con el del paquete, el guardián falla.

## Numeración

**Las fases no se renumeran.** Una fase nueva se añade al final de su épica o, si tiene que ir entre dos existentes,
con sufijo de letra (`02b`). Nunca se cambia ni se reutiliza el número de una fase existente: todo lo que la cita
(`.ai/DOMAIN.md`, `.ai/BACKLOG.md`, otras fases) quedaría apuntando a otra cosa. `bin/check-docs.sh` falla si una
referencia `NN/FF` o «fase FF» no existe en la tabla de su épica.

### Insertar una fase entre dos existentes

1. **Número y orden.** Sufijo de letra tras la anterior (`03b`, `03c`). Su fila va **justo detrás** de la anterior,
   en la tabla «Fases» del epic-plan y en `.ai/STATE.md §Mapa de fases`. El orden de las filas es el orden de
   ejecución, y la rama de una fase sale de la de la fila anterior (`.claude/skills/phase/SKILL.md §Rama de la fase`).
2. **La fase siguiente.** Su «Depende de» pasa a la fase nueva, y su §2 pasa a leer el «Lo que la siguiente fase
   necesita saber» de la nueva. Revisa lo que su texto daba por hecho de la anterior.
3. **La épica.** Si la fase nueva cambia el contrato o lo que el stack obliga a declarar, añádelo al epic-plan, con
   su decisión en `.ai/DOMAIN.md`, y sus riesgos. El criterio de cierre no cuenta fases: dice «todas las fases de
   la tabla».
4. **El puntero.** Si la fase nueva queda antes de la activa, la cabecera de `.ai/STATE.md` pasa a apuntar a ella.
5. **Dónde se commitea**, cuando el Tech Lead lo pida: en la rama que va a servir de base a la fase nueva (la de la
   fase anterior, o `main` si ya está mergeada). `/phase` sólo ofrece bases cuyo `.ai/STATE.md` apunta ya a la fase.

## Ejecución con run-epic

Opcional: `> **Ejecución:** run-epic` en la cabecera (`.claude/skills/run-epic/SKILL.md`): una rama `epic/<NN-slug>` y un PR para
toda la épica. **No** declara `Rama base`; ≤ `EPIC_MAX_PHASES` fases (8); las de operación/validación externa, sólo al final;
sin tope de archivos por fase. `sh bin/check-plan.sh` lo valida (P10). Corre de una vez: un orquestador lanza un `phase-runner` por fase y sólo se para en un STOP & ASK.

**Convertir una épica ya planificada** (lo ofrece `/run-epic` cuando no la declara): pon la línea y corre
`sh bin/check-plan.sh <slug>`. Si P10 falla por el tope de fases, una fase de operación/validación externa que no va al
final o con casillas `[humano]`/`[entorno]` (retiradas en core 3.0.0) o una `Rama base` que ya se usó, di cuál y no la conviertas. Si no: fuera las menciones a «sin rama base» del
epic-plan y de `.ai/DOMAIN.md`, `bash bin/verify.sh --fast` y sus tests focalizados en el §5 de cada fase intermedia,
`check-plan` y `sh bin/check-docs.sh --strict` en verde, y el PR de planificación (§Antes de dar la épica por lista),
que se fusiona antes de lanzar `/run-epic`.

## Rama base de la épica

Opcional. Una épica puede declarar una **rama base propia** con el campo ``> **Rama base:** `epic/<NN-slug>` `` de su
cabecera. Sirve para una épica estructural (migración de motor, refactor mayor, reescritura de un módulo) que prevé
varios merges intermedios que no se quieren en `main`.

- Se declara al planificar, mientras la épica está `SIN_EMPEZAR`. Una vez arranca su primera fase, no se añade ni se
  cambia: obligaría a rebasear las ramas abiertas.
- La rama se crea desde `main` al empezar la primera fase, y las fases cuelgan de ella
  (`.claude/skills/phase/SKILL.md §Rama de la fase`). Los merges entre fases van a `epic/<NN-slug>`; `main` recibe el
  merge de la rama base sólo al cerrar la épica.
- Si la épica no la declara, cada fase parte de la rama de la fase anterior o de `main`.

## Antes de dar la épica por lista

1. Cada fase con `/plan-phase`, hasta su propio «Antes de dar el plan por listo». **Corre
   `sh bin/check-plan.sh <NN-slug> 01` en cuanto exista la fase 01**, antes de redactar las demás: un error de rutas
   o de ámbitos falla igual en todas, y a esa altura el contexto es de ~120k, no de ~300k.
2. El criterio de cierre, medido como un criterio de fase.
3. **Las dependencias que trae un generador** (un CLI como el de shadcn/ui, un `init`) no se escriben de memoria: lo
   que pide lo decide a menudo un registro remoto, no la versión del CLI. Se autorizan con la lista que imprime su
   `--dry-run` al planificar, o como «lo que pida `<cli>@<versión>`», que el ejecutor contrasta con su `--dry-run`
   antes de lanzarlo (`.ai/WORKFLOW.md §Dependencia nueva`).
4. `sh bin/check-docs.sh --strict` y `sh bin/check-plan.sh <NN-slug>` en verde.
5. Di qué dejaste fuera a propósito, y dónde esperas que la ejecución se bloquee y por qué.
6. **Tokens de la sesión**: `sh bin/session-tokens.sh --out .ai/epics/<NN-slug>/evidence/plan-epic-tokens.txt`
   (suelta; con un paquete de varias épicas, en la primera), que entra en el commit del paso 7. Lo que imprime es la
   línea del chat: el `.txt` no se relee. Es sólo de esta sesión.

7. **Entrega de la planificación** (también la de `/plan-phase` y `/review-epic`, que la citan). Con `check-docs --strict` y `check-plan` en verde, y sin preguntar, crea desde `main` la rama
   `chore/plan-epic-<NN-slug>`, el commit `chore(planning): plan epic <NN>, <qué>`, `git push -u origin <rama>` y
   `gh pr create` con el resumen de la épica, sus fases y lo que queda fuera. Cada orden va suelta. **Tras el PR,
   firma con `sh bin/signoff.sh` (suelta) y no mergees**: lo hace el Tech Lead. Firmar no es aprobar: publica el
   resultado real de `bin/verify.sh`. Si la orden se deniega, sigue `phase/cierre.md §Entrega` (paso 5) y deja como
   última línea de tu entrega `! sh bin/signoff.sh` para la persona. **Tu última respuesta lleva la URL completa del PR**
   (`https://github.com/<owner>/<repo>/pull/<N>`), como la imprime `gh pr create`, en una línea propia: no basta «PR
   #N». Si el PR no se pudo crear, dice la orden que falta. Si el proyecto prefiere revisar antes del
   commit, lo declara con una línea en `.ai/project/README.md` (§Planificación: «Planificación: revisar antes de commitear») y
   entonces el commit y el PR esperan a que la persona lo pida.

**Pausa por cuota durante la planificación.** Si llega un aviso de cuota (5h/7d) o la persona pide pausar antes del paso 7, no descartes borradores: sigue `/pause` (`sh bin/resume-state.sh save` con las fases ya redactadas, su estado en `check-plan.sh` y las decisiones contestadas en el chat) para retomar desde ahí con `/continue`.

Fuera de la planificación de una épica, la IA sólo commitea si el Tech Lead lo pide
(`.claude/skills/phase/SKILL.md §Commits durante la fase`).
