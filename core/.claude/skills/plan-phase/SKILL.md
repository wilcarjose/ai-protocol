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
- **Entre 3 y 7 entregables** (1 o 2 en una fase ligera, §Fases ligeras), concretos y observables, y **unos 20
  archivos de código como mucho**. Cuentan el código, los tests, las migraciones, la configuración y los `.md` que
  cambian el comportamiento del protocolo (`.ai/rules/`, `.claude/skills/`, las plantillas). No cuentan la
  documentación (`docs/`, `.ai/project/`, la propia fase, `STATE.md`, `BACKLOG.md`), los archivos generados
  (baselines, lockfiles, snapshots) ni las traducciones. Si el Tech Lead acepta una excepción (p. ej. un cambio
  mecánico en muchos archivos de código), se anota en el §7 de la fase para que nadie la parta ni lo pregunte otra
  vez. Calibra estos números con la sección «Calibración» de las fases ya cerradas.
- No depende de ninguna fase futura: su «Depende de» sólo cita fases anteriores (`bin/check-docs.sh` lo comprueba).
- **Un entregable, una viñeta.** Nunca dos en el mismo número, y menos si uno tiene gate y el otro no: el gate se
  lleva la viñeta entera. Un traspaso al otro repo escrito como «tests de contrato **y** el traspaso» se da por
  hecho en cuanto pasan los tests.
- **Ningún entregable condicional.** «X si Y» lo resuelve quien planifica, no quien ejecuta al final y con prisa por
  cerrar. Si de verdad depende de algo que sólo se sabe ejecutando, el entregable dice **quién decide y con qué
  evidencia**, y su criterio de éxito comprueba la decisión, no el resultado.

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

En los dos últimos, lo que sólo la persona puede comprobar va en su casilla `- [ ] [humano] <qué evidencia>`:
quién la aporta, qué tiene que mostrar (una salida, una captura, un enlace) y dónde se pega. La IA no la marca: la
fase cierra en `ESPERA_EVIDENCIA` hasta que la persona la aporta
(`.claude/skills/phase/cierre.md §Evidencia humana`). En una fase de código, `bin/check-docs.sh` rechaza
`[humano]`. Lo que se puede ejecutar tal cual pero no en el entorno donde corre la fase (Docker en un VPS) es una
casilla `[entorno]`, de cualquier tipo: no se planifica de antemano, la pone la persona si el Paso A lo descubre.

### Fases ligeras

`> **Modo:** ligero` para un cambio pequeño y previsible: **uno o dos entregables**, `Contrato HTTP: SIN CAMBIOS`,
sin migraciones, sin dependencia nueva y sin tocar una zona sensible. Su revisión y su cierre son reducidos
(`.claude/skills/phase/cierre.md §Cierre ligero`). Si dudas de que sea ligera, no lo es. `bin/check-docs.sh` exige
uno o dos entregables, el contrato sin cambios y, si la plantilla lo pide, «Migraciones: ninguna».

### Coherencia interna

- **Ruta de una evidencia.** La que crea la fase es siempre `.ai/epics/<NN-slug>/evidence/<FF>-<nombre>.txt`, la misma
  en «Crear», en los criterios y en el epic-plan (`cierre.md §Cierre de fase` paso 3 manda las evidencias ahí). Una
  ruta que empieza en `evidence/` es otro archivo desde la raíz del repo.
- **Archivos.** Todo archivo que toque un entregable está en «Crear», «Modificar» o «Borrar». Si una regla de
  arquitectura prohíbe algo que otros archivos hacen hoy, esos archivos entran en la fase o la regla sale de ella.
  Si la fase retira o renombra algo (una ruta, una clase, una clave de traducción), o cambia cómo se llega a ello
  (un elemento que pasa a un desplegable), busca con `grep` sus usos en el código **y en los tests**: cada archivo
  que lo usa entra en la fase, y ninguno puede quedar en «No tocar». Antes de cerrar el §4, contrástalo con los
  supuestos que ya no valen del traspaso de la fase anterior (`sh bin/handoff.sh`) y con todo lo que el §2 o el §3
  mandan escribir (una nota, un test, una fila): cada archivo que nombran está en el §4. Una fase que crea una feature o una
  entidad lista `.ai/project/COMMIT-SCOPES.md` en «Modificar»: su ámbito se registra antes del primer commit que lo usa
  (`bin/check-protocol.sh` falla si no); si la fase **estrena** un ámbito, ese registro va en la **primera** fila del
  Plan de commits, no en una posterior: el gate falla en el primer commit que usa el ámbito. Una fase que instala una
  dependencia lista `.ai/project/DECISIONS.md` en «Modificar»: la dependencia entra con su fila
  (`.ai/WORKFLOW.md §Dependencia nueva`). **Cada ámbito del «Plan de commits»**, también el de un commit de
  documentación (`docs(backlog): …`), es un transversal de `.ai/RULES.md §Ámbitos de commit`, `phase-<NN>-<FF>`, uno de
  `.ai/project/COMMIT-SCOPES.md` o uno que la primera fila registra: el gate falla en el primer commit que lo usa.
