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

Una sesión por fase: rama → orientación → ejecución → revisión y verificación → cierre. Una fase sin cerrar no ha
terminado.

## Paso 0 — Qué fase y en qué rama

0. **Una sesión, una fase.** Si en esta conversación ya cerraste una fase (pasaste por el Paso C), no abras otra,
   antes de leer nada más: di «fusiona el PR, `/sync-main` y abre una sesión nueva» y para. **Excepción:** si la
   persona no puede abrir una (trabaja desde el teléfono) y pide expresamente seguir en esta, pídele que lance
   `/compact` (tú no puedes) y, con el PR fusionado y `/sync-main` hecho, abre la fase siguiente. No la ofrezcas tú.
   Si lanzó `/compact` y `/sync-main` por su cuenta antes de `/phase`, ya es esa petición: sigue.
   Dentro de una fase no programes que la sesión se reinicie (`ScheduleWakeup`, `CronCreate`).
1. Lee `.ai/STATE.md`, ejecuta `sh bin/check-docs.sh --strict` y resuelve la fase (§Qué fase se ejecuta). Si el
   guardián falla, el puntero no es fiable: STOP & ASK (`.ai/WORKFLOW.md §Sin sentido lógico`).
2. Ponte en su rama (§Rama de la fase) y vuelve a leer `.ai/STATE.md`: manda el de esa rama. Si sale otra fase,
   dilo y para.

## Paso A — Orientación (sin escribir código)

Lectura en frío (`CLAUDE.md §Orden de lectura`), con `sh bin/phase-context.sh <epica> <FF>`: ¿algo abierto afecta
a esta fase? Sincroniza `.ai/STATE.md` (§Sincronización post-lectura). Con eso, lo que cita el §2 de la fase y los
archivos de su §4 basta para empezar: el resto (`.ai/DOMAIN.md` entero, el glosario, el repo hermano, el historial) se
lee cuando la escritura lo pide, no antes.

**Revalida la fase**: pudo redactarse antes de que cerrara su predecesora. Contrasta cada supuesto (rutas, nombres,
comportamiento) con lo que dejó la anterior (está en ese briefing) y con el código actual. Lo
mecánico lo corriges en el archivo de la fase (entra en el commit de arranque; qué cuenta como mecánico lo dice
`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`); lo que requiera decisión va a sus «Preguntas abiertas».
`sh bin/check-plan.sh` antes de empezar: un plan que ya no cuadra con el árbol se ve aquí, no al cierre.

**Bloqueos previstos**, que van en las viñetas y no se descubren al cierre:

- **Un criterio que necesita servicios que la fase no levanta:** comprueba ya su salud y su configuración, sólo
  leyendo, con la orden de `.ai/rules/tests.md` o del §2 de la fase. Si no están como la fase pide, o la herramienta no
  existe en este entorno (`docker: not found`), **antes de darlo por faltante** corre el `check` (y, si falla, el `up`)
  del script de servicios que nombra `.ai/rules/tests.md` y busca el binario en el `PATH` (`which <servicio>`): un
  servicio puede arrancar sin Docker. Sólo si eso también falla, pon en las viñetas la orden y su salida, y lo que
  toca a la persona o al repo hermano, listo para pegar.
- **Un cambio que se va a ver** (una pantalla, un endpoint, la app) con `.ai/project/README.md §Staging` sin
  rellenar: **para y pide el dominio** antes de ejecutar (`cierre.md §Cierre de fase`, «Ver en staging»).
- **Una comprobación del §2 que escribe archivos** es el primer paso del Paso B, con los archivos reales de la fase. Si
  el Paso A necesita ya su resultado, pruébala en un directorio fuera del repo, si las órdenes permitidas lo dejan
  montar (`mkdir`, `cp` suelen no estar en el `allow`); si no, dilo en las viñetas, con la fila del Paso B que la hace
  primero (`.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por listo`).
- **Una orden que `.claude/settings.json` no permite** (una instalación, un build, otra del §3 o del §5): contrástalas
  con su `allow` y su `deny` y lista las que no caben, cada una con el permiso que hay que abrir; la herramienta
  deniega aunque la persona lo haya autorizado en el chat, y cada denegación a mitad de la ejecución la para.
  **Desde este paso cada orden va suelta** (`cierre.md §Entrega`) y los archivos se escriben con `Write`/`Edit`.
  El contraste vale en `dontAsk` o `default`; con los permisos omitidos sólo cuenta el `deny`. Es por lectura y no
  prueba nada (una `VAR=valor orden` no encaja con un `allow` de la orden sola): lo que dudes se lista como «puede pedir
  permiso», no como «no cabe».
  **Las órdenes de instalación** (`npm i`, `composer require`…) pueden ser denegadas por el modo auto aunque estén en
  el `allow` y la fase las autorice: pídelas a la persona en las viñetas como `! <orden>`, antes de ejecutar, y para
  hasta que las haya lanzado.

