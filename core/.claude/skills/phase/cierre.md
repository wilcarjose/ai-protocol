# Cierre de una fase

> Lo lee `/phase` en su Paso C y `/close` al documentar una fase interrumpida. Se hace siempre, también si la fase
> quedó bloqueada o en rojo. Una fase ligera sigue §Cierre ligero.

## Cierre de fase

1. **Revisión**, si la fase va a quedar `HECHA` o `ESPERA_EVIDENCIA`: `/review` (sin skills,
   `.claude/skills/review/SKILL.md`; reducida si la fase es ligera, de operación o de validación externa), y ningún
   bloqueante sin marcar. Va antes de escribir nada, justo después del `bash bin/verify.sh` completo del Paso B:
   revisa el diff, no el RESULTADO. Sus arreglos cuentan entre los intentos de
   `.claude/skills/phase/SKILL.md §Verificación`. En `BLOQUEADA` o `VERIFICACION_ROJA` no hace falta.
2. **RESULTADO** del archivo de la fase, sin borrar encabezados. Lo más importante es «Lo que la siguiente fase
   necesita saber»: la próxima sesión empieza sin memoria y sólo leerá eso (`bin/handoff.sh` lo imprime). Nombra ahí
   los casos que fijan un estado provisional, los que la fase siguiente de la épica va a deshacer a propósito. El
   estado de la fase y del mapa no cambia todavía: va en el paso 12, cuando el RESULTADO, las casillas y la memoria
   ya están escritos, porque el guardián rechaza una `HECHA` sin ellos.
   **«Ver en staging»**: si el cambio se ve (una pantalla, un endpoint, la app), la **URL completa** de la pantalla
   donde se ve (dominio de `.ai/project/README.md §Staging` + ruta, `https://…`, no una descripción) y los pasos para llegar y los datos que hacen falta como pasos manuales («regístrate, crea
   un anuncio con foto»: staging no tiene semilla); para la app móvil, cómo abrirla (build de preview, Expo Go o
   export web) o que no hay forma. Valen después del merge, que es cuando se despliega staging: no afirmes que el
   despliegue haya salido. **No añadas casilla `[humano]`** en una fase de código: `bin/check-docs.sh` la rechaza (la evidencia humana es de
   operación o validación externa) y la comprobación queda en esta sección y en el PR. Una fase de operación o de
   validación externa sí puede llevar la casilla («abrir <URL> tras el merge y ver <qué>»).
   Si no hay dominio declarado en §Staging, es un bloqueo del Paso A, no del cierre. Si el cambio no se ve, «—». Vuelve a la sección «Ver en staging» del cuerpo del PR (paso 15).
