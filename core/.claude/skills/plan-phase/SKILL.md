---
name: plan-phase
description: Crea o cambia una fase de una épica (.ai/epics/<NN-slug>/phase-<FF>.md), con sus reglas de corte, su tipo de tarea y su coherencia. Para planificar, no para ejecutar una fase.
argument-hint: "<epica> [numero-de-fase]"
---

# /plan-phase — fases

> Para quien **crea o cambia** una fase, sea humano o IA. La épica y su tabla «Fases» se escriben con `/plan-epic`
> (`.claude/skills/plan-epic/SKILL.md`), que también dice qué leer antes de escribir
> (`.claude/skills/plan-epic/SKILL.md §Antes de escribir`). La ejecución sigue `/phase`, y esta guía no entra en su
> lectura en frío. Si choca con `.ai/RULES.md`, `.ai/WORKFLOW.md`, la skill `/phase` o `CLAUDE.md`, ganan ellos.

Argumentos: `$ARGUMENTS`: la épica (`<NN-slug>`) y, si la fase ya existe, su número.

## Fase

Archivo `.ai/epics/<NN-slug>/phase-<FF>.md`, a partir de `.ai/templates/phase.template.md`. Su número sale de la
tabla «Fases» del epic-plan (`.claude/skills/plan-epic/SKILL.md §Numeración`). Si sale de un paquete de tareas,
además `.claude/skills/plan-epic/SKILL.md §Desde un paquete de tareas`.

### Reglas de corte

- Termina con `bash bin/verify.sh` en verde. Si no puede, está mal cortada.
- Se revisa en veinte minutos. Si no, pártela.
- **Un solo objetivo**, en una frase. Si necesitas dos, son dos fases.
- En una épica `Ejecución: run-epic` (`.claude/skills/run-epic/SKILL.md`): sin tope de archivos, hasta ~10 entregables, y
  las intermedias llevan en §5 `- [ ] bash bin/verify.sh --fast en verde` y sus tests focalizados (P10).
- **Entre 3 y 7 entregables** (1 o 2 en una fase ligera, §Fases ligeras), concretos y observables, y **unos 20
  archivos de código como mucho**. Cuentan el código, los tests, las migraciones, la configuración y los `.md` que
  cambian el comportamiento del protocolo (`.ai/rules/`, `.claude/skills/`, las plantillas). No cuentan la
  documentación (`docs/`, `.ai/project/`, la propia fase, `STATE.md`, `BACKLOG.md`), los archivos generados
  (baselines, lockfiles, snapshots) ni las traducciones. Una excepción aceptada por el Tech Lead se anota en el §7 de
  la fase. Calibra con la sección «Calibración» de las fases ya cerradas.
- No depende de ninguna fase futura: su «Depende de» sólo cita fases anteriores (`bin/check-docs.sh` lo comprueba).
- **Un entregable, una viñeta.** Nunca dos en el mismo número, y menos si uno tiene gate y el otro no: el gate se
  lleva la viñeta entera (un traspaso al otro repo escrito junto a los tests de contrato se da por hecho en cuanto
  pasan los tests).
- **Ningún entregable condicional.** «X si Y» lo resuelve quien planifica, no quien ejecuta. Si de verdad depende de
  algo que sólo se sabe ejecutando, el entregable dice **quién decide y con qué evidencia**, y su criterio comprueba
  la decisión, no el resultado.

### Tipos de tarea

La cabecera dice `> **Tipo:**` (sin la línea, `código`). `bash bin/verify.sh` en verde vale para los tres.

- **`código`**: cambia el comportamiento del repo, con sus tests. Lo comprueba todo `bin/verify.sh` y los comandos
  del §5.
- **`operación`**: algo que se hace en un sistema fuera del repo (un servidor, un proveedor, el DNS, una tarea
  programada, datos de producción). Los entregables son **versionados**: los scripts, la configuración y un runbook
  en `docs/runbooks/<tema>.md` con los pasos, cómo se comprueba cada uno y cómo se deshace. La IA no los ejecuta
  contra el sistema real.
- **`validación externa`**: lo que sólo confirma un tercero o el mundo real (una revisión legal, la aceptación de un
  proveedor, una prueba con usuarios, una medición en producción). Los entregables son lo que se le entrega y cómo
  se registra su respuesta.

