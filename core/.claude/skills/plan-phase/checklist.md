# Checklist de verificación del plan (`/plan-phase`)

> Anexo de `.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`. Léelo **una sola vez** al terminar de
> redactar las fases (o delega los `grep` repetitivos a `explorer`) y aplica las viñetas que toquen a los entregables
> de la fase. No se carga al arrancar ni se relee por cada fase.

## 1. Medir lo que el plan da por hecho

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