3. **Criterios de éxito**: cada casilla se ejecuta tal como está escrita y se marca con su salida en «Verificación»
   (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`). Una salida de más de **40 líneas** va entera a
   `.ai/epics/<NN-slug>/evidence/<FF>-<nombre>.txt`, y «Verificación» enlaza esa ruta entre comillas invertidas,
   con el código de salida y las líneas que deciden. **La de `bash bin/verify.sh` va siempre a su archivo**
   (`<FF>-verify.txt`), sin contar líneas: «`✅ VERDE`, con `tests: 233`» resume en una línea lo que hay que revisar.
   `bin/check-docs.sh` comprueba que cada evidencia enlazada existe y que una fase `HECHA` cuya «Verificación» marca
   `bin/verify.sh` enlaza una (las cerradas desde el 2026-10-23). Una casilla `[humano]` o `[entorno]` no la marca la IA: la evidencia la aporta la
   persona (§Evidencia humana).
4. Decisiones de negocio nuevas a `.ai/DOMAIN.md §Decisiones tomadas`, con fecha y fase.
5. Hallazgos fuera de alcance a `.ai/BACKLOG.md`, sin arreglarlos (`CLAUDE.md §Alcance`). **Lo que el RESULTADO deja
   para más adelante** (una comprobación, una extracción, un arreglo que espera a una condición: «para la siguiente
   ronda», «si aparece un cuarto») lleva también su fila `diferido — <condición observable>`, y el RESULTADO la cita
   por su número: lo que sólo está en su prosa no llega a nadie.
6. **Fricciones del protocolo**: lo anotado en «Qué mejorarías del protocolo» pasa a filas de `.ai/PROTOCOL.md`
   (§Fricciones del protocolo).
7. **Memoria archivada** (§Archivo de la memoria), también las filas del BACKLOG `planificado` para esta fase.
8. **Si la fase añade algo que hacer en producción al desplegarla** (una migración, un comando, una variable de
   entorno o de configuración, un cambio de cron o de colas, una restricción de orden), una fila por paso en
   `docs/runbooks/release.md §Pasos por fase`. Es lo que evita olvidarlo en un despliegue meses después.
   **Si cambia `.env.example`** (un valor o una variable nueva), «Entorno local» del RESULTADO dice, una línea por
   variable, qué cambia la persona en su `.env`, que se copió antes y no cambia solo (o `ninguno — <motivo>`).
   `bin/check-docs.sh` no deja cerrar `HECHA` una fase con `.env.example` en «Archivos tocados realmente» sin esa
   nota.
9. **Si la fase deja algo para otro repo**, su traspaso (§Traspaso al otro repo).
10. **Si la fase mejoró la baseline** (más tests, menos deuda), el número en `.ai/project/verify.conf`. Nunca en la
    dirección mala. Es un cambio que endurece el gate, no que lo salta: si la herramienta lo deniega (el modo auto
    de Claude Code puede tomarlo por saltarse la CI), no lo rodees; pide a la persona que escriba la línea exacta
    (`MIN_TESTS=48`) y sigue.
11. **Zonas derivadas** de `.ai/STATE.md` (`.claude/skills/phase/SKILL.md §Sincronización post-lectura`),
    regeneradas en cuanto la memoria está escrita (pasos 4 a 9) y antes de cualquier otro `bash bin/verify.sh`: su
    `bin/check-docs.sh` falla si no cuadran con `.ai/DOMAIN.md` y `.ai/BACKLOG.md`.
12. **Estado final** en la fase y en el mapa, con la fecha en `Cerrada`, y el puntero de `.ai/STATE.md`
    (`.claude/skills/phase/SKILL.md §Estado de una fase`), después del último `bash bin/verify.sh`: es lo que la
    siguiente sesión ejecutará sin preguntar. `ESPERA_EVIDENCIA` si sólo quedan casillas `[humano]` o `[entorno]` abiertas. Añade
    el cierre, en una línea, arriba de `§Últimos movimientos`.
13. **Si la fase queda `HECHA` y era la última sin `HECHA` de su épica**, §Cierre de épica.
14. **Enviar las fricciones**, siempre y sin preguntar: `sh bin/protocol-feedback.sh` (§Fricciones del protocolo), y
    después `sh bin/check-docs.sh --strict` en verde.
15. **El cuerpo del PR** en `.ai/epics/<NN-slug>/evidence/<FF>-pr.md` (§Entrega), con los issues del paso 14 en su
    sección «Protocolo», y commit `chore(phase-<NN>-<FF>): close` con él, el RESULTADO, la evidencia, la revisión,
    la memoria, `.ai/PROTOCOL.md` y, si cambiaron, el manifiesto de despliegue, el epic-plan y la baseline de
    `.ai/project/verify.conf`. `git status` limpio.
16. §Entrega.
17. §Reporte final.

## Cierre ligero

Una fase con `> **Modo:** ligero` hace los pasos 1 a 3, el 7, el 11, el 12 y del 14 al 17 de §Cierre de fase; los
demás, sólo si tienen algo que escribir (una decisión, un hallazgo, una fricción, un paso de despliegue, un traspaso). Los
encabezados del RESULTADO se quedan, y los que no aplican dicen «—».

## Evidencia humana

Una fase de operación o de validación externa cierra en `ESPERA_EVIDENCIA` cuando todo está hecho salvo sus casillas
`[humano]`: entregables commiteados, `bin/verify.sh` en verde, las demás casillas marcadas y la revisión sin
bloqueantes. El puntero la salta (`.claude/skills/phase/SKILL.md §Estado de una fase`) y
`.ai/STATE.md §Esperando evidencia` la nombra con lo que falta. Cuando la persona aporta la evidencia,
`/phase <epica> <FF>`:

1. En la rama de la fase si su PR sigue abierto. Si ya se integró, en una rama nueva,
   `phase/<NN-slug>/<FF>-evidence`, creada desde la base donde se integró (tras `git fetch`), con su propio PR.
2. Cada evidencia va a «Verificación», o a su archivo de `evidence/`, con quién la aportó y cuándo, y su casilla se
   marca. Si no muestra lo que la casilla pide, dilo y para: la fase sigue esperando.
3. Con todas marcadas, `HECHA` en la fase y en el mapa, con la fecha de hoy en `Cerrada`; fuera de
   `§Esperando evidencia`, una línea en `§Últimos movimientos` y, si era la última sin `HECHA` de su épica,
   §Cierre de épica.
4. `sh bin/check-docs.sh --strict` en verde, commit `chore(phase-<NN>-<FF>): evidence`, §Entrega y §Reporte final.

**Una casilla `[entorno]`** es un criterio que se puede ejecutar tal como está escrito, pero no en el entorno donde corre
la fase: una herramienta que ese entorno no tiene (Docker en un VPS), un servicio al que no llega. Vale en una fase de
cualquier tipo, también de código, y **no la pone la IA**: la pone la persona, cuando el Paso A (o el cierre) descubre
el bloqueo y le pregunta (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`); el criterio no cambia, sólo su
tipo de casilla. La fase hace todo lo demás, cierra `ESPERA_EVIDENCIA` y se completa como arriba: la persona (o una
sesión en un entorno que sí lo tiene) ejecuta el criterio tal como está escrito y pega su salida. Una casilla `[humano]`
sigue siendo sólo de operación y de validación externa.