Responde con tres viñetas de lo que vas a construir, los archivos que crearás y modificarás, lo que la fase da por
hecho y ya no es cierto, y las preguntas abiertas. **No esperes un visto bueno: da las viñetas y sigue por el Paso B
en el mismo turno.** Sólo **paras** si hay algo que la persona tiene que decidir o hacer antes, y lo dices en las
viñetas: una pregunta abierta o un supuesto roto que no es mecánico, una orden que no cabe en el `allow` (las que
«pueden pedir permiso» no paran) o un bloqueo previsto. Lo que está en `.ai/DOMAIN.md` ya está decidido; lo que no
determinan ni el código ni `DOMAIN.md` no se inventa: STOP & ASK (`.ai/WORKFLOW.md §STOP & ASK`), escrito también en
la fase. Una pregunta en el Paso A no cambia el estado.

## Paso B — Ejecución

1. `EN_CURSO` (§Estado de una fase) y commit de arranque.
2. **Una fila de «Plan de commits» a la vez**, con su commit en cuanto pasa `bash bin/verify.sh --fast`
   (§Commits durante la fase). Si un cambio te saca de los «Archivos» de la fase: `CLAUDE.md §Alcance`.
3. **Un CLI que genera o instala** (shadcn/ui, un `init`, un `create-…`) puede preguntar aunque lleve `-y` y colgarse
   en una tubería: lánzalo con `--dry-run` si lo tiene, con `< /dev/null` y con el `timeout` de la herramienta, no
   con `timeout` delante (lo saca de los permisos). Una pregunta que la fase no responde es STOP & ASK. Una orden que
   el `allow` autoriza tal cual (en Next.js, `npm i --save-exact <paquete>@<versión>`) va sin redirección ni tubería.
4. **Sin `sleep`** (y órdenes sueltas, `cierre.md §Entrega`): para esperar a un proceso largo, `run_in_background`
   y su aviso.
5. Si te bloqueas: STOP & ASK (§Estado de una fase dice cuándo pasa a `BLOQUEADA`).
6. Al terminar las filas, con el último `--fast` y los tests de sus «Criterios de éxito» en verde: `/review` y
   después **un solo** `bash bin/verify.sh` completo (§Verificación). Su salida es la evidencia del cierre: el Paso C
   no lo relanza.

## Paso C — Cierre (siempre, también bloqueada o en rojo)

`.claude/skills/phase/cierre.md`, entero y en orden.

## Qué fase se ejecuta

| Estado de la fase activa | Qué haces |
|---|---|
| `LISTA_PARA_EJECUTAR` | Desde el Paso A. Si su «Depende de» no está `HECHA` en el mapa, dilo y para. |
| `EN_CURSO` | Otra sesión la dejó a medias. Si estás en la rama de la fase, **reanúdala** como una `BLOQUEADA`, sin preguntar. Remite a `/close` sólo si la persona lo pide o si no estás en su rama. |
| `BLOQUEADA` o `VERIFICACION_ROJA` | Si el motivo es una pregunta suya sin respuesta en `.ai/DOMAIN.md`, muéstrala y para. Si no, **reanúdala**. |
| `ESPERA_EVIDENCIA` | Con argumentos: `.claude/skills/phase/cierre.md §Evidencia humana`. |
| `POSPUESTA` | Con argumentos, la persona la reactiva (§Estado de una fase). Sin ellos el puntero ya la saltó. |
| `HECHA` | El puntero no avanzó al cerrarla: STOP & ASK. |
| `—` | Nada listo: di qué épica sigue en el mapa y que hay que planificarla (`/plan-epic`). |

**Reanudar** es un Paso A abreviado: revalida la fase contra el código, di qué filas de «Plan de commits» ya tienen
commit en la rama y cuáles faltan, y sigue sin esperar salvo por lo mismo que para el Paso A. Después, `EN_CURSO` (y
`Cerrada` a `—`), commit de reanudación y la primera fila pendiente. Lo que está sin commitear en un árbol sucio se
revisa contra su fila antes de commitearlo.

## Rama de la fase

Cada fase se ejecuta en **`phase/<NN-slug>/<FF>`**, y se resuelve antes del Paso A, porque la revalidación lee el
código de esa rama.

- **Ya estás en ella:** sigue. **Existe y estás en otra:** pregunta si cambias.
- **El Tech Lead manda ejecutarla en una rama que ya tiene PR** (el upgrade del kit): te quedas en ella. El arranque
  no crea rama, y la entrega empuja a esa rama y firma sin tocar el cuerpo del PR (`cierre.md §Entrega`).