- **Tests donde puedan ejecutarse.** Cada test va en la suite que puede ejecutarlo (`.ai/rules/tests.md`). Nunca
  expresiones regulares sobre el código fuente (`.ai/WORKFLOW.md §Obediencia arquitectónica`).
- **Criterios de éxito (§5).** Cada uno es un comando, y todos pueden cumplirse a la vez: no pidas «sin modificar el
  archivo» y «añadirle un caso» en la misma fase. Mídelos al escribirlos (§Antes de dar el plan por listo).
  **Ninguno depende de la CI del PR**: las casillas se marcan en el cierre, antes de que exista el PR
  (`.claude/skills/phase/cierre.md §Entrega`). Lo que mide un job de la CI (Lighthouse, p. ej.) se pide con la misma
  orden, ejecutada en la sesión; la CI lo confirma después, en el PR o en su pasada semanal sobre `main`.
- **Criterios con la orden más simple.** Para el §5, `test -f`, `grep -q` y `jq -e` antes que `node -e`; y las ediciones, con Edit/Write, nunca con `fs.writeFileSync` (los hooks `bin/hooks/guard-*.sh` bloquean la escritura por `fs` en archivos del kit o de «No tocar»).
- **Todo entregable que ningún gate ve tiene su propio criterio en §5.** `bin/verify.sh` comprueba lo que comprueba;
  lo que no cae ahí dentro —un traspaso a otro repo, una fila de un runbook, una tabla de un documento— no lo
  comprueba nadie si §5 no lo nombra con un comando. Una instrucción que está en el §3 de seis fases y en ningún §5
  se pierde cuatro veces de seis.
- **Contrato** de la fase igual al que dicen el epic-plan y `.ai/DOMAIN.md`. Con `CAMBIO AUTORIZADO`, el plan
  decide en qué orden se despliegan los dos repos y por qué: el orden equivocado puede abrir justo lo que la fase
  cierra. Es un entregable: su fila en `docs/runbooks/release.md §Pasos por fase`, con el otro repo en «Cuándo», y
  el `**Despliegue:**` del traspaso (`.claude/skills/phase/cierre.md §Traspaso al otro repo`).
- **Plan de commits (§9).** Cada entregable que cambia archivos se mapea a una fila; una fila puede cubrir varios
  entregables relacionados; los que no cambian archivos no llevan fila. **Cada archivo de «Crear» y «Modificar»**,
  también un documento del proyecto (`.ai/project/FEATURES.md`, `GLOSSARY.md`), cae en la fila que lo toca. Si
  ninguna es la suya, o va con la fila del entregable que lo causa (la fase dice «con la fila N») o es una fila
  propia: «al cierre» sólo vale para lo que el cierre ya escribe (`.claude/skills/phase/cierre.md §Cierre de
  fase`: el RESULTADO y la memoria). Una fase listó `FEATURES.md` en «Modificar» y ninguna de sus tres filas era su
  sitio: se improvisó un commit fuera del plan. **Excepción:** un entregable que ningún
  gate ve va en su fila propia; agrupado, no tiene dónde aterrizar y se pierde sin que falle nada. **Orden:** cada
  fila pasa `bash bin/verify.sh --fast` sola. Si la fase activa una regla de linter (o un gate) y arregla lo que ésta
  marca, la fila del arreglo va antes que la de la regla; al revés, la regla deja el árbol en rojo y la fila no puede
  commitearse. Si el arreglo sólo sale con la regla activa (un `--fix` automático), regla y arreglo van en la misma
  fila. Los commits de arranque y de cierre no van en §9
  (`.claude/skills/phase/SKILL.md §Commits durante la fase`).