## Archivo de la memoria

La memoria activa sólo guarda lo vigente. Lo cerrado pasa entero, sin reescribirlo, a `.ai/archive/` (lo más reciente
arriba), en el cierre de la fase que lo cierra. **Lo mueve `sh bin/archive-memory.sh`, no la IA**: lánzalo antes del
guardián (idempotente; sin nada que mover, no toca nada). Mueve:

- `.ai/BACKLOG.md`: las filas `cerrado — …` y `descartado — …`. Sus `#` no se reutilizan. Una fila `planificado — NN/FF`
  que cita la fase que estás dejando `HECHA` la cierras tú a mano (`cerrado — NN/FF`, con su «Cerrado por»): el script
  la archiva en el mismo commit, aunque la hiciera una fase anterior de la épica.
- `.ai/DOMAIN.md`: las entradas de §Decisiones tomadas con `**Reemplazada por:**`, las filas `respondida` de
  §Decisiones pendientes y, al cerrarse una épica, sus decisiones (por «fase NN/FF» o «épica NN» en el título): en
  DOMAIN.md queda una línea de §Decisiones archivadas (índice) y el texto entero en `.ai/archive/DOMAIN.md`. Los ids
  se pueden seguir citando: el guardián los busca también en el archivo. El contrato con el repo hermano vive en
  `.ai/project/CONTRACT.md`.
- `.ai/STATE.md §Mapa de fases`: una épica `CERRADA` queda en una fila (`| épica | 01 02 03 | CERRADA | fecha |`); sus
  filas por fase van a `.ai/archive/STATE.md`.
- `.ai/PROTOCOL.md`: las filas `aplicada — …` y `descartada — …` (a mano; `bin/protocol-upgrade.sh` archiva las que
  resuelve).
