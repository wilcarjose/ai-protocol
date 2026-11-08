---
name: phase
description: Ejecuta una fase del plan de principio a fin, con cierre y memoria (sin argumentos, la activa)
argument-hint: "[epica numero-de-fase]"
disable-model-invocation: true
---

# /phase — ejecutar una fase

Argumentos: `$ARGUMENTS`. Sin argumentos, la fase activa de `.ai/STATE.md`. Con argumentos, `<epica>` (el slug de su
carpeta, `01-auth`) y `<FF>` (`01`, o `03b` si es una fase insertada): la activa o una en `ESPERA_EVIDENCIA`; si
no, dilo y para.
El archivo de la fase es `.ai/epics/<epica>/phase-<FF>.md`.

Una sesión por fase: rama → orientación → ejecución → verificación → cierre. Una fase sin cerrar no ha
terminado. El cierre vive en `.claude/skills/phase/cierre.md` y se lee al llegar al Paso C.

## Paso 0 — Qué fase y en qué rama

0. **Una sesión, una fase.** Si en esta conversación ya cerraste una fase (pasaste por el Paso C), no abras otra,
   antes de leer nada más: di «fusiona el PR, `/sync-main` y abre una sesión nueva» y para. **Excepción:** si la
   persona no puede abrir una (trabaja desde el teléfono) y pide expresamente seguir en esta, pídele que lance
   `/compact` (tú no puedes) y, con el PR fusionado y `/sync-main` hecho, abre la fase siguiente. No la ofrezcas tú.
   Si lanzó `/compact` y `/sync-main` por su cuenta antes de `/phase`, ya es esa petición: sigue, sin pedirle nada.
   Y dentro de una fase no programes que la sesión se reinicie (en Claude Code, `ScheduleWakeup` ni `CronCreate`):
   reinyectan un prompt, p. ej. `/phase`, en una sesión que ya terminó. El subagente del revisor avisa solo al
   terminar.
1. Lee `.ai/STATE.md`, ejecuta `sh bin/check-docs.sh --strict` y resuelve la fase (§Qué fase se ejecuta). Si el
   guardián falla, el puntero no es fiable: STOP & ASK (`.ai/WORKFLOW.md §Sin sentido lógico`).
2. Ponte en su rama (§Rama de la fase) y vuelve a leer `.ai/STATE.md`: manda el de esa rama. Si sale otra fase,
   dilo y para.

## Paso A — Orientación (sin escribir código)

Lectura en frío (`CLAUDE.md §Orden de lectura`), más `.ai/BACKLOG.md` y `.ai/DOMAIN.md §Decisiones pendientes`:
¿algo abierto afecta a esta fase? Sincroniza `.ai/STATE.md` (§Sincronización post-lectura).

**Revalida la fase**: pudo redactarse antes de que cerrara su predecesora. Contrasta cada supuesto (rutas, nombres,
comportamiento) con lo que dejó la anterior (`sh bin/handoff.sh <epica> <FF anterior>`) y con el código actual. Lo
mecánico lo corriges en el archivo de la fase (entra en el commit de arranque; en un criterio de éxito, qué cuenta
como mecánico lo dice `.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`); lo que requiera decisión va a
sus «Preguntas abiertas».

**Si un criterio necesita servicios que la fase no levanta**, comprueba ya su salud y su configuración efectiva,
sólo leyendo, con la orden que den `.ai/rules/tests.md` o el §2 de la fase. Si no están como la fase pide, dilo en
las viñetas y trae ya en ellas, listo para pegar, lo que toca a la persona o a una sesión del repo hermano: así va
en paralelo con la ejecución, no al llegar al criterio. **Si la comprobación sale con error, o la herramienta que pide
no existe en este entorno** (`docker: not found`, un servicio sin levantar), es un bloqueo previsto: va en las viñetas
con la orden y su salida, no se descubre al cierre.

**Si el cambio se va a ver** (una pantalla, un endpoint, la app) y `.ai/project/README.md §Staging` falta o está sin
rellenar, es un bloqueo previsto: **para y pide el dominio** a la persona antes de ejecutar, no al cierre
(`cierre.md §Cierre de fase`, «Ver en staging»).