- **Referencias** a clases, métodos o secciones, nunca a números de línea (`.ai/WORKFLOW.md §Documentación`).
- **Contexto que debes leer antes (§2).** Rutas concretas (lo que dejó la fase anterior ya lo trae el Paso A): los
  temas de `.ai/rules/` que toca la fase (el índice está en `.ai/RULES.md`) y las filas de
  `.ai/project/FEATURES.md` de las funcionalidades que toca; si crea una o le añade una carpeta, §4 lista ese
  archivo. Si la fase lee cabeceras, la IP o la identidad de quien llama, también `.ai/project/CONTRACT.md`: dice
  quién llama y por dónde (un proxy o un BFF cambian lo que llega). `.ai/RULES.md` y `.ai/WORKFLOW.md` se leen
  siempre; no los listes. El revisor lee lo mismo
  (`.claude/agents/reviewer.md`): un tema que no está aquí no lo revisa nadie.
- **Nombres.** Lo que crea la fase (carpetas, clases, tablas, rutas, claves de traducción, códigos de error) se
  nombra en inglés con los términos de `.ai/project/GLOSSARY.md` (`.ai/RULES.md §Lista negra`). Un término nuevo es
  una fila más, y §4 lista ese archivo; los textos para el usuario van en las traducciones, en el idioma de
  `.ai/project/CROSS-CUTTING.md §Idiomas`.
  Los comentarios y los nombres de un workflow o un script del proyecto también van en inglés; el runbook y el
  README, en el idioma de la documentación. No copies el idioma del `verify.yml` del kit: es del kit.
- **No tocar (§4).** Sólo exclusiones específicas de esta fase. Los mínimos del proyecto viven en
  `.ai/RULES.md §Alcance` y en `CLAUDE.md §Cosas que no se hacen`; no los repitas.
- **Restricciones (§6).** Sólo las de esta fase; las generales no se copian.
- **Decisiones ya tomadas (§7).** Cita cada una con su id de `.ai/DOMAIN.md` o su fecha y una línea de resumen, para
  que la ejecución no pregunte lo que ya está resuelto.
- **Preguntas abiertas (§8)** y **Revisión (§10)**: vacías al planificar, con el texto de la plantilla.
- **Topes numéricos.** Un criterio con un tope («≤ 130 líneas») dice contra qué se midió y si alcanza a lo que ya
  existía o sólo a lo nuevo. Otra fase que toque el archivo lo deja caducado, que no es lo mismo que incumplido.

### Fases redactadas por adelantado

Se puede redactar una fase antes de que cierre la anterior: sirve para planificar. Anota en su §2 o en su §8 qué
supuestos dependen de la fase anterior. El ejecutor la revalida en el Paso A (`.claude/skills/phase/SKILL.md §Paso A — Orientación`).

**Si una fase posterior amplía lo que construye una anterior de la misma épica** (le añade items a un menú, campos a un
diálogo), la anterior no afirma en un test la ausencia de eso: escribe lo que hay («el menú de un `admin` no tiene
items de rol»), no lo que falta («un `admin` no tiene menú»). Si no puede evitarlo, la posterior nombra ese caso en
su §4 como cambio autorizado. Sin eso, la fase que lo deshace a propósito para a preguntar en su Paso A, y el STOP &
ASK se repite en cada fase redactada a la vez.

## Antes de dar el plan por listo

**Cuida el contexto.** Cada llamada a una herramienta vuelve a leer todo el contexto: lo que entra entero en la
sesión se paga en cada turno. Lee por secciones: `sh bin/phase-context.sh <epica> <FF>` da el índice de `.ai/DOMAIN.md`
y una línea por fila de `.ai/BACKLOG.md`; de ahí, sólo las entradas que la fase cita (`--decision`) y las filas enteras
que la tocan (`grep`); de `FEATURES.md` y `GLOSSARY.md`, las filas de su área. Las búsquedas ruidosas (rutas, usos,
conteos, el código del repo hermano), al subagente `explorer`, con preguntas cerradas. Delega a un subagente, con un
encargo cerrado (qué medir y qué devolver: la salida de cada orden y su conclusión), las mediciones que escriben
archivos o levantan servicios. Las sondas de una misma copia van agrupadas en un solo script, no una orden por turno.