Sin casillas `[humano]` ni `[entorno]` en una fase: `bin/check-docs.sh` y `check-plan` las rechazan (core 3.0.0,
`docs/plan-test-epic.md §Contrato nuevo`). La prueba funcional propia se hace con `/test-epic <NN-slug>` cuando la épica
cierra; la evidencia de un tercero va como casilla del «Criterio de cierre» de la épica (quién la aporta y dónde se pega);
lo que este servidor no puede comprobar (Docker en un VPS) se declara en RESULTADOS como «No verificado aquí: <qué>», con
fila de BACKLOG.

### Fases ligeras

`> **Modo:** ligero` para un cambio pequeño y previsible: **uno o dos entregables**, `Contrato HTTP: SIN CAMBIOS`,
sin migraciones, sin dependencia nueva y sin tocar una zona sensible. Su revisión y su cierre son reducidos
(`.claude/skills/phase/cierre.md §Cierre ligero`). Si dudas de que sea ligera, no lo es. `bin/check-docs.sh` exige
uno o dos entregables, el contrato sin cambios y, si la plantilla lo pide, «Migraciones: ninguna».

### Coherencia interna

- **Búsquedas amplias y mediciones, a un subagente (delegación opcional según contexto).** Los barridos amplios o
  ruidosos (muchas rutas, usos o explorar el repo hermano) van a `explorer` (Haiku / `flash_lite`, en paralelo si son
  independientes), mientras que 1–3 archivos conocidos se leen directo para evitar doble lectura; lo que escribe o
  ejecuta en una copia (un build, qué rompería un cambio) va a `medidor` (Sonnet / `flash`), nunca a `general-purpose`.
- **«No tocar»:** la ruta de una viñeta va al principio, entre comillas invertidas (varias, unidas con «, » o « y »);
  lo demás de la viñeta es prosa y el guardián no la lee. Una ruta de «Crear», «Modificar» o «Borrar» que cae en una
  viñeta de «No tocar» es un error de `bin/check-plan.sh` (P9); una exclusión parcial dice «salvo» o «excepto».

- **Ruta de una evidencia.** La que crea la fase es siempre `.ai/epics/<NN-slug>/evidence/<FF>-<nombre>.txt`, la misma
  en «Crear», en los criterios y en el epic-plan (`cierre.md §Cierre de fase` paso 3). Una ruta que empieza en
  `evidence/` es otro archivo desde la raíz del repo.
- **Archivos.** Todo archivo que toque un entregable está en «Crear», «Modificar» o «Borrar». Si una regla de
  arquitectura prohíbe algo que otros archivos hacen hoy, esos archivos entran en la fase o la regla sale de ella.
  Si la fase retira, renombra o cambia cómo se llega a algo (una ruta, una clase, una clave de traducción), busca
  con `grep` sus usos en el código **y en los tests**: cada archivo que lo usa entra en la fase, y ninguno queda en
  «No tocar». Antes de cerrar el §4, contrástalo con los supuestos del traspaso de la fase anterior
  (`sh bin/handoff.sh`) y con todo lo que el §2 o el §3 mandan escribir (una nota, un test, una fila). El ámbito de
  la feature lo registró `/plan-epic` en su commit de planificación: la fase lo usa y no lo lista. Si **estrena** uno
  que la épica no registró (una fase suelta), lista `.ai/project/COMMIT-SCOPES.md` en «Modificar» y su registro va en
  la **primera** fila del Plan de commits (`bin/check-protocol.sh` falla en el primer commit que lo usa; las fases
  siguientes lo dan por registrado, P6). Una fase que instala una dependencia lista `.ai/project/DECISIONS.md` en «Modificar»
  (`.ai/WORKFLOW.md §Dependencia nueva`). **Cada ámbito del «Plan de commits»**, también el de un `docs(<ámbito>): …` (`backlog` no es un ámbito), es
  un transversal de `.ai/RULES.md §Ámbitos de commit`, `phase-<NN>-<FF>`, uno de `.ai/project/COMMIT-SCOPES.md` o
  uno que la primera fila registra (P6 de `bin/check-plan.sh`).