**Una comprobación del §2 que escribe archivos** no se hace en el Paso A: es el primer paso del Paso B, con los
archivos reales de la fase. Si el Paso A necesita ya su resultado, pruébala en un directorio fuera del repo, **si las
órdenes permitidas dejan montarlo** (`mkdir`, `cp` o `rsync` suelen no estar en el `allow`). Si no, no la sustituyas
por una medición en el árbol con un cambio temporal: dilo en las viñetas, con la fila del Paso B que la hace primero
(`.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`).

**Si la fase necesita una orden que `.claude/settings.json` no permite** (instalar la dependencia que autoriza, un
build, cualquier otra del §3 o del §5), contrástalas con su `allow` y su `deny`, y lista en las viñetas las que no
caben, cada una con el permiso que hay que abrir. La herramienta la deniega aunque la persona la haya autorizado en
el chat, y cada denegación a mitad de la ejecución la para. Una orden encadenada tampoco encaja
(`.claude/skills/phase/cierre.md §Entrega`): **desde este paso cada orden va suelta**, sin `&&`, `;`, tuberías ni
heredocs, y los archivos se escriben con `Write`/`Edit` (§Paso B).
Este contraste vale si la sesión corre en `dontAsk` o `default`. Con los permisos omitidos
(`--dangerously-skip-permissions`) el `allow` no aplica y sólo cuenta el `deny`: no pares por una orden que el
`allow` no cubre si el `deny` no la prohíbe.
La comparación es por lectura y no prueba nada. Una orden con una variable delante (`VAR=valor orden`) no encaja con
un `allow` de la orden sola, salvo que la herramienta ignore esa variable, y la persona pudo abrir más permisos en su
configuración. Lo que dudes se lista como «puede pedir permiso», no como «no cabe», y no avises de que fallará.

Responde con tres viñetas de lo que vas a construir, los archivos que crearás y modificarás, lo que la fase da por
hecho y ya no es cierto, y las preguntas abiertas. **No esperes un visto bueno: da las viñetas y sigue por el Paso B
en el mismo turno.** Sólo **paras** si hay algo que la persona tiene que decidir o hacer antes, y lo dices en las
viñetas: una pregunta abierta o un supuesto roto que no es mecánico, una orden que no cabe en el `allow` (las que
«pueden pedir permiso» no paran) o un bloqueo previsto del entorno. Lo que está en `.ai/DOMAIN.md` ya está decidido;
lo que no determinan ni el código ni `DOMAIN.md` no se inventa: STOP & ASK (`.ai/WORKFLOW.md §STOP & ASK`), escrito
también en la fase. Una pregunta en el Paso A no cambia el estado. La persona lee las viñetas mientras ejecutas y
puede interrumpir.

## Paso B — Ejecución

1. `EN_CURSO` (§Estado de una fase) y commit de arranque.
2. **Una fila de «Plan de commits» a la vez**, con su commit en cuanto pasa `bash bin/verify.sh --fast`
   (§Commits durante la fase). Si un cambio te saca de los «Archivos» de la fase: `CLAUDE.md §Alcance`.
3. **Un CLI que genera o instala** (el de shadcn/ui, un `init`, un `create-…`) puede preguntar aunque lleve `-y`, y
   con la salida en una tubería se cuelga sin enseñar la pregunta. Se lanza primero con `--dry-run` si lo tiene, y
   siempre con la entrada cerrada (`< /dev/null`), para que la pregunta falle en vez de esperar, y con el tope de
   tiempo de la herramienta (en Claude Code, el `timeout` de la orden), no con `timeout` delante, que la saca de
   los permisos. Una pregunta que la fase no responde es STOP & ASK. **Eso es para los CLI que pueden preguntar.**
   Una orden que el `allow` de `.claude/settings.json` ya autoriza tal cual (en Next.js, `npm i --save-exact <paquete>@<versión>`)
   se lanza tal cual, sin redirección ni tubería: con ellas ya no encaja (`.claude/skills/phase/cierre.md §Entrega`).
