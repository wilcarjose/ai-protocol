# Cierre de una fase

> Lo lee `/phase` en su Paso C y `/close`. Se hace siempre, también si la fase quedó bloqueada o en rojo; una ligera
> sigue §Cierre ligero.

## Cierre de fase

1. **Revisión**, si la fase va a quedar `HECHA` o `ESPERA_EVIDENCIA`: `/review` (sin skills,
   `.claude/skills/review/SKILL.md`; reducida si la fase es ligera, de operación o de validación externa), y ningún
   bloqueante sin marcar. Ya la hizo el Paso B, antes de escribir nada y del único `bash bin/verify.sh` completo
   (`.claude/skills/phase/SKILL.md §Paso B — Ejecución`): revisa el diff, no el RESULTADO, y sus arreglos entran antes
   de ese verify. Un rescate (`/close`) sin revisión la hace ahora; si arregla algo, el completo se repite. En
   `BLOQUEADA` o `VERIFICACION_ROJA` no hace falta.
2. **RESULTADO** del archivo de la fase, sin borrar encabezados. Lo más importante es «Lo que la siguiente fase
   necesita saber»: la próxima sesión empieza sin memoria y sólo leerá eso (`bin/handoff.sh` lo imprime). Nombra ahí
   los casos que fijan un estado provisional, los que la fase siguiente de la épica va a deshacer a propósito. El
   estado de la fase y del mapa lo escribe el paso 11, no tú.
   **«Ver en staging»**: si el cambio se ve (una pantalla, un endpoint, la app), la **URL completa** (dominio de
   `.ai/project/README.md §Staging` + ruta, `https://…`) y los pasos y datos para llegar a ella como pasos manuales
   (staging no tiene semilla); para la app móvil, cómo abrirla (build de preview, Expo Go o export web) o que no hay
   forma. Valen tras el merge, que es cuando se despliega: no afirmes que ya salió. Si no se ve, «—». **No añadas
   casilla `[humano]`** en una fase de código (`bin/check-docs.sh` la rechaza); sólo una de operación o validación
   externa la lleva («abrir <URL> tras el merge y ver <qué>»). Sin dominio en §Staging es un bloqueo del Paso A. Va
   también a la sección «Ver en staging» del PR (paso 14).