1. **Mide lo que el plan da por hecho**, que es de donde salen las preguntas del Paso A:
   - **Lo que la fase afirma que hace una orden o un config, contrastado con el código** antes de pedir que se
     documente: una orden «de dos pasos» o «que reutiliza el servidor» se lee en el `webServer`, el script o el config
     que la define. Se documenta lo que hace el código; si difiere de lo que el plan afirma, se corrige el plan.
   - **Cada criterio de §5, ejecutado contra el árbol de hoy,** tal como está escrito y en el shell de la persona
     (zsh en muchas máquinas). Una orden no usa nombres que un shell reserva (`status` y `path` en zsh, `pwd`, `0`…):
     `status=$?` revienta con «read-only variable», la orden copiada literal no se puede ejecutar y deja lo que
     creó a medias. Usa `rc`, o escríbela para `bash -c`. Lo que imprime ahora es lo que la fase tiene que
     mover: si ya da el resultado pedido, o imprime líneas que la fase no va a tocar, está mal escrito. Un `grep` se
     escribe contra la línea que se espera en **cada** archivo que busca. Y contra el **estado final previsto**: lo
     que la propia fase crea o cambia tiene que dar lo que el criterio espera, y ningún criterio contradice a otro.
     Uno que exigía que un `grep` sobre `tests/` no imprimiera nada y otro que pedía que esas funciones estuvieran
     en `tests/Support/` no se cumplían a la vez; se vio al ejecutar el primero en el cierre y hubo que parar. Un
     `grep` que cuenta definiciones no ancla el patrón al principio de la línea (`^function`) si el código nuevo puede
     ir precedido de `export`, `async` o `default`: un ayudante compartido se exporta, y el patrón anclado imprimía 0.
     Un criterio que cuenta los tests de un `--filter=<prefijo>` se ejecuta también con los archivos nuevos de la fase:
     si ésta crea un test cuyo nombre empieza igual (`UpdateTenantRequestTest` para `--filter=UpdateTenant`), el número
     sube (44 pasó a 48); o el filtro se nombra de modo que no lo recoja. Un criterio con «hoy N» se ejecuta en la
     rama base al planificar y se copia su salida real, no la que se supone. Un fallo intermitente se cierra con un test que falla en la base y
     pasa en la rama (`.claude/skills/plan-epic/SKILL.md §Épica`), no con N pasadas en verde.
     Cada «(hoy N)» se copia de una salida real. Una orden cuyo «hoy» no es un número ni un texto (una versión, un
     código de salida) lleva también su «hoy …» literal, para que escribirlo obligue a ejecutarla: un criterio
     `node -p 'require("eslint-config-next/package.json").version'` falló con `ERR_PACKAGE_PATH_NOT_EXPORTED` también
     en la base y nadie lo ejecutó al planificar. Un ancla que puede aparecer en el texto de
     otras fases (un número de fase: la fila de un BACKLOG que cita «fase 06/06» como referencia hacia delante) se
     ancla a `Origen:` o a un nombre propio de la fase; «imprime 1 (hoy 0)» ya daba 1 al empezar.
   - **Un archivo que la fase borra o mueve** se busca en `.ai/` (`grep -rnF '<ruta>' .ai/`): cada documento que lo
     cita entra en «Modificar» con la cita que cambia. Si no, `bin/check-docs.sh --strict` lo descubre al verificar y
     la fase para con STOP & ASK (un test borrado que `.ai/DOMAIN.md` citaba).
   - **Un test que la fase borra** se cuenta: sus casos, restados de los que la fase añade. Con neto negativo el conteo
     queda por debajo de `MIN_TESTS` y `bin/verify.sh` sale ROJO al cerrar (1709 frente a 1713 por borrar un archivo
     de 4 casos). La fase lista `.ai/project/verify.conf` en «Archivos» con la baja autorizada y el nuevo mínimo.
   - **Cada columna o campo que la fase lee o escribe** se localiza en el archivo de la fase anterior (o la migración)
     que la crea. Si no existe, entra en los «Archivos» de esta fase o se corrige la anterior: dar por hecha una
     columna que nadie creó abrió el mismo STOP & ASK en tres fases de una épica.
   - **Un criterio con `$` en el patrón usa `grep -F` y comillas simples** (`grep -cF '?User $actor' …`): entre comillas
     dobles hace falta `\$`, y según el `grep` del entorno (ugrep, p. ej.) un `?` o un `$` se interpretan y la orden
     imprime 0 aunque el código cumpla.
   - **Un criterio no lleva comillas invertidas dentro de la orden**, ni siquiera entre comillas simples: la
     herramienta las toma por una sustitución de órdenes y la deniega
     (`grep -cE '| `(resend|revoke)` |' …`). Se busca el término sin ellas, con `.` en su lugar o con `[|]`
     (`grep -cE "[|] .(resend|revoke). [|]" …`), y se contrasta con el `allow` de `.claude/settings.json` al
     planificar, como las demás órdenes. Una variable delante (`VAR=5 php artisan tinker`) necesita `bash -c "…"` o una
     orden que quepa en el `allow`.
   - **Un criterio que afirma algo del contenido de la salida de una orden** (que incluye ciertos casos, que imprime
     cierta línea) lleva la opción que la imprime, y se ejecuta una vez para ver que la salida lo muestra. El
     reporter por defecto de Vitest sólo imprime el total («Tests  29 passed (29)») y no nombra ningún caso:
     `--reporter=verbose` sí.
   - **Un entregable que cambia de dónde o cómo una función lee su entrada** (otra variable de entorno, otra validación,
     otro origen), **lo que devuelve** (un campo nuevo en un objeto que un test compara con `toEqual`) **o el entorno de
     los tests** (`test.env`, un archivo de preparación) se contrasta con los tests que ya tiene esa función (`grep` de
     su nombre en los tests): los que no definen lo nuevo, o comparan el resultado entero, fallarían, y un test no se
     modifica para que pase un cambio (`CLAUDE.md §Cosas que no se hacen`). El §2 nombra los que no pueden cambiar y
     el entregable se escribe para cumplirlos. Si no se puede (el campo nuevo es el entregable), un test que tendría
     que cambiar lo decide el Tech Lead (`.ai/WORKFLOW.md §Un test existente tendría que cambiar`): se le pregunta
     ahora, no en el Paso A; si acepta, el §7 cita qué test cambia y cómo, y el §4 lo lista en «Modificar». A estos
     efectos, una factoría de test **es** una función, y también un ayudante compartido de los E2E (`e2e/*.ts`): lo
     que cambia en él (la IP que presenta) lo ven todos los specs que lo llaman, y el cierre corre la suite entera y
     no puede tocar el que falla. Su `grep` en los demás specs los lista, y el §4 los nombra en «Archivos». De una
     factoría, lo que crea por defecto es lo que devuelve. Una fase que
     cambió lo que crea por defecto una factoría (`UserFactory` pasa a crear también el tenant personal del
     usuario) rompió los tests de fases anteriores que la usaban, sin que el `grep` de este punto se hiciera.
     Cuando la fase autoriza cambiar aserciones de tests existentes por un cambio de datos o de configuración (un
     permiso nuevo cambia las listas esperadas de `permissions`), qué aserciones cambian se mide **aplicando el
     cambio y corriendo esos tests**, no leyéndolos, y la salida va al §2: leerlos dejó tres aserciones del mismo tipo
     fuera de lo autorizado («sólo esas, ninguna otra»), que sólo salieron al correr los tests.
     Y los tests que **afirman el contenido completo** de una lista, una tabla o un orden que la fase amplía (`panelRoutes`
     listaba `["dashboard"]` y falla en cuanto el manifiesto gana `settings`) se buscan al planificar y el §4 los
     nombra como cambio autorizado, con su aserción nueva, en vez de «sólo casos nuevos»: la fase que pedía «sólo casos
     nuevos» costó una parada con pregunta al Tech Lead.
     Igual un selector por rol (`getByRole("link")`): si la fase añade un elemento de ese rol a una pantalla, un `grep`
     de ese selector en los tests existentes lista los que dejan de ser únicos, y el §4 los nombra en «Modificar»
     con el cambio de selector autorizado (una fase que prometía «no cambian» paró por un segundo enlace).
     Si la fase **alarga una lista cerrada** (un enum, un catálogo, `auditActions`), `tsc` y la suite se miden con el
     elemento ya añadido, no sólo con la copia del contrato, y se autoriza cada aserción que cuente esa lista
     (`toHaveLength(12)` en un test de otro archivo) con la fila del plan de commits en la que cambia: la fase que
     autorizó sólo el test de búsqueda paró con STOP & ASK por un segundo test que contaba las opciones del filtro.
   - **Un entregable que compone un componente compartido, o pasa un dato nuevo por `src/shared/`,** se contrasta con
     lo que ese código admite: las props del componente (¿tiene ranura para el contenido que el entregable le mete?) y
     el esquema o el tipo por el que cruza el dato (un `z.object` descarta en silencio la clave que no conoce). Una
     fase pedía un diálogo común con un campo dentro, sin ranura para contenido, y leer un campo del problem+json que
     el esquema compartido descartaba: dos preguntas en el Paso A que se veían leyendo las props y el esquema.
   - **Un entregable que cambia lo que muestra una página o un componente** comprueba que quien le pasa el dato (la
     página o el layout que lo llama) está en «Archivos» y cuenta en el tope. Una fase pedía que Perfil dijera «Sin
     verificar» o «Verificado» sin listar la única página que podía pasarle la fecha: paró con pregunta y el código
     acabó un archivo sobre el tope.
   - **Un entregable que acepta `null` con significado** (borrar o quitar una clave) nombra también qué hace la
     cadena vacía y lo pide en sus tests: el middleware del framework que la convierte en `null` la hace borrar
     también. El mismo no bloqueante de `/review` salió en dos fases seguidas por un `PATCH` sin caso para `""`.
   - **Un entregable que es un test que recorre estados** (un menú o un diálogo abierto, un error, una pantalla que
     pide sesión) mide también esos estados, no sólo las pantallas cerradas, y el §2 pone el resultado. Una pantalla
     que pide sesión se mide con un usuario registrado contra el otro repositorio, levantado como diga
     `.ai/rules/tests.md`. Se hace como la «comprobación que escribe archivos» (más abajo). Dos fases midieron sólo
     lo cerrado: el test pedía además el menú del tema abierto, y otro, que el panel (con sesión) pasara el mismo
     análisis. Fallaron en el Paso B (`aria-hidden-focus`, y `color-contrast` a 4,34:1) con una restricción que
     prohibía desactivar reglas y un arreglo fuera de los «Archivos»: cada una costó una pregunta al Tech Lead.
   - **Un valor concreto que la fase da a una variable que ya valida código de una fase anterior** (un `SITE_URL`
     en el E2E, Lighthouse y el README) se pasa por esa validación. La fase anterior probó sus propios valores, no
     el de ésta: una que exigía `https` rechazaba `http://localhost:3000` y dejó el E2E en rojo. Se ejecuta como la
     «comprobación que escribe archivos» (más abajo) y el §2 anota el resultado; si no se puede ejecutar, el §2 dice
     qué validación lee y a quién le toca el archivo si el valor no pasa.
   - **Cada documento que cita el §2 existe y cubre lo que la fase le atribuye**: un `grep` de la API, la sección o
     el término por el que lo cita. Si no lo cubre, la fase escribe lo que falta (y lo lista en sus «Archivos») o
     el §2 deja de citarlo.
   - **Los símbolos que la fase empieza a usar, o que dice cómo medir, contra la capa del proyecto y las notas
     vendorizadas:** `grep -rn "<símbolo>" .ai/project`, y lo mismo en las notas de librerías que traiga el stack
     (`docs/vendor/`, si existe). Una frase con «hoy», «aún no» o «todavía» que la fase deja falsa (`isRouteAllowed`
     «lo usará la protección de cada página con permiso (aún no hay ninguna)») entra en sus «Archivos». Y un riesgo
     que dice cómo medir algo se contrasta con la «Trampas» de la nota de esa herramienta: el plan afirmó que axe se
     mide «sobre la página entera con el diálogo abierto» y la nota decía que un diálogo modal oculta el resto; se
     reescribe antes de darlo por listo.
   - **Cada archivo de «Crear», con `ls`**: el que ya existe va a «Modificar», con lo que la fase le cambia.
   - **Cada término del negocio que nombran el objetivo y los entregables, y cada concepto nuevo del dominio que
     aparece sólo al nombrar un archivo o una clase del §4** (una Action, un Value Object), buscado en
     `.ai/project/GLOSSARY.md` (`grep -i`). El que no está es una fila nueva con su nombre en el código, y §4 lista
     el archivo (§Coherencia interna, «Nombres»): el revisor marca como bloqueante un término nuevo sin su fila. Una
     fase que introdujo `CurrentTenant` sólo en sus «Archivos» (el objetivo y los entregables no lo nombraban) no
     listó `GLOSSARY.md`, y la revisión lo señaló después.
   - **Una comprobación del §2 que escribe archivos** (un spec mínimo para probar un `webServer`, un prototipo) no es
     del Paso A, que es sin escribir código (`.claude/skills/phase/SKILL.md §Paso A — Orientación`). La haces tú
     ahora, fuera del repo, y el §2 anota lo que mediste; o es la primera fila del Plan de commits, con su criterio
     en el §5. Montar la copia (`mkdir`, `cp`, `rsync`, `du`) pide órdenes que el `allow` de `.claude/settings.json`
     no trae, y la herramienta las deniega: si es el caso, no la montes encadenando órdenes ni la ejecutes en el
     árbol con un cambio temporal; es la primera fila del Plan de commits, y el §2 lo dice para que las viñetas del
     Paso A también.
   - **Cada orden que piden el §3 y el §5, contra `.claude/settings.json`.** La que no encaja con su `allow` (la
     instalación de la dependencia que la fase autoriza, un build) se anota en el §2 con el permiso que hay que
     abrir, para que el Paso A la ponga en sus viñetas y la persona la abra antes de que empiece la
     ejecución, no a mitad (`.claude/skills/phase/SKILL.md §Paso A`). Una orden con una variable delante (`VAR=valor orden`) no
     encaja con un `allow` de la orden sola: si el entorno puede fijarse donde lo diga `.ai/rules/tests.md`, el §5 no
     la escribe así.
   - **Las filas `diferido` de `.ai/BACKLOG.md`, de todas las áreas, contra lo que la fase construye.** La que su
     fase cumple (ya hay un consumidor) deja de estar diferida: entra en la fase o se nombra en lo que ésta deja
     fuera a propósito.
   - **Una fase que cambia una invariante** (quién puede ser `owner`, cuántos hay) lista las Actions, los Requests y
     los tests que ya la escriben o la suponen (`grep` de su nombre en el código) y decide cuáles toca: el «No tocar»
     de una clase de la que depende el objetivo (`ChangeMemberRole`, que no debía escribir sobre un `owner` nuevo) sólo
     salió al leer el código en el Paso A, y costó una parada y ampliar el alcance. Y **cada fila abierta de
     `.ai/BACKLOG.md` cuyo `Destino` es la épica de la fase, o cuyo Hallazgo nombra la fase** («para la 07»), sale en
     un entregable o en «No tocar» con su motivo: una que la fase anterior dejó para ésta no estaba en ningún
     entregable.
   - **Un criterio con un presupuesto o un tope** (de rendimiento, de tamaño) se mide también en la rama base. Si ya
     lo roza, el §2 anota la medida y el margen, y la duda es del plan, no de la ejecución.
   - **Un criterio que busca dentro de `.ai/` excluye `.ai/PROTOCOL.md`, `.ai/archive/` y `.ai/epics/`**: narran lo
     que se quitó y por qué, así que contienen las cadenas que el criterio persigue.
   - **Un entregable que hace fallar una configuración inválida** dice si falla al arrancar la aplicación o al
     primer uso: con un binding perezoso (el contenedor de dependencias sólo lo construye cuando algo lo pide), no
     son lo mismo, y «al arrancar» sin más se lee como lo primero. Un entregable así, interpretado como «al primer
     uso», se declaró en «Decisiones tomadas durante la ejecución» porque el plan no decía cuál era.
   - **Un criterio sobre lo que hace un proceso** (arrancar, instalar, desplegar, fallar) se ejecuta, no se deduce
     leyendo el código del framework. Si no se puede ejecutar sin el cambio, el §2 lo dice para que el Paso A lo
     mida lo primero.
   - **Un entregable que depende del efecto de una librería en un entorno concreto** (un middleware del cliente HTTP
     durante el prerender, un plugin en el build) fija en el plan el **criterio observable** (la línea de log con la
     ruta, un contador a cero) y deja el mecanismo al ejecutor, o pide medirlo con un cambio mínimo antes de
     prescribirlo. Una fase prescribió registrar un middleware `onError` en el cliente; cualquier middleware hacía que
     la librería llamara a `Math.random()` en cada petición y Next lo registraba al prerenderizar (0 mensajes sin él,
     10 con él): hubo que cambiar de mecanismo y declarar la divergencia.
   - **Un mecanismo medido para unas operaciones se mide para todas las del entregable, o se deja para todas.** Si la
     fase fija el medido para `change` y `addons` y deja `trial` «al ejecutor», éste mide otra vez el mismo camino:
     lo ya medido no se le vuelve a encargar.
   - **Una fila que cambia algo de lo que se genera un archivo que un gate compara con el commiteado** (el contrato,
     unos tipos: un request, un resource, una ruta, una regla de autorización) incluye su regeneración en la misma
     fila: si no, `bash bin/verify.sh --fast` sale rojo tras ella. Y lo que el §2 afirma de ese archivo generado se
     mide ejecutando el generador con el cambio, no leyendo el código. Una fila que cambió un `authorize()` añadió un
     403 al OpenAPI generado, el plan sólo lo regeneraba en la fila siguiente, y el §2 afirmaba que no lo
     documentaría. Lo mismo con los archivos que **dejan de compilar** al regenerar un tipo del contrato (los fixtures
     tipados que lo usan): van en la fila que lo regenera, no en la siguiente. Regenerar `schema.d.ts` dio `TS2741` en
     cinco fixtures, y una fila sólo se commitea en verde.
   - **Lo que la fase sube como artefacto de una herramienta en la CI** (un informe, capturas, trazas) se mide
     ejecutándola con `CI=true`: muchas herramientas cambian de reporter o dejan de escribir archivos en la CI, y
     sin eso el paso de subida no encuentra nada. El §3 o el §6 dicen qué archivos produce allí y con qué opción,
     sobre todo si el archivo de configuración es de «No tocar».
   - **Un entregable que castea una columna de una tabla intermedia (pivote)** comprueba en la documentación del
     ORM si la relación admite castear esa columna directamente o necesita una clase auxiliar, y si la necesita,
     la lista en «Archivos». En Eloquent, `BelongsToMany` no tiene `withCasts`: un cast ahí exige una clase `Pivot`
     propia, y una fase que casteaba el `role` de un pivote sin preverla tuvo que parar y preguntar
     (`CLAUDE.md §Alcance`).
   - **Un criterio o una regla que depende del tiempo** (un cupo por minuto, una ventana, «otra vez enseguida», un id
     sacado de la hora) se contrasta con la **duración medida** de la orden que lo ejercita, no sólo con su sintaxis:
     si la orden dura menos que la ventana, la segunda pasada cae en la misma. Una fase fijó el id de la pasada de los
     E2E en el minuto de arranque y pidió relanzarlos «nada más acabar»: cada pasada dura unos 24 s, la segunda caía
     a menudo en el mismo minuto y repetía la IP, y costó una pregunta en el Paso A.
   - **Un criterio sobre el texto de una respuesta** (un error, un mensaje traducido) se mide con una petición real
     contra la aplicación, igual: muchos textos los pone el framework, a veces con datos de la petición (un 404 del
     router lleva la ruta), y no salen del código propio.
   - **Si la fase cambia la versión de una herramienta** (lenguaje, gestor de paquetes, runner), mide los artefactos
     del repo (lockfile, build) con esa versión.
   - **Si la fase cambia cómo se llega a un sistema** (despliegue, CI), mira desde dónde conecta cada paso en la
     versión fijada de cada acción. Una acción de terceros que recibe un secreto se fija por commit, y el
     entregable lo dice.
   - **Un entregable que es un trait, una interfaz o una clase sin ningún usuario en el código de producción** (su
     único usuario, por ahora, es un test o una fixture) comprueba si el análisis estático del stack lo acepta así:
     algunos lo marcan como código muerto. Si no, el §4 lista en «Modificar» el archivo de configuración que lo
     excluye. Un trait cuyo único usuario era un modelo de `tests/Fixtures` falló el gate de análisis estático
     (PHPStan: «Trait is used zero times and is not analysed»), y el arreglo (su archivo de configuración) no
     estaba en los «Archivos»: costó parar y preguntar (`CLAUDE.md §Alcance`).
   - **Un criterio que necesita algo que la fase no levanta** (un servicio, otro repo, un motor de base de datos
     concreto, unos datos) lo nombra, con el motor si importa, y el §2 dice quién lo provee: quien ejecuta no puede
     sustituirlo por otra prueba (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`). Quién lo provee es
     quien diga `.ai/rules/tests.md`, no otro: si es la persona, el §2 lo escribe como un bloque «para la persona»,
     con las órdenes listas para pegar. Si sólo lo puede comprobar la persona, es una casilla `[humano]` y la fase no
     es de código (§Tipos de tarea).
2. `sh bin/check-docs.sh --strict` en verde.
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