- **Tests donde puedan ejecutarse.** Cada test va en la suite que puede ejecutarlo (`.ai/rules/tests.md`). Nunca
  expresiones regulares sobre el código fuente (`.ai/WORKFLOW.md §Obediencia arquitectónica`).
- **Criterios de éxito (§5).** Cada uno es un comando, y todos pueden cumplirse a la vez. Mídelos al escribirlos
  (§Antes de dar el plan por listo). **Ninguno depende de la CI del PR**: las casillas se marcan en el cierre, antes
  de que exista el PR (`.claude/skills/phase/cierre.md §Entrega`); lo que mide un job de la CI se pide con la misma
  orden, ejecutada en la sesión. La orden más simple: `test -f`, `grep -q` y `jq -e` antes que `node -e`; las
  ediciones, con Edit/Write, nunca con `fs.writeFileSync` (los hooks `bin/hooks/guard-*.sh` lo bloquean en archivos
  del kit o de «No tocar»). **Cuando la fase crea o modifica un spec E2E** y el runner lo soporta, escribe el criterio
  de §5 directamente con `--repeat-each=5` para que el ejecutor lo verifique en la primera pasada y no lo frene la
  revisión de tramo.
- **Todo entregable que ningún gate ve tiene su propio criterio en §5** con un comando: un traspaso a otro repo, una
  fila de un runbook, una tabla de un documento. Una instrucción que está en el §3 y en ningún §5 se pierde.
- **Contrato** de la fase igual al que dicen el epic-plan y `.ai/DOMAIN.md`. Con `CAMBIO AUTORIZADO`, el plan
  decide en qué orden se despliegan los dos repos y por qué. Es un entregable: su fila en
  `docs/runbooks/release.md §Pasos por fase`, con el otro repo en «Cuándo», y el `**Despliegue:**` del traspaso
  (`.claude/skills/phase/cierre.md §Traspaso al otro repo`).
- **Plan de commits (§9).** Cada entregable que cambia archivos se mapea a una fila; una fila puede cubrir varios
  relacionados; los que no cambian archivos no llevan fila. **Cada archivo de «Crear» y «Modificar»**, también un
  documento del proyecto, cae en la fila que lo toca, o va «con la fila N», o es una fila propia: «al cierre» sólo
  vale para lo que el cierre ya escribe (`cierre.md §Cierre de fase`). Un entregable que ningún gate ve va en su fila
  propia. **Orden:** cada fila pasa `bash bin/verify.sh --fast` sola. Si la fase activa una regla de linter (o un
  gate) y arregla lo que ésta marca, la fila del arreglo va antes; si el arreglo sólo sale con la regla activa (un
  `--fix`), van en la misma fila. Los commits de arranque y de cierre no van en §9
  (`.claude/skills/phase/SKILL.md §Commits durante la fase`).
- **Referencias** a clases, métodos o secciones, nunca a números de línea (`.ai/WORKFLOW.md §Documentación`).
- **Contexto que debes leer antes (§2).** Rutas concretas (lo que dejó la fase anterior ya lo trae el Paso A): los
  temas de `.ai/rules/` que toca la fase (el índice está en `.ai/RULES.md`) y las filas de `.ai/project/FEATURES.md`
  de las funcionalidades que toca; si crea una o le añade una carpeta, §4 lista ese archivo. Si la fase lee
  cabeceras, la IP o la identidad de quien llama, también `.ai/project/CONTRACT.md`. `.ai/RULES.md` y
  `.ai/WORKFLOW.md` se leen siempre; no los listes. El revisor lee lo mismo (`.claude/agents/reviewer.md`): un tema
  que no está aquí no lo revisa nadie.
- **Nombres.** Lo que crea la fase (carpetas, clases, tablas, rutas, claves de traducción, códigos de error) se
  nombra en inglés con los términos de `.ai/project/GLOSSARY.md` (`.ai/RULES.md §Lista negra`). Un término nuevo es
  una fila más, y §4 lista ese archivo; los textos para el usuario van en las traducciones, en el idioma de
  `.ai/project/CROSS-CUTTING.md §Idiomas`. Los comentarios y nombres de un workflow o script del proyecto, en
  inglés; el runbook y el README, en el idioma de la documentación. No copies el idioma del `verify.yml` del kit.