3. **Criterios de éxito**: cada casilla se ejecuta tal como está escrita y se marca con su salida en «Verificación»
   (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`). Una salida de más de **40 líneas** va entera a
   `.ai/epics/<NN-slug>/evidence/<FF>-<nombre>.txt`, y «Verificación» enlaza esa ruta entre comillas invertidas,
   con el código de salida y las líneas que deciden. **La de `bash bin/verify.sh` va siempre a su archivo**
   (`<FF>-verify.txt`), sin contar líneas: la del único completo del Paso B, que no se relanza para esto, y
   «Verificación» la resume en una línea («`✅ VERDE`, `tests: 233`»).
   `bin/check-docs.sh` exige que cada evidencia enlazada exista y que una `HECHA` que marca `bin/verify.sh` enlace una
   (las cerradas desde el 2026-10-23). Una casilla `[humano]` o `[entorno]` no la marca la IA (§Evidencia humana).
4. Decisiones de negocio nuevas a `.ai/DOMAIN.md §Decisiones tomadas`, con fecha y fase.
5. Hallazgos fuera de alcance a `.ai/BACKLOG.md`, sin arreglarlos (`CLAUDE.md §Alcance`). **Lo que el RESULTADO deja
   para más adelante** («para la siguiente ronda», «si aparece un cuarto») lleva su fila
   `diferido — <condición observable>`, y el RESULTADO la cita por su número: lo que sólo está en prosa no llega a nadie.
   En los pasos 4 y 5, el número siguiente lo da `sh bin/phase-context.sh`; para escribir, lee sólo el final de la
   sección (`Read` con `offset`, desde su `grep -n`), no el archivo entero.
6. **Fricciones del protocolo**: lo anotado en «Qué mejorarías del protocolo» pasa a filas de `.ai/PROTOCOL.md`
   (§Fricciones del protocolo).
7. **Las filas del BACKLOG `planificado` para esta fase** se cierran a mano (`cerrado — NN/FF`, con su «Cerrado por»),
   aunque las hiciera una fase anterior de la épica: el paso 11 las archiva. Si antes vuelves a correr
   `bash bin/verify.sh`, lanza primero `sh bin/archive-memory.sh`: el gate `docs` no admite una fila cerrada sin archivar.
8. **Si la fase añade algo que hacer en producción al desplegarla** (una migración, un comando, una variable, un
   cambio de cron o de colas, una restricción de orden), una fila por paso en `docs/runbooks/release.md §Pasos por
   fase`. **Si cambia `.env.example`**, «Entorno local» del RESULTADO dice, una línea por variable, qué cambia la
   persona en su `.env` (que se copió antes y no cambia solo), o `ninguno — <motivo>`; el guardián no deja cerrar
   `HECHA` sin esa nota.
9. **Si la fase deja algo para otro repo**, su traspaso (§Traspaso al otro repo).
10. **Si la fase mejoró la baseline** (más tests, menos deuda), el número en `.ai/project/verify.conf`, nunca en la
    dirección mala. No pide otro verify completo: el sello admite lo que el verde obtuvo (`bin/verify-seal.sh`). Si
    la herramienta lo deniega (el modo auto puede tomarlo por saltarse la CI), no lo rodees: pide a la persona la línea
    exacta (`MIN_TESTS=48`) y sigue.
11. **`sh bin/close-phase.sh <ESTADO> -m "<línea de Últimos movimientos>"`**, con el RESULTADO y las casillas escritos
    (pasos 2 a 10) y después del último `bash bin/verify.sh`. Escribe lo derivado: memoria archivada, estado de la fase
    (con «Estado final» y «Fecha») y del mapa con `Cerrada`, puntero, zonas derivadas de `.ai/STATE.md`, la línea de
    `§Últimos movimientos` y el esqueleto de `evidence/<FF>-pr.md`. `ESPERA_EVIDENCIA` si sólo quedan casillas
    `[humano]` o `[entorno]` abiertas.
12. **Si la fase queda `HECHA` y era la última sin `HECHA` de su épica**, §Cierre de épica.
13. **Enviar las fricciones**, siempre y sin preguntar: `sh bin/protocol-feedback.sh` (§Fricciones del protocolo), y
    después `sh bin/check-docs.sh --strict` en verde.
14. **El cuerpo del PR**: completa «Para el Tech Lead» y «Protocolo» (los issues del paso 13) del esqueleto, y commit
    `chore(phase-<NN>-<FF>): close` con él, el RESULTADO, la evidencia (también `<FF>-tokens.txt`, §Reporte final), la revisión, la memoria,
    `.ai/PROTOCOL.md` y, si cambiaron, el manifiesto de despliegue, el epic-plan y la baseline de
    `.ai/project/verify.conf`. `git status` limpio.
15. §Entrega.
16. §Reporte final.

## Cierre ligero

Una fase con `> **Modo:** ligero` hace los pasos 1 a 3, el 7, el 11 y del 13 al 16 de §Cierre de fase; los
demás, sólo si tienen algo que escribir (una decisión, un hallazgo, una fricción, un paso de despliegue, un traspaso). Los
encabezados del RESULTADO se quedan, y los que no aplican dicen «—».

## Evidencia humana

Una fase de operación o de validación externa cierra en `ESPERA_EVIDENCIA` cuando todo está hecho salvo sus casillas
`[humano]`: entregables commiteados, `bin/verify.sh` en verde, las demás casillas marcadas y la revisión sin
bloqueantes. El puntero la salta (`.claude/skills/phase/SKILL.md §Estado de una fase`) y
`.ai/STATE.md §Esperando evidencia` la nombra con lo que falta. Cuando la persona aporta la evidencia,
`/phase <epica> <FF>`:

1. En la rama de la fase si su PR sigue abierto; si ya se integró, en `phase/<NN-slug>/<FF>-evidence`, creada desde
   la base donde se integró (tras `git fetch`), con su propio PR.
2. Cada evidencia va a «Verificación» o a su archivo de `evidence/`, con quién la aportó y cuándo, y su casilla se
   marca. Si no muestra lo que la casilla pide, dilo y para: la fase sigue esperando.
3. Con todas marcadas, `HECHA` en la fase y en el mapa con la fecha en `Cerrada`, fuera de `§Esperando evidencia`, una
   línea en `§Últimos movimientos` y, si era la última de su épica, §Cierre de épica.
4. `bash bin/verify.sh --fast` y `sh bin/check-docs.sh --strict` en verde, commit `chore(phase-<NN>-<FF>): evidence`,
   y §Entrega entera: el PR de evidencia también lleva la firma (`sh bin/signoff.sh`, sin ella queda BLOCKED) y su
   cuerpo es `evidence/<FF>-pr.md` (`--body-file`, o `gh pr edit` si el PR ya existe). No es un trámite de documentos.
   El §Reporte final no dice «listo» sin la URL del PR y su check `verify` en verde (`gh pr checks <N>`).

**Una casilla `[entorno]`** es un criterio que se puede ejecutar tal como está escrito, pero no donde corre la fase
(Docker en un VPS, un servicio al que no llega). Vale en una fase de cualquier tipo y **no la pone la IA**: la pone la
persona cuando el Paso A o el cierre descubre el bloqueo y se lo pregunta (`.ai/WORKFLOW.md §Un criterio de éxito no se
puede cumplir`). La fase cierra `ESPERA_EVIDENCIA`, y la persona (o una sesión en un entorno que sí lo tiene) ejecuta
el criterio tal como está escrito y pega su salida. Una `[humano]` sigue siendo sólo de operación y validación externa.

## Archivo de la memoria

La memoria activa sólo guarda lo vigente. Lo cerrado pasa entero, sin reescribirlo, a `.ai/archive/` (lo más reciente
arriba). **Lo mueve `sh bin/archive-memory.sh`, no la IA**: lo lanza `bin/close-phase.sh` y, tras cerrar una épica o
una fila antes de repetir un verify (§Cierre de fase, paso 7), a mano (idempotente). Mueve las filas `cerrado`/`descartado` de `.ai/BACKLOG.md` (sus `#` no se reutilizan), las
decisiones `Reemplazada por` y las de épicas `CERRADA` de `.ai/DOMAIN.md` (queda su línea en §Decisiones archivadas; el
guardián busca los ids también en el archivo), el mapa de una épica `CERRADA` (queda en una fila `| épica | 01 02 |
CERRADA | fecha |`) y el contrato, que vive en `.ai/project/CONTRACT.md`. Las filas `aplicada` y `descartada` de
`.ai/PROTOCOL.md` se archivan a mano (`bin/protocol-upgrade.sh` las que resuelve); `§Últimos movimientos` tiene 10
líneas como mucho. El chequeo «memoria» del guardián falla si queda algo por archivar.

## Cierre de épica

Lo hace quien deja en `HECHA` la última fase de la épica que no lo estaba, en su mismo commit (al cerrarla o al
completar su evidencia, §Evidencia humana). Mientras una fase no esté `HECHA`, la épica sigue `EN_CURSO`; una
`POSPUESTA` cuenta como no hecha hasta que se reactive y se haga, o la persona la saque de la épica (es planificar).

1. **Comprueba cada casilla del «Criterio de cierre»** del epic-plan igual que las de una fase, con su salida en
   «Verificación» del RESULTADO de esta última fase.
2. **Marca las que se cumplen.** No reescribas un criterio para que se cumpla: cambiarlo es planificar. Y lista en
   el reporte las filas de `.ai/BACKLOG.md` con `Destino` = la épica (y las `diferido` cuya condición nombra una fase
   suya), con su estado: la que una fase hizo se cierra (`cerrado — NN/FF`); la que no, vuelve a `Destino` `—` con
   una nota, para el triaje de `/plan-epic`. `bin/check-docs.sh` avisa de una abierta que apunta a una épica `CERRADA`.
3. **Si se cumplen todas**, el epic-plan pasa a `Estado: CERRADA`, `§Últimos movimientos` lo dice en una línea y
   `sh bin/archive-memory.sh` archiva sus decisiones y colapsa su fila del mapa (§Archivo de la memoria). Si la épica
   declaró rama base, di en el reporte que `epic/<NN-slug>` está lista para `main` y que la persona puede lanzar
   `/review-epic` en una sesión nueva.
4. **Si alguna no se cumple**, la épica sigue `EN_CURSO` con esa casilla sin marcar: STOP & ASK con cada criterio que
   falla y su salida (una fase nueva, corregir el criterio o aceptar el cierre). La fase se cierra `HECHA` igualmente.
5. **Una casilla que se cumple después de cerrar la última fase** (una fila de un runbook, una evidencia que llega
   tarde) la marca quien la cumple y, si era la última, cierra la épica en ese mismo commit, `chore(planning): close
   epic <NN>`, con los pasos 1 a 3. El guardián falla con una épica `EN_CURSO` que tiene todas sus fases `HECHA` y
   todas sus casillas marcadas.

El guardián falla si el estado de una épica no cuadra con su mapa.

## Traspaso al otro repo

Una fase **traspasa** cuando cambia algo que un repo hermano consume (el contrato HTTP, un campo, un status, un
mensaje) o necesita que cambie algo allí. Es parte de su trabajo, no un bloqueo:

1. Si el cambio **rompe el contrato** y la fase no lo autorizaba (`Contrato HTTP: SIN CAMBIOS`): STOP & ASK
   (`.ai/WORKFLOW.md §Contrato`). Si venía planificado (`CAMBIO AUTORIZADO`), empiezas en el paso 2.
2. «Lo que la siguiente fase necesita saber» dice qué afecta al otro repo y por qué.
3. Una fila en `.ai/BACKLOG.md` con Área = el repo hermano y, en el texto, `**Cambio:**` (qué hacer allí),
   `**Origen:**` (`fase NN/FF` y el commit que lo exige) y, si un repo no puede desplegarse sin el otro,
   `**Despliegue:**`. Aparece en `.ai/STATE.md §Pendientes en otros repos` hasta que el Tech Lead la cierra.
4. Nómbralo en el reporte final.

La fila se escribe en la fase que causa el cambio; el guardián no deja cerrar `HECHA` una con `CAMBIO AUTORIZADO` sin
ella o sin `> **Traspaso:** ninguno — <motivo>` en su cabecera.

## Entrega

Toda fase termina igual, en la nube o en local: su rama en GitHub, empujada una sola vez, y un PR con el check
`verify` firmado por `bin/verify.sh` completo sobre ese commit (`bin/signoff.sh`; si desde el último verde sólo
cambiaron documentos, reutiliza ese verde y lo dice en el status). La CI no lo repite en cada push:
`.github/workflows/verify.yml` corre cada semana sobre `main`, o cuando la firma no puede publicarse.

**Cada orden, suelta** (la única regla de órdenes sueltas): sin `&&`, `;`, tuberías ni heredocs, y escrita como aquí.
Una orden encadenada no encaja con los permisos de `.claude/settings.json` y, sin preguntar, se deniega.

1. `git push -u origin <rama de la fase>` (con su nombre, sufijo incluido si lo lleva: `phase/<NN-slug>/<FF>-<sufijo>`).
   Nunca a `main` ni forzado
   (`.claude/skills/phase/SKILL.md §Commits durante la fase`).
2. `sh bin/signoff.sh`: corre el verify completo sobre lo empujado y lo publica como el check `verify` del commit.
   En verde sale 0; si no pudo publicarlo, lanzó la CI o imprime la orden que falta para el reporte. En rojo en una
   `HECHA` o `ESPERA_EVIDENCIA`, para: algo cambió desde el verify del cierre; en `BLOQUEADA` o `VERIFICACION_ROJA`, el
   rojo es el esperado. **Un status no se publica a mano**: sólo este script, que antes corre el verify.
3. El PR, si no existe, con el cuerpo que commiteó el paso 14 de §Cierre de fase:
   `gh pr create --base <rama base> --title "<título>" --body-file .ai/epics/<NN-slug>/evidence/<FF>-pr.md`.
   **Guarda la URL que imprime, tal cual:** es la línea del §Reporte final punto 5.
   - **La rama base**, `epic/<NN-slug>` si la épica la declara y `main` si no.
   - **El título, en inglés y en Conventional Commits** (`feat(listings): publish listings with photos`), con los
     ámbitos de `.ai/RULES.md §Ámbitos de commit`: con squash es el mensaje del commit.
   - **El cuerpo, en español**: el de `.github/pull_request_template.md`, relleno desde el RESULTADO.
   - `HECHA` o `ESPERA_EVIDENCIA`, listo para revisar; `BLOQUEADA` o `VERIFICACION_ROJA`, con `--draft` al final.
     Si el PR ya existe, el push lo actualiza y el cuerpo se cambia (salvo en una rama con PR que el Tech Lead mandó
     usar, `.claude/skills/phase/SKILL.md §Rama de la fase`, cuyo cuerpo no se toca) con
     `gh pr edit --body-file .ai/epics/<NN-slug>/evidence/<FF>-pr.md`; si falla (con `gh` 2.45, «Projects (classic) is
     being deprecated», sin cambiar el cuerpo), por la API:
     `gh api -X PATCH repos/<owner>/<repo>/pulls/<N> -F body=@.ai/epics/<NN-slug>/evidence/<FF>-pr.md`.
4. **Lo que falle al entregar** (una orden denegada, la firma sin publicar) va al §Reporte final, no a un commit
   nuevo: otro push volvería a disparar la CI. **Tras empujar, mira `gh pr checks <N>`** (suelta) cuando la CI haya
   arrancado: un check en rojo (un E2E) va al reporte con su nombre y el motivo, sin arreglarlo con otro push; si es
   de la fase, dilo y para.
5. **Si una orden se deniega**, reinténtala suelta antes de nada más. Si sigue denegada, o no hay `gh` o acceso al
   remoto, dilo en el reporte con la orden exacta que falta: la rama queda commiteada en local.
   **`sh bin/signoff.sh` denegada** (el modo auto puede tratarla como autoaprobación aunque esté en el `allow`): no
   insistas, ni la encadenes, ni publiques el status a mano. Sin el check `verify` el PR queda BLOCKED: di en el
   reporte las dos salidas para la persona (puede estar en el móvil): lanzar el workflow `verify` en GitHub
   (Actions → Run workflow, sobre la rama) o ejecutar ella `sh bin/signoff.sh` en la rama.
6. El merge lo decide el Tech Lead: la fase nunca fusiona su PR.

## Fricciones del protocolo

Mejorar el protocolo es tarea del ejecutor. Se envía siempre, también en una fase ligera, bloqueada o en rojo, sin
pedir permiso: el filtro lo hace el kit (`/kit-feedback`).

1. **Anotada en el momento.** Cada fricción va a «Qué mejorarías del protocolo» del RESULTADO cuando ocurre, con su
   evidencia (comando, error, reintento): tiempo perdido, algo que interpretaste, dos reglas que chocan, una orden
   denegada o ausente, lo que el protocolo no cubría y tu rodeo. Sin fricciones, «nada».
2. **Cada una, una fila de `.ai/PROTOCOL.md`** (paso 6 de §Cierre de fase): `De` = `fase NN/FF`; «Qué», la evidencia
   y, tras `**Propuesta:**`, `` `<archivo> §<sección>` `` y el cambio; `Alcance`: `núcleo` o `stack` si sirve a todo
   proyecto con el kit, `proyecto` si es sólo de éste (va a `.ai/project/`); `Estado`: `propuesta`. En el RESULTADO
   queda el número de cada fila.
3. `sh bin/protocol-feedback.sh` (paso 13): abre en el kit un issue por fila de `núcleo` o `stack` y la deja en
   `enviada — ai-protocol#N`, antes del commit de cierre. Sin `gh` o sin acceso, siguen en `propuesta` y lo dices en el
   reporte.
4. Los issues, en la sección «Protocolo» del cuerpo del PR.

**Lo que añade la persona** se le ofrece en el §Reporte final. Si dice algo, `sh bin/protocol-feedback.sh --persona
<alcance> <NN/FF> "<texto>"` (`núcleo` o `stack`) lo abre como un issue más, sin escribir ningún archivo (con el PR
empujado, una fila nueva pediría otro commit y otra firma). Lo que sólo atañe a este proyecto lo cambia la sesión de
planificación.

Un archivo del kit no se parchea en la fase: el arreglo va al kit y vuelve con `install.sh --upgrade`.

## Reporte final

El RESULTADO es el reporte: el chat no lo repite. Cinco líneas, más la de los tokens:

1. La fase (`NN/FF`) y su estado final; en `ESPERA_EVIDENCIA`, qué evidencia falta y quién la aporta.
2. `bash bin/verify.sh`: verde, o el gate que falla.
3. Los commits: cuántos y el rango (`<arranque>^..HEAD`).
4. Lo que el Tech Lead tiene que decidir o mirar (preguntas abiertas, decisiones, traspasos, lo que cambia en su
   `.env` local), o «nada»; si el cambio se ve, las URLs de «Ver en staging». Y el protocolo: los issues enviados (o
   las filas sin enviar y por qué), con la pregunta «¿algo más desde tu papel (preguntas mal planteadas, las viñetas
   del Paso A, la revisión del PR)?», una línea del chat que no bloquea.
5. **La URL completa del PR** (`https://github.com/<owner>/<repo>/pull/<N>`), como la imprime `gh pr create`, en una
   línea propia: no basta «PR #N» (si no hay PR, la orden que falta). Y la firma de `bin/signoff.sh` (publicada,
   lanzada en la CI o la orden que falta) y dónde está el RESULTADO. Cuando se fusione, `/sync-main`.
6. **Tokens de la sesión**, una línea con el total y lo que más gastó. El detalle se genera antes del commit de cierre
   (paso 14), suelta: `sh bin/session-tokens.sh --out .ai/epics/<NN-slug>/evidence/<FF>-tokens.txt`; sólo cuenta
   esta sesión. Lo que imprime es el resumen para el chat: el `.txt` no se relee. Sin transcript, el archivo dice
   «sin transcript» y dónde lo buscó, y se sigue; la «Calibración» del RESULTADO lo cita con el cliente y el modelo
   de la sesión.