- **Está sacada en otro worktree** (`git worktree list --porcelain`): no la uses ni la fuerces. Crea
  `phase/<NN-slug>/<FF>-<sufijo>` (una palabra: `b`, `cloud`) desde `origin/<rama base>`, dilo en una línea y trabaja
  en ella; o pide que liberen la otra. La entrega la empuja con su nombre (`cierre.md §Entrega`).
- **No existe:** primero **trae el remoto** (`git fetch`): la fase anterior pudo fusionarse en GitHub. La rama base es
  la de la épica (`.claude/skills/plan-epic/SKILL.md §Rama base de la épica`) o `main`, y se parte siempre de
  **`origin/<rama base>`**, que no exige cambiar de rama. Si la local tiene commits que el remoto no, STOP & ASK.
- **Después, sin preguntar si la rama base vale:** si `git show origin/<rama base>:.ai/STATE.md` apunta ya a esta fase,
  `git switch -c phase/<NN-slug>/<FF> origin/<rama base>` y dilo en una línea. Si no apunta (la fase anterior sigue sin
  fusionar), pregunta desde qué rama se crea, con la recomendada primero: **esperar al merge de la anterior**
  (`/sync-main --wait` y una sesión nueva), porque apilar sobre una sin fusionar duplica commits o da conflictos con
  squash; después, la de la fase anterior y la actual. **Sólo valen las ramas cuyo `.ai/STATE.md` apunta ya a esta
  fase.** Si no vale ninguna, dilo y para.

Para crear la rama o cambiar a ella, el árbol tiene que estar limpio. Se empuja al cerrar, con su PR
(`cierre.md §Entrega`). Los merges los decide el Tech Lead.

## Estado de una fase

`SIN_PLANIFICAR` · `LISTA_PARA_EJECUTAR` · `EN_CURSO` · `BLOQUEADA` · `VERIFICACION_ROJA` · `ESPERA_EVIDENCIA` ·
`POSPUESTA` · `HECHA`. Vive en la cabecera `> **Estado:**` de la fase y en su fila de `.ai/STATE.md §Mapa de fases`, que se
escriben siempre juntas.

- **Al iniciar:** `EN_CURSO` y la fecha en `Última actualización`. Con la primera fase de la épica, su epic-plan
  pasa de `SIN_EMPEZAR` a `EN_CURSO`.
- **Al bloquear** (desde `EN_CURSO`): `BLOQUEADA` sólo si la pregunta queda sin respuesta al terminar el turno;
  con la respuesta, vuelve a `EN_CURSO`. La que se responde en el acto (`AskUserQuestion`) no cambia el estado: la
  pregunta y la respuesta van a las «Preguntas abiertas» de la fase.
- **Al cerrar:** `HECHA`, `ESPERA_EVIDENCIA` (sólo quedan casillas `[humano]` o `[entorno]`), `BLOQUEADA` o
  `VERIFICACION_ROJA`, con la fecha en `Cerrada`.
- **Al posponer** (sólo desde `LISTA_PARA_EJECUTAR`, si la persona decide no hacerla todavía): `POSPUESTA`, la línea
  `> **Pospuesta:** AAAA-MM-DD — <motivo>` tras `Estado:`, su fila del mapa y `§Pospuestas`, el puntero a la siguiente
  pendiente y una línea en `§Últimos movimientos`, en un commit `chore(planning)`. Si una fase posterior la cita en
  «Depende de», dilo: su Paso A parará mientras siga pospuesta.
- **Al reactivar** (`/phase <epica> <FF>`, si ninguna otra está `EN_CURSO`): `LISTA_PARA_EJECUTAR`, sin la línea
  `Pospuesta:` ni su entrada, y el puntero a la primera pendiente. Sigue por el Paso A.
- **El puntero** (`Épica activa`, `Fase activa`, `Archivo de la fase`) es la **primera fila sin `HECHA`,
  `ESPERA_EVIDENCIA` ni `POSPUESTA` del mapa**, aunque sea de otra épica. Si está `SIN_PLANIFICAR`, las dos últimas quedan en `—`;
  sin filas pendientes, las tres.
- **La épica** pasa a `CERRADA` sólo por `.claude/skills/phase/cierre.md §Cierre de épica`.

Si el estado no coincide en los dos sitios, el guardián falla: no toques nada y pregunta. Por defecto gana el archivo
de la fase, que lleva el RESULTADO.

## Sincronización post-lectura

Antes de trabajar, y antes de responder algo que dependa del estado, regenera estas zonas de `.ai/STATE.md`.
**Las escribe `sh bin/close-phase.sh --sync`** (y el cierre, con su estado): no las cuadres a mano.

- **`Decisiones abiertas: N (M bloquean la épica activa)`.** `N`, las filas `pendiente` de
  `.ai/DOMAIN.md §Decisiones pendientes`; `M`, las que en `Bloquea` citan la épica activa (`NN` o `NN/FF`).