4. **Órdenes sueltas y sin `sleep`** (`cierre.md §Entrega`). Los archivos se escriben con `Write` o `Edit`. Para esperar
   a un proceso largo (un servidor, un build) se lanza con `run_in_background` y se espera su aviso.
5. Si te bloqueas: STOP & ASK (§Estado de una fase dice cuándo pasa a `BLOQUEADA`).
6. Al terminar las filas, `bash bin/verify.sh` completo (§Verificación).

## Paso C — Cierre (siempre, también bloqueada o en rojo)

`.claude/skills/phase/cierre.md`, entero y en orden.

## Qué fase se ejecuta

| Estado de la fase activa | Qué haces |
|---|---|
| `LISTA_PARA_EJECUTAR` | Desde el Paso A. Si su «Depende de» no está `HECHA` en el mapa, dilo y para. |
| `EN_CURSO` | Otra sesión la dejó a medias. Si estás en la rama de la fase, **reanúdala** como una `BLOQUEADA`, sin preguntar, sobre lo commiteado y lo que está en el stage: con las filas ya commiteadas, las dos vías acaban en verificar, documentar y cerrar. Remite a `/close` sólo si la persona lo pide o si no estás en su rama. |
| `BLOQUEADA` o `VERIFICACION_ROJA` | Si el motivo es una pregunta suya sin respuesta en `.ai/DOMAIN.md`, muéstrala y para. Si no, **reanúdala**. |
| `ESPERA_EVIDENCIA` | Con argumentos: `.claude/skills/phase/cierre.md §Evidencia humana`. |
| `POSPUESTA` | Con argumentos, la persona la reactiva (§Estado de una fase). Sin ellos el puntero ya la saltó. |
| `HECHA` | El puntero no avanzó al cerrarla: STOP & ASK. |
| `—` | Nada listo: di qué épica sigue en el mapa y que hay que planificarla (`/plan-epic`). |

**Reanudar** (también una `EN_CURSO` en su rama, sin pasar por `/close`) es un Paso A abreviado: revalida la fase contra el código, di qué filas de «Plan de commits» ya tienen
commit en la rama y cuáles faltan, y sigue sin esperar, salvo por lo mismo que para el Paso A. Después, `EN_CURSO`
(y `Cerrada` a `—`), commit de reanudación, y sigues por la primera fila pendiente. En una `EN_CURSO` con árbol sucio, lo que está sin
commitear se revisa contra la fila que le corresponde antes de commitearlo, no se da por bueno.

## Rama de la fase

Cada fase se ejecuta en **`phase/<NN-slug>/<FF>`**, y se resuelve antes del Paso A, porque la revalidación lee el
código de esa rama.

- **Ya estás en ella:** sigue. **Existe y estás en otra:** pregunta si cambias.
- **Está sacada en otro worktree** (`git worktree list --porcelain`; cambiar a ella falla con «already used by
  worktree»): no la uses ni la fuerces. Crea `phase/<NN-slug>/<FF>-<sufijo>` (el sufijo, una palabra: `b`, `cloud`)
  desde `origin/<rama base>`, dilo en una línea y trabaja en ella; o pide que liberen la otra. La entrega empuja
  esa rama, con su nombre (`cierre.md §Entrega`): nunca empujándola con otro nombre, que el `deny` bloquea.
- **No existe:** primero **trae el remoto**, siempre: la fase anterior pudo fusionarse en GitHub. `git fetch`; la
  rama base es la de la épica (`.claude/skills/plan-epic/SKILL.md §Rama base de la épica`) o `main`, y se parte
  siempre de **`origin/<rama base>`**, que tras el fetch está al día y no exige cambiar de rama (en un worktree
  enlazado, la base suele estar sacada en otro y `git switch <base>` falla). Si la local tiene commits que el remoto
  no, STOP & ASK.
- **Después, sin preguntar si la rama base vale:** si `git show origin/<rama base>:.ai/STATE.md` apunta ya a esta fase,
  `git switch -c phase/<NN-slug>/<FF> origin/<rama base>` y dilo en una línea. Si no apunta (la fase anterior sigue sin
  fusionar), pregunta desde qué rama se crea, con la recomendada primero: **esperar al merge de la anterior**
  (`/sync-main --wait` y una sesión nueva), porque apilar la fase sobre una sin fusionar duplica commits o da
  conflictos al fusionar con squash; después, la de la fase anterior y la actual.
  **Sólo valen las ramas cuyo `.ai/STATE.md` apunta ya a esta fase.** Si no vale ninguna, dilo y para.

