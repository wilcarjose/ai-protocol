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

1. **Mide lo que el plan da por hecho**, que es de donde salen las preguntas del Paso A:
   - **Lo que el script ya comprueba.** `sh bin/check-plan.sh <NN-slug> <FF>` valida sin leer: el criterio no asigna
     `status=` ni `path=` (zsh los reserva), no lleva comillas invertidas dentro de la orden, y su `grep` con `$` usa
     `-F` y comillas simples (P1, P2, P8); cada archivo de «Crear» no existe y los de «Modificar» y «Borrar» sí
     (P3, P4); un archivo que se borra y que un documento de `.ai/` aún cita entra con ese documento en «Modificar»
     (P5); cada ámbito de §9 está registrado (P6); y ninguna orden la deniega `.claude/settings.json` ni
     `bin/hooks/guard-bash.sh` (P7). No sustituye lo que sigue.
   - **Lo que la fase afirma que hace una orden o un config, contrastado con el código** antes de pedir que se
     documente: se lee en el `webServer`, el script o el config que la define. Si difiere de lo que el plan
     afirma, se corrige el plan.
   - **Cada criterio de §5, ejecutado contra el árbol de hoy,** tal como está escrito y en el shell de la persona
     (zsh en muchas máquinas). Lo que imprime ahora es lo que la fase tiene que mover: si ya da el resultado pedido,
     o imprime líneas que la fase no va a tocar, está mal escrito. Un `grep` se escribe contra la línea que se espera
     en **cada** archivo que busca, y contra el **estado final previsto**: lo que la propia fase crea o cambia tiene
     que dar lo que el criterio espera, y ningún criterio contradice a otro. Un `grep` que cuenta definiciones no
     ancla el patrón a `^function` si el código nuevo puede ir precedido de `export`, `async` o `default`. Un
     criterio que cuenta los tests de un `--filter=<prefijo>` se ejecuta también con los archivos nuevos de la fase,
     o el filtro se nombra de modo que no los recoja. Cada «(hoy N)» se copia de una salida real, ejecutada en la
     rama base; una orden cuyo «hoy» no es un número ni un texto (una versión, un código de salida) lleva su «hoy …»
     literal. Un ancla que puede aparecer en otras fases (un número de fase) se ancla a `Origen:` o a un nombre
     propio. Un fallo intermitente se cierra con un test que falla en la base y pasa en la rama
     (`.claude/skills/plan-epic/SKILL.md §Épica`), no con N pasadas en verde.
   - **Un archivo que la fase borra o mueve** se busca en `.ai/` (`grep -rnF '<ruta>' .ai/`): cada documento que lo
     cita entra en «Modificar» con la cita que cambia (P5 lo comprueba).
   - **Un test que la fase borra** se cuenta: con neto negativo el conteo queda por debajo de `MIN_TESTS` y
     `bin/verify.sh` sale ROJO al cerrar. La fase lista `.ai/project/verify.conf` en «Archivos» con la baja
     autorizada y el nuevo mínimo.
   - **Cada columna o campo que la fase lee o escribe** se localiza en el archivo de la fase anterior (o la migración)
     que la crea. Si no existe, entra en los «Archivos» de esta fase o se corrige la anterior.
   - **Un criterio que afirma algo del contenido de la salida de una orden** lleva la opción que la imprime
     (`--reporter=verbose` de Vitest nombra los casos; el por defecto, no) y se ejecuta una vez para verlo.
   - **Un entregable que cambia de dónde o cómo una función lee su entrada, añade o endurece validación de esquema en
     tiempo de ejecución, cambia lo que devuelve (un campo nuevo en un objeto que un test compara con `toEqual`) o el
     entorno de los tests** se contrasta con los tests que ya tiene esa función y con los de sus **llamadores, mocks y
     fixtures** en `tests/` (`grep` de su nombre; una factoría de test o un ayudante compartido de los E2E **es** una
     función):
     los que fallarían no se modifican para que pase el cambio (`CLAUDE.md §Cosas que no se hacen`). El §2 nombra los
     que no pueden cambiar y el entregable se escribe para cumplirlos; si no se puede, lo decide el Tech Lead
     (`.ai/WORKFLOW.md §Un test existente tendría que cambiar`) y se le pregunta ahora, no en el Paso A: el §7 cita
     qué test cambia y cómo, y el §4 lo lista en «Modificar». Qué aserciones cambian se mide **aplicando el cambio y
     corriendo esos tests**, no leyéndolos. Lo mismo con los tests que **afirman el contenido completo** de una
     lista, una tabla, un orden o un selector por rol que la fase amplía, y con los que **fijan una cifra o un valor
     que la fase cambia** (las opciones de un filtro, un recuento de consultas, un código de error usado de ejemplo,
     una cifra del glosario): se buscan con `grep`, y el §4 los nombra
     como cambio autorizado, con su aserción nueva y la fila del plan de commits en que cambia. En una épica
     `Ejecución: run-epic`, inclúyelos además como criterio focalizado en el §5 de la fase que los mueve:
     `--fast --related` puede no alcanzarlos y sin esa casilla el fallo no salta hasta el verify completo de la última
     fase.
   - **Un entregable que compone un componente compartido, o pasa un dato nuevo por `src/shared/`,** se contrasta
     con lo que ese código admite: las props del componente (¿hay ranura para el contenido?) y el esquema por el que
     cruza el dato (un `z.object` descarta en silencio la clave que no conoce).
   - **Un entregable que cambia lo que muestra una página o un componente** comprueba que quien le pasa el dato (la
     página o el layout que lo llama) está en «Archivos» y cuenta en el tope.
   - **Un entregable que encadena «mutar una lista → seleccionar el elemento actualizado»** comprueba si el proveedor
     de selección lee una lista de un estado o cierre de render previo; si puede quedar obsoleta en esa llamada
     síncrona, ese archivo entra en «Modificar».
   - **Un entregable que añade, mueve o sustituye una pieza de una pantalla** dice en el §3 su sitio respecto a
     vecinos con nombre (no «arriba» a secas), qué queda de lo que la rodeaba y en qué orden, y de dónde sale cada
     texto (si se copian de otro sitio, cuáles faltan allí y quién los escribe).
   - **Un entregable que acepta `null` con significado** (borrar o quitar una clave) nombra también qué hace la
     cadena vacía y lo pide en sus tests.
   - **Un entregable que es un test que recorre estados** (un menú o un diálogo abierto, un error, una pantalla que
     pide sesión) mide también esos estados, no sólo las pantallas cerradas, y el §2 pone el resultado. Una pantalla
     que pide sesión se mide con un usuario registrado contra el otro repositorio, levantado como diga
     `.ai/rules/tests.md`, como la «comprobación que escribe archivos» (más abajo).
   - **Un valor concreto que la fase da a una variable que ya valida código de una fase anterior** (un `SITE_URL`)
     se pasa por esa validación (como la «comprobación que escribe archivos»); si no se puede ejecutar, el §2 dice
     qué validación lee y a quién le toca el archivo si el valor no pasa.
   - **Cada documento que cita el §2 existe y cubre lo que la fase le atribuye**: un `grep` de la API, la sección o
     el término por el que lo cita. Si no, la fase escribe lo que falta (y lo lista en «Archivos») o el §2 deja de
     citarlo.
   - **Los símbolos que la fase empieza a usar, o que dice cómo medir, contra la capa del proyecto y las notas
     vendorizadas:** `grep -rn "<símbolo>" .ai/project` y `docs/vendor/` si existe. Una frase con «hoy», «aún no» o
     «todavía» que la fase deja falsa entra en sus «Archivos». Un riesgo que dice cómo medir algo se contrasta con la
     «Trampas» de la nota de esa herramienta.
   - **Cada término del negocio que nombran el objetivo y los entregables, y cada concepto nuevo del dominio que
     aparece sólo al nombrar un archivo o una clase del §4**, buscado en `.ai/project/GLOSSARY.md` (`grep -i`). El
     que no está es una fila nueva, y §4 lista el archivo (§Coherencia interna, «Nombres»): el revisor marca como
     bloqueante un término nuevo sin su fila.
   - **Una comprobación del §2 que escribe archivos** (un spec mínimo para probar un `webServer`, un prototipo) no es
     del Paso A, que es sin escribir código (`.claude/skills/phase/SKILL.md §Paso A — Orientación`). La haces tú
     ahora, fuera del repo, y el §2 anota lo que mediste; o es la primera fila del Plan de commits, con su criterio
     en el §5. Montar la copia (`mkdir`, `cp`, `rsync`, `du`) pide órdenes que el `allow` no trae: si es el caso, no
     la montes encadenando órdenes ni la ejecutes en el árbol con un cambio temporal; es la primera fila, y el §2 lo
     dice para que las viñetas del Paso A también.
   - **Cada orden que piden el §3 y el §5, contra el `allow` de `.claude/settings.json`** (el `deny` lo ve P7). La
     que no encaja (la instalación de la dependencia que la fase autoriza, un build, una variable delante
     `VAR=valor orden`) se anota en el §2 con el permiso que hay que abrir, para que el Paso A la ponga en sus
     viñetas (`.claude/skills/phase/SKILL.md §Paso A`); si el entorno puede fijarse donde lo diga
     `.ai/rules/tests.md`, el §5 no la escribe así.
   - **Las filas `diferido` de `.ai/BACKLOG.md`, de todas las áreas, contra lo que la fase construye.** La que su
     fase cumple deja de estar diferida: entra en la fase o se nombra en lo que ésta deja fuera.
   - **Cuando una fase declara resolver una fila de `.ai/BACKLOG.md`**, incluye `.ai/BACKLOG.md` y `.ai/archive/BACKLOG.md` en «Modificar» (y `.ai/STATE.md` si la fila es de un repo hermano: actualiza `Pendientes en otros repos`) y un criterio verificable en §5 de que la fila salió del backlog al cerrar la fase; los `grep` de `| cerrado` de §5 apuntan a `.ai/archive/BACKLOG.md`, nunca a `.ai/BACKLOG.md` (`bin/check-docs.sh` prohíbe filas cerradas allí).
   - **Una fase que cambia una invariante** (quién puede ser `owner`, cuántos hay) lista las Actions, los Requests y
     los tests que ya la escriben o la suponen (`grep` de su nombre) y decide cuáles toca. Y **cada fila abierta de
     `.ai/BACKLOG.md` cuyo `Destino` es la épica de la fase, o cuyo Hallazgo nombra la fase**, sale en un entregable
     o en «No tocar» con su motivo.
   - **Un criterio con un presupuesto o un tope** (de rendimiento, de tamaño) se mide también en la rama base. Si ya
     lo roza, el §2 anota la medida y el margen.
   - **Un criterio que busca dentro de `.ai/` excluye `.ai/PROTOCOL.md`, `.ai/archive/` y `.ai/epics/`**: narran lo
     que se quitó, así que contienen las cadenas que el criterio persigue.
   - **Un entregable que hace fallar una configuración inválida** dice si falla al arrancar la aplicación o al
     primer uso (con un binding perezoso no son lo mismo).
   - **Un criterio sobre lo que hace un proceso** (arrancar, instalar, desplegar, fallar) se ejecuta, no se deduce
     leyendo el código del framework. Si no se puede ejecutar sin el cambio, el §2 lo dice para que el Paso A lo
     mida lo primero.
   - **Un entregable que depende del efecto de una librería en un entorno concreto** (un middleware durante el
     prerender, un plugin en el build) fija el **criterio observable** y deja el mecanismo al ejecutor, o pide
     medirlo con un cambio mínimo antes de prescribirlo.
   - **Un mecanismo medido para unas operaciones se mide para todas las del entregable, o se deja para todas.**
   - **Una fila que cambia algo de lo que se genera un archivo que un gate compara con el commiteado** (el contrato,
     unos tipos) incluye su regeneración en la misma fila, y lo que el §2 afirma de ese archivo se mide ejecutando
     el generador. Los archivos que **dejan de compilar** al regenerar un tipo (los fixtures tipados) van en esa
     misma fila: una fila sólo se commitea en verde.
   - **Lo que la fase sube como artefacto de una herramienta en la CI** (un informe, capturas, trazas) se mide
     ejecutándola con `CI=true`. El §3 o el §6 dicen qué archivos produce allí y con qué opción.
   - **Un criterio o una regla que depende del tiempo** (un cupo por minuto, una ventana, un id sacado de la hora)
     se contrasta con la **duración medida** de la orden que lo ejercita: si dura menos que la ventana, la segunda
     pasada cae en la misma.
   - **Un criterio sobre el texto de una respuesta** (un error, un mensaje traducido) se mide con una petición real
     contra la aplicación: muchos textos los pone el framework.
   - **Si la fase cambia la versión de una herramienta** (lenguaje, gestor de paquetes, runner), mide los artefactos
     del repo (lockfile, build) con esa versión. **Si cambia cómo se llega a un sistema** (despliegue, CI), mira
     desde dónde conecta cada paso; una acción de terceros que recibe un secreto se fija por commit.
   - **Un entregable que depende de una particularidad del stack** (un ORM, un analizador estático) comprueba su
     documentación y `.ai/rules/arquitectura.md` (§Al planificar, si el stack la trae) y lista en «Archivos» lo que
     esa particularidad obliga a tocar.
   - **Un criterio que necesita algo que la fase no levanta** (un servicio, otro repo, un motor de base de datos
     concreto, unos datos) lo nombra, con el motor si importa, y el §2 dice quién lo provee: quien ejecuta no puede
     sustituirlo por otra prueba (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`). Quién lo provee es
     quien diga `.ai/rules/tests.md`: si es la persona, el §2 lo escribe como un bloque «para la persona», con las
     órdenes listas para pegar. Si sólo lo puede comprobar la persona, va a `/test-epic` o al Criterio de cierre de la
     épica (§Tipos de tarea), no a una casilla de la fase.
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