- **`§Bloqueo activo`.** Esas `M`, una línea con su id cada una. Si no hay, `**Ninguno.**` y, sin fase activa, qué
  hay que planificar.
- **`Pendientes en otros repos: N (M condicionan el despliegue)` y su sección.** Las filas abiertas de
  `.ai/BACKLOG.md` cuya Área es un repo hermano; `M`, las que llevan `**Despliegue:**`.
- **`§Esperando evidencia`.** Las fases `ESPERA_EVIDENCIA`, con `NN-slug/FF` y lo que falta; si no hay,
  `**Ninguna.**`
- **`§Pospuestas`.** Las fases `POSPUESTA`, con `NN-slug/FF`, desde cuándo y por qué; si no hay, `**Ninguna.**`
  Un proyecto anterior no tiene la sección: se añade con la primera fase que se pospone.

## Commits durante la fase

La **única** regla sobre commits; los demás archivos la citan.

- **La IA commitea sola** mientras avanza: arrancar la fase cubre todos sus commits.
- **Mensajes:** Conventional Commits **en inglés**, con los ámbitos de `.ai/RULES.md §Ámbitos de commit`. La primera
  línea dice qué cambia; el porqué que no es obvio, en el cuerpo. Termina con la atribución que pida la herramienta.
  Un ámbito sin registrar lo rechaza el gate `protocolo` con el commit ya hecho, y rehacerlo pide reescribir lo
  empujado: compruébalo antes del primer commit que lo usa (`.ai/project/COMMIT-SCOPES.md`); si ninguno encaja, STOP &
  ASK.
- **Arranque**, `chore(phase-<NN>-<FF>): start`, con `EN_CURSO`, `STATE.md` y lo escrito en el Paso A.
  **Reanudación**, `chore(phase-<NN>-<FF>): resume`. **Cierre**, `chore(phase-<NN>-<FF>): close`
  (`.claude/skills/phase/cierre.md §Cierre de fase`), y `…: evidence` al completar la evidencia humana. Ninguno va
  en «Plan de commits».
- **Una fila, un commit**, en cuanto pasa `bash bin/verify.sh --fast`. **Atómico:** `git add` sólo con sus archivos;
  si se coló algo, `git reset --soft HEAD~1` y rehazlo.
- **Retoques** que necesita un entregable, y cada `fix(...)` tras un `verify` rojo: su propio commit, listado en el
  RESULTADO. Lo que es alcance nuevo no se commitea: STOP & ASK.
- **Pruebas en rojo** («falla si quito X»): sobre trabajo commiteado o en una copia fuera del repo (`git restore` se
  lleva lo no commiteado).
- **Push**, sólo de la rama de la fase (`git push -u origin phase/<NN-slug>/<FF>`). **Nunca** a `main`, forzado
  ni borrando ramas; ni `git reset --hard`, ni reescribir commits que no sean de esta fase.
- **Fuera de una fase**, sólo si el Tech Lead lo pide: `chore(planning): …` o `chore(protocol): …` (también la revisión de una épica: `chore(planning): review epic <NN>`;
  `epic-<NN>` no es un ámbito, salvo en `/run-epic`).

## Tope de la fase

`bin/hooks/budget-tracker.sh` cuenta las llamadas (150; 80 si es `ligero`) y el contexto (185k tokens), y avisa al 75 % y al tope (se afinan en `.ai/project/verify.conf`: `BUDGET_MAX_TOOLS`, `BUDGET_MAX_TOOLS_LIGHT`, `BUDGET_MAX_CONTEXT`).
Al tope, cierra `BLOQUEADA` (qué filas están hechas, qué falta y dónde quedó) y sigue en sesión nueva; dos veces → `/plan-phase`.
Salvo si llega con todas las filas commiteadas y el `bash bin/verify.sh` completo en verde: sólo quedan los pasos de
`cierre.md`, que se terminan en esta sesión, y el RESULTADO lo dice.

## Verificación

`bash bin/verify.sh` es el único árbitro, con sus gates y su baseline. `--fast` es el de cada fila; **el cierre exige
el completo**. Hay como mucho **3 intentos** de ponerlo en verde; al tercero, la fase se cierra `VERIFICACION_ROJA`
con los fallos en el RESULTADO. Si se pone rojo por algo ajeno:
`.ai/WORKFLOW.md §Cuando un gate se pone rojo por algo ajeno a la fase`. En rojo, cada gate imprime la ruta de su log
entero: no lo relances para verlo. Un verde completo sella el código y sus métricas (`bin/verify-seal.sh`): si
después sólo cambian documentos o la baseline mejora dentro de lo sellado, corre sólo `docs`, `protocolo` y
`secretos`.