Para crear la rama o cambiar a ella, el árbol tiene que estar limpio. Se empuja al cerrar, con su PR
(`.claude/skills/phase/cierre.md §Entrega`). Los merges los decide el Tech Lead.

## Estado de una fase

`SIN_PLANIFICAR` · `LISTA_PARA_EJECUTAR` · `EN_CURSO` · `BLOQUEADA` · `VERIFICACION_ROJA` · `ESPERA_EVIDENCIA` ·
`POSPUESTA` · `HECHA`. Vive en la cabecera `> **Estado:**` de la fase y en su fila de `.ai/STATE.md §Mapa de fases`, que se
escriben siempre juntas.

- **Al iniciar:** `EN_CURSO` y la fecha en `Última actualización`. Con la primera fase de la épica, su epic-plan
  pasa de `SIN_EMPEZAR` a `EN_CURSO`.
- **Al bloquear** (desde `EN_CURSO`): `BLOQUEADA` sólo si la pregunta queda sin respuesta al terminar el turno;
  con la respuesta, vuelve a `EN_CURSO`. La que se responde en el acto (en Claude Code, `AskUserQuestion`) no cambia
  el estado: la pregunta y la respuesta van a las «Preguntas abiertas» de la fase.
- **Al cerrar:** `HECHA`, `ESPERA_EVIDENCIA` (sólo quedan casillas `[humano]` o `[entorno]`), `BLOQUEADA` o `VERIFICACION_ROJA`,
  con la fecha en `Cerrada`.
- **Al posponer** (la persona decide no hacerla todavía; sólo desde `LISTA_PARA_EJECUTAR`, que ya tiene archivo):
  `POSPUESTA`, la línea `> **Pospuesta:** AAAA-MM-DD — <motivo>` en la cabecera tras `Estado:`, su fila del mapa y
  `§Pospuestas`, el puntero a la siguiente fila pendiente y una línea en `§Últimos movimientos`, en un commit
  `chore(planning)`. Si una fase posterior de la épica la cita en «Depende de», dilo: su Paso A parará mientras siga
  pospuesta (`bin/check-docs.sh` lo avisa).
- **Al reactivar** (`/phase <epica> <FF>`, sólo si ninguna otra fase está `EN_CURSO`): `LISTA_PARA_EJECUTAR`, sin la
  línea `Pospuesta:` ni su entrada de `§Pospuestas`, y el puntero a la primera fila pendiente, que puede ser ella.
  Sigue por el Paso A, que la revalida como cualquier fase redactada por adelantado.
- **El puntero** (`Épica activa`, `Fase activa`, `Archivo de la fase`) es la **primera fila sin `HECHA`,
  `ESPERA_EVIDENCIA` ni `POSPUESTA` del mapa**, aunque sea de otra épica. Si está `SIN_PLANIFICAR`, las dos últimas quedan en `—`;
  sin filas pendientes, las tres.
- **La épica** pasa a `CERRADA` sólo por `.claude/skills/phase/cierre.md §Cierre de épica`.

Si el estado no coincide en los dos sitios, el guardián falla: no toques nada y pregunta. La recomendación por
defecto es que gane el archivo de la fase, que lleva el RESULTADO.

## Sincronización post-lectura

Antes de trabajar, y antes de responder algo que dependa del estado, regenera estas zonas de `.ai/STATE.md`. Es
idempotente, y el chequeo «contadores» de `bin/check-docs.sh` las recalcula igual. **Las escribe
`sh bin/close-phase.sh --sync`** (y el cierre, con su estado): no las cuadres a mano. Qué son:

- **`Decisiones abiertas: N (M bloquean la épica activa)`.** `N`, las filas `pendiente` de
  `.ai/DOMAIN.md §Decisiones pendientes`; `M`, las que en `Bloquea` citan la épica activa (`NN` o `NN/FF`).