- `.ai/STATE.md §Últimos movimientos`: como mucho **10 líneas**; las más viejas se borran, porque el detalle vive en
  el RESULTADO de cada fase.

El chequeo «memoria» de `bin/check-docs.sh` falla si queda algo por archivar o si una línea del índice no tiene su
texto en el archivo.

## Cierre de épica

Lo hace quien deja en `HECHA` la última fase de la épica que no lo estaba, en su mismo commit: al cerrarla o al
completar su evidencia (§Evidencia humana). Mientras una fase de la épica no esté `HECHA`, no hay cierre de épica:
sigue `EN_CURSO`. Una fase `POSPUESTA` cuenta como no hecha: la épica no se cierra hasta que se reactive y se haga, o
la persona la saque de la épica (es planificar).

1. **Comprueba cada casilla del «Criterio de cierre»** del epic-plan igual que las de una fase, con su salida en
   «Verificación» del RESULTADO de esta última fase.
2. **Marca las que se cumplen.** No reescribas un criterio para que se cumpla: cambiarlo es planificar.
3. **Si se cumplen todas**, el epic-plan pasa a `Estado: CERRADA`, `§Últimos movimientos` lo dice en una línea y
   `sh bin/archive-memory.sh` archiva sus decisiones y colapsa su fila del mapa (§Archivo de la memoria). Si
   la épica declaró rama base, di en el reporte que `epic/<NN-slug>` está lista para `main`, y que la persona puede
   lanzar `/review-epic` en una sesión nueva.
4. **Si alguna no se cumple**, la épica sigue `EN_CURSO` con esa casilla sin marcar: STOP & ASK con cada criterio
   que falla y su salida (una fase nueva, corregir el criterio o aceptar el cierre). La fase se cierra `HECHA`
   igualmente: sus entregables están hechos.

`bin/check-docs.sh` falla si el estado de una épica no cuadra con su mapa o si `Épica activa` es una `CERRADA`
mientras queda otra abierta.

## Traspaso al otro repo

Una fase **traspasa** cuando cambia algo que un repo hermano consume (el contrato HTTP, un campo, un status, un
mensaje) o necesita que cambie algo allí. Es parte del trabajo de la fase, no un bloqueo:

1. Si el cambio **rompe el contrato** y la fase no lo autorizaba (`Contrato HTTP: SIN CAMBIOS`): STOP & ASK
   (`.ai/WORKFLOW.md §Contrato`). Si venía planificado (`CAMBIO AUTORIZADO`), empiezas en el paso 2.
2. «Lo que la siguiente fase necesita saber» dice qué afecta al otro repo y por qué.
3. Una fila en `.ai/BACKLOG.md` con Área = el repo hermano y, en el texto, `**Cambio:**` (qué hacer allí),
   `**Origen:**` (`fase NN/FF` y el commit que lo exige) y, si un repo no puede desplegarse sin el otro,
   `**Despliegue:**`. Aparece en `.ai/STATE.md §Pendientes en otros repos` hasta que el Tech Lead la cierra.
4. Nómbralo en el reporte final.

La fila se escribe en la fase que causa el cambio. `bin/check-docs.sh` no deja cerrar `HECHA` una fase con
`CAMBIO AUTORIZADO` sin esa fila o sin `> **Traspaso:** ninguno — <motivo>` en su cabecera.

## Entrega

Toda fase termina igual, se ejecute en la nube o en local: su rama en GitHub, empujada una sola vez, y un PR con
el check `verify` firmado por `bin/verify.sh` completo sobre ese commit (`bin/signoff.sh`; si desde el último verde
completo sólo cambiaron documentos, la firma reutiliza ese verde y lo dice en el status). La CI no lo repite en
cada push: `.github/workflows/verify.yml` corre cada semana sobre `main`, o cuando la firma no puede publicarse.

**Cada orden, suelta**: sin `&&`, `;`, tuberías ni heredocs, y escrita como aquí. Así encaja con los permisos de
`.claude/settings.json`; una orden encadenada no encaja con ninguno y, sin preguntar, se deniega.