- **No tocar (§4).** Sólo exclusiones específicas de esta fase (`.ai/RULES.md §Alcance` y
  `CLAUDE.md §Cosas que no se hacen` no se repiten). **Restricciones (§6):** sólo las de esta fase.
- **Decisiones ya tomadas (§7).** Cita cada una con su id de `.ai/DOMAIN.md` o su fecha y una línea de resumen.
- **Preguntas abiertas (§8)** y **Revisión (§10)**: vacías al planificar, con el texto de la plantilla.
- **Topes numéricos.** Un criterio con un tope («≤ 130 líneas») dice contra qué se midió y si alcanza a lo que ya
  existía o sólo a lo nuevo.

### Fases redactadas por adelantado

Se puede redactar una fase antes de que cierre la anterior. Anota en su §2 o en su §8 qué supuestos dependen de la
fase anterior; el ejecutor la revalida en el Paso A (`.claude/skills/phase/SKILL.md §Paso A — Orientación`).
`bin/check-plan.sh` da por buenos los archivos que crea o borra una fase anterior aún no HECHA.

**Si una fase posterior amplía lo que construye una anterior de la misma épica**, la anterior no afirma en un test la
ausencia de eso: escribe lo que hay («el menú de un `admin` no tiene items de rol»), no lo que falta. Si no puede
evitarlo, la posterior nombra ese caso en su §4 como cambio autorizado.

## Antes de dar el plan por listo

**Cuida el contexto**: `.claude/skills/plan-epic/SKILL.md §Antes de escribir` (leer por secciones, delegar las
búsquedas y las mediciones que escriben archivos).

1. **Mide lo que el plan da por hecho**, que es de donde salen las preguntas del Paso A.
   - Ejecuta `sh bin/check-plan.sh <NN-slug> <FF>` (comprueba P1–P10: rutas, ámbitos, borrados citados en `.ai/`, sintaxis `grep`/`status=`/`path=`, órdenes denegadas y reglas de `run-epic`).
   - Lee `.claude/skills/plan-phase/checklist.md` **una sola vez** al cerrar el borrador (si es una épica de varias fases, al validar la primera o delegando los `grep` repetitivos a `explorer`) y verifica las viñetas que apliquen: criterios ejecutados contra la rama base, tests/llamadores/mocks/fixtures afectados (en `run-epic`, como criterio focalizado en §5), `.ai/BACKLOG.md` + `.ai/archive/BACKLOG.md` (`grep` de `| cerrado` en `.ai/archive/BACKLOG.md`), `.ai/project/GLOSSARY.md`, `allow` de `.claude/settings.json`, archivos generados, `MIN_TESTS` y dependencias del entorno.
2. `sh bin/check-docs.sh --strict` y `sh bin/check-plan.sh <NN-slug> <FF>` en verde.
3. La fila de la fase en `.ai/STATE.md §Mapa de fases` pasa a `LISTA_PARA_EJECUTAR`, y el puntero de `STATE.md`
   queda donde dice `.claude/skills/phase/SKILL.md §Estado de una fase`: es la fase que ejecutará `/phase` sin
   argumentos. `bin/check-docs.sh` falla si no.
4. Revisa `.ai/PROTOCOL.md`: si alguna fase cerrada propuso algo que afecta a lo que acabas de escribir, aplícalo
   ahora o anota por qué no.
5. Di qué dejaste fuera a propósito, y dónde esperas que la ejecución se bloquee y por qué.
6. **Tokens de la sesión**: `sh bin/session-tokens.sh --out .ai/epics/<NN-slug>/evidence/<FF>-plan-tokens.txt`
   (suelta), que entra en el commit del paso 7. Lo que imprime es la línea del chat: el `.txt` no se relee. Es sólo
   de esta sesión.
7. **Entrega.** La de `.claude/skills/plan-epic/SKILL.md §Antes de dar la épica por lista` (paso 7), con el commit
   `chore(planning): plan phase <NN>-<FF>`: rama, commit, push, `gh pr create` y `sh bin/signoff.sh` sin mergear, para
   que el PR salga con el `verify` firmado. Rige también «Planificación: revisar antes de commitear».

Fuera de la planificación, la IA sólo commitea si el Tech Lead lo pide
(`.claude/skills/phase/SKILL.md §Commits durante la fase`).