- **`§Bloqueo activo`.** Esas `M`, una línea con su id cada una. Si no hay, `**Ninguno.**` y, sin fase activa, qué
  hay que planificar.
- **`Pendientes en otros repos: N (M condicionan el despliegue)` y su sección.** Las filas abiertas de
  `.ai/BACKLOG.md` cuya Área es un repo hermano; `M`, las que llevan `**Despliegue:**`.
- **`§Esperando evidencia`.** Las fases `ESPERA_EVIDENCIA`, con `NN-slug/FF` y lo que falta; si no hay,
  `**Ninguna.**`
- **`§Pospuestas`.** Las fases `POSPUESTA`, con `NN-slug/FF`, desde cuándo y por qué; si no hay, `**Ninguna.**`
  Un proyecto anterior a este estado no tiene la sección: se añade con la primera fase que se pospone.

## Commits durante la fase

La **única** regla sobre commits; los demás archivos la citan.

- **La IA commitea sola** mientras avanza: arrancar la fase cubre todos sus commits.
- **Mensajes:** Conventional Commits **en inglés**, con los ámbitos de `.ai/RULES.md §Ámbitos de commit`. La primera
  línea dice qué cambia; el porqué que no es obvio, en el cuerpo. Termina con la atribución que pida la herramienta.
- **Arranque**, `chore(phase-<NN>-<FF>): start`, con `EN_CURSO`, `STATE.md` y lo escrito en el Paso A.
  **Reanudación**, `chore(phase-<NN>-<FF>): resume`. **Cierre**, `chore(phase-<NN>-<FF>): close`
  (`.claude/skills/phase/cierre.md §Cierre de fase`), y `…: evidence` al completar la evidencia humana. Ninguno va
  en «Plan de commits».
- **Una fila, un commit**, en cuanto pasa `bash bin/verify.sh --fast`. **Atómico:** `git add` sólo con sus archivos;
  si se coló algo, `git reset --soft HEAD~1` y rehazlo.
- **Retoques** que necesita un entregable, y cada `fix(...)` tras un `verify` rojo: su propio commit, listado en el
  RESULTADO. Lo que es alcance nuevo no se commitea: STOP & ASK.
- **Pruebas en rojo** («falla si quito X»): sobre trabajo commiteado o en una copia fuera del repo. `git restore`
  sobre un archivo se lleva lo que no estaba commiteado.
- **Push**, sólo de la rama de la fase (`git push -u origin phase/<NN-slug>/<FF>`). **Nunca** a `main`, forzado
  ni borrando ramas; ni `git reset --hard`, ni reescribir commits que no sean de esta fase.
- **Fuera de una fase**, sólo si el Tech Lead lo pide: `chore(planning): …` o `chore(protocol): …`.

## Tope de la fase

Pasado un contexto de ~150k tokens o unas 150 llamadas a herramientas sin cerrar, para: cierra la fase `BLOQUEADA`
(§Estado de una fase) con lo que la siguiente sesión necesita en el RESULTADO (qué filas están hechas, qué falta y
dónde quedó) y sigue en una sesión nueva, que la reanuda como una `BLOQUEADA`. Una fase que lo supera dos veces es
demasiado grande: se divide (`/plan-phase`).

## Verificación

`bash bin/verify.sh` es el único árbitro: sus gates y su baseline los define el script, y no se repiten en ningún
documento. `--fast` es el de cada fila; **el cierre exige el completo**. Hay como mucho **3 intentos** de ponerlo
en verde, cada corrección en su commit; al tercero, la fase se cierra `VERIFICACION_ROJA` con los fallos en el
RESULTADO. Si se pone rojo por algo ajeno: `.ai/WORKFLOW.md §Cuando un gate se pone rojo por algo ajeno a la fase`.
Repetirlo es barato: un verde completo sella el código (`bin/verify-seal.sh`), y si después sólo cambian documentos
(la memoria del cierre, la fase, `.ai/STATE.md`), `bin/verify.sh` corre sólo `docs`, `protocolo` y `secretos`; con
cualquier otro cambio, o sin sello, corre todo. `--all` lo fuerza.