1. `git push -u origin <rama de la fase>` (con su nombre, sufijo incluido si lo lleva: `phase/<NN-slug>/<FF>-<sufijo>`).
   Nunca a `main` ni forzado
   (`.claude/skills/phase/SKILL.md §Commits durante la fase`).
2. `sh bin/signoff.sh`: corre el verify completo sobre lo empujado y lo publica como el check `verify` del commit.
   En verde sale 0; si no pudo publicarlo, lanzó la CI en su lugar o imprime la orden que falta para el reporte.
   En rojo en una fase `HECHA` o `ESPERA_EVIDENCIA`, para: algo cambió desde el verify del cierre
   (`.claude/skills/phase/SKILL.md §Verificación`). En `BLOQUEADA` o `VERIFICACION_ROJA`, el rojo es el esperado.
   **Un status no se publica a mano**: sólo lo publica este script, que antes corre el verify.
3. El PR, si no existe, con el cuerpo que commiteó el paso 15 de §Cierre de fase:
   `gh pr create --base <rama base> --title "<título>" --body-file .ai/epics/<NN-slug>/evidence/<FF>-pr.md`.
   - **La rama base**, `epic/<NN-slug>` si la épica la declara y `main` si no.
   - **El título, en inglés y en Conventional Commits** (`feat(listings): publish listings with photos`), con los
     ámbitos de `.ai/RULES.md §Ámbitos de commit`: al fusionar con squash es el mensaje del commit.
   - **El cuerpo, en español**: el de `.github/pull_request_template.md` relleno desde el RESULTADO, que nombra la
     fase.
   - `HECHA` o `ESPERA_EVIDENCIA`, listo para revisar; `BLOQUEADA` o `VERIFICACION_ROJA`, con `--draft` al final.
     Si el PR ya existe (una fase que se retoma), el push lo actualiza y el cuerpo, suelta como allí:
     `gh pr edit --body-file .ai/epics/<NN-slug>/evidence/<FF>-pr.md`. Si esa orden falla (con `gh` 2.45 sale
     «Projects (classic) is being deprecated» y no cambia el cuerpo), el mismo cuerpo por la API, suelta:
     `gh api -X PATCH repos/<owner>/<repo>/pulls/<N> -F body=@.ai/epics/<NN-slug>/evidence/<FF>-pr.md`.
4. **Lo que falle al entregar** (una orden denegada, la firma sin publicar) va al §Reporte final, no a un commit
   nuevo: otro push volvería a disparar la CI del PR.
   **Tras empujar, mira `gh pr checks <N>`** (suelta) cuando la CI haya arrancado: un check en rojo (un E2E, por
   ejemplo) va al §Reporte final con su nombre y el motivo, no se deja a la persona para que lo descubra al abrir
   el PR. No lo arregles con otro push; si es de la fase, dilo y para.
5. **Si una orden se deniega**, reinténtala suelta, tal como está escrita aquí, antes de nada más. Si sigue
   denegada, o no hay `gh` o acceso al remoto, dilo en el reporte con la orden exacta que falta: la rama queda
   commiteada en local.
   **`sh bin/signoff.sh` denegada** (el clasificador del modo auto la puede tratar como autoaprobación, incluso
   si la persona lo pide en el chat, y la orden ya está en el `allow`): no insistas, no la encadenes ni publiques el
   status a mano. Sin el check `verify` el PR queda BLOCKED. Di en el reporte las dos salidas para la persona, que
   puede estar en el móvil: lanzar el workflow `verify` en GitHub (Actions → Run workflow, sobre la rama) o
   ejecutar ella `sh bin/signoff.sh` en la rama.
6. El merge lo decide el Tech Lead: la fase nunca fusiona su PR.

## Fricciones del protocolo

Mejorar el protocolo es tarea de quien lo recorre: el ejecutor. Se envía siempre, también en una fase ligera,
bloqueada o en rojo, sin pedir permiso: el filtro lo hace el kit (`/kit-feedback`).

1. **Anotada en el momento.** Cada fricción se escribe en «Qué mejorarías del protocolo» del RESULTADO cuando
   ocurre, con su evidencia (el comando, el error, el reintento): reintentos y tiempo perdido, algo que tuviste que
   interpretar, dos reglas que chocan, una orden denegada o que faltó, lo que el protocolo no cubría y el rodeo que
   usaste. Sin fricciones, «nada».
2. **Cada una, una fila de `.ai/PROTOCOL.md`** (paso 6 de §Cierre de fase): `De` = `fase NN/FF`; «Qué», la evidencia
   y, tras `**Propuesta:**`, `` `<archivo> §<sección>` `` y el cambio; `Alcance`: `núcleo` o `stack` si sirve a todo
   proyecto con el kit, `proyecto` si es sólo de éste (va a `.ai/project/`); `Estado`: `propuesta`. En el RESULTADO
   queda el número de cada fila.
3. `sh bin/protocol-feedback.sh` (paso 14): abre en el kit un issue por fila de `núcleo` o `stack` y la deja en
   `enviada — ai-protocol#N`. Va antes del commit de cierre, así que ese cambio entra en él y la fase se empuja una
   sola vez. Si no puede (sin `gh` o sin acceso), las filas siguen en `propuesta` y lo dices en el reporte.
4. Los issues, en la sección «Protocolo» del cuerpo del PR.

**Lo que añade la persona** se le ofrece en el §Reporte final, ya con el PR delante. Si dice algo, `sh bin/protocol-feedback.sh --persona <alcance> <NN/FF> "<texto>"` (`núcleo` o `stack`) lo abre como un issue más, sin
escribir ningún archivo: con el PR empujado, una fila nueva pediría otro commit y otra firma del verify. Lo que
sólo atañe a este proyecto lo cambia la sesión de planificación, a petición suya.

Un archivo del kit no se parchea en la fase, aunque urja: el arreglo va al kit y vuelve con `install.sh --upgrade`,
entre fases.

## Reporte final

El RESULTADO es el reporte: el chat no lo repite. Cinco líneas, más la de los tokens:

1. La fase (`NN/FF`) y su estado final; en `ESPERA_EVIDENCIA`, qué evidencia falta y quién la aporta.
2. `bash bin/verify.sh`: verde, o el gate que falla.
3. Los commits: cuántos y el rango (`<arranque>^..HEAD`).
4. Lo que el Tech Lead tiene que decidir o mirar (preguntas abiertas, decisiones tomadas, traspasos, lo que cambia
   en su `.env` local según «Entorno local»), o «nada». Si el cambio se ve, las URLs de «Ver en staging» (valen tras el
   merge). Y el protocolo: los issues enviados (o las filas sin enviar
   y por qué), con la pregunta «¿algo más desde tu papel (preguntas mal planteadas, las viñetas del Paso A, la revisión
   del PR)?». Es una línea del chat, no una pregunta que bloquee.
5. **La URL completa del PR** (`https://github.com/<owner>/<repo>/pull/<N>`), tal como la imprime `gh pr create`, en una
   línea propia para abrirla con un clic: no basta «PR #N» ni la orden para abrirlo (si no hay PR, la orden que falta).
   Y la firma de `bin/signoff.sh` (publicada, lanzada en la CI o la orden
   que falta) y dónde está el RESULTADO. Cuando se fusione, `/sync-main` deja la rama base al día.
6. **Tokens de la sesión**, una línea con el total y lo que más gastó. El detalle se genera antes del commit de
   cierre (paso 15), suelta: `sh bin/session-tokens.sh > .ai/epics/<NN-slug>/evidence/<FF>-tokens.txt`, y entra en
   él; sólo cuenta esta sesión y no incluye la entrega. El chat resume su primera línea y el primer turno de «los 5
   más caros». Sin transcript, el archivo dice «sin transcript» y se sigue.
