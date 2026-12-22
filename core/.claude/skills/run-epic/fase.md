# /run-epic — lo que hace el ejecutor de una fase

Lo sigue el agente `phase-runner` (`.claude/agents/phase-runner.md` o `.agents/agents/phase-runner.md`) con la línea que le pasa el orquestador
(`.claude/skills/run-epic/SKILL.md`): `épica <slug> · fase <FF> · inicio <hash> · última: sí|no · modo: fase|arreglo`.
Valen las reglas de `/phase` (`.claude/skills/phase/SKILL.md §Commits durante la fase`, `§Verificación`) y
`.ai/WORKFLOW.md §STOP & ASK`, con una diferencia: **tú no preguntas**, devuelves `STOP` (paso 7). Cada orden, suelta
(`.claude/skills/phase/cierre.md §Entrega`). No lees archivos enteros con `cat`: `Read` con `offset`/`limit`, o
`sed -n '/^## X/,/^## /p'`.

**Órdenes largas.** Pasa `timeout: 600000` (el de la herramienta, no `timeout` delante; en Antigravity, `run_command` con `WaitMsBeforeAsync: 10000` y `NotificationTimeoutSeconds: 600`) a cada `bash bin/verify.sh` y a cada test o build. Si el límite
corta una orden, no es un fallo: es `ROJO` sólo si volviendo a lanzarla con ese límite sigue sin pasar.

## Modo `fase`

1. `sh bin/phase-context.sh --compact <slug> <FF>` (en proyectos grandes evita el truncamiento de ~10KB en Antigravity;
   si necesitas las listas completas de otras épicas, usa `--out .git/phase-runtime/ctx-<slug>-<FF>.md` y `read_file`
   por rangos) y el archivo de la fase (por secciones, no entero). Del epic-plan, sólo lo que la fase cite.
2. Revalida la fase contra el código: lo mecánico se corrige en su archivo; el resto, a «Preguntas abiertas» (y si
   cambia el alcance, paso 7).
3. **Una fila de §9 a la vez:** implementa, `bash bin/verify.sh --fast`, y un commit atómico con **el ámbito de la fila**
   (`feat(<ámbito>): …`; los commits de fase no llevan `phase-<NN>-<FF>`, sólo el de cierre). Las filas que ya tienen
   commit (`git log --oneline <inicio>..HEAD`, y `origin/main..HEAD` si reanudas) no se repiten: así se reanuda.
4. Con las filas hechas, `bash bin/verify.sh --fast --related <inicio>`. Si la fase cambia un módulo, hook, contexto o
   componente compartido que otros tests montan (y `--related` no los alcanza o el stack no lo soporta), o un script de
   `bin/` con tests fuera de `tests/bin/<script>.test.*` (o en un stack sin `--related`), corre también esos tests o la
   suite de las carpetas consumidoras antes de cerrar. Si sale rojo por algo de esta fase, se arregla
   aquí (`fix(<ámbito>)`). Si el arreglo exige tocar un archivo de «No tocar» o de una fase cerrada: `STOP`.
5. **Cada casilla de §5, literal** (`.ai/WORKFLOW.md §Un criterio de éxito no se puede cumplir`); la salida de más de 40
   líneas, a `.ai/epics/<slug>/evidence/<FF>-<nombre>.txt`. Marca las casillas y escribe el RESULTADO
   (`cierre.md §Cierre de fase`, pasos 2 y 4 a 9). Una fase de run-epic no lleva «Revisión» ni `<FF>-verify.txt`.
6. **Si no es la última:** `sh bin/close-phase.sh HECHA --epic-run -m "<línea>"` (no genera `<FF>-pr.md`), la siguiente fase
   a `EN_CURSO` en el mismo commit, `sh bin/check-docs.sh --strict` y `chore(phase-<NN>-<FF>): close`, exactamente con ese
   asunto. Devuelve `HECHA <FF> <hash>`. **Si es la última**, te detienes antes del close (lo hace el orquestador tras
   la revisión y el verify completo): devuelve `LISTA <FF> <hash>`.
7. **STOP & ASK:** commitea lo hecho, escribe la pregunta con sus opciones en «Preguntas abiertas» de la fase, commitea
   `chore(epic-<NN>): question` y devuelve `STOP <FF>: <pregunta>` con las opciones. Un verify rojo que no sabes arreglar
   dentro del alcance es `ROJO <FF>: <qué falla>` (con lo comiteado hasta ahí). **Tras enviar `STOP` o `ROJO` al
   orquestador, termina el turno de inmediato: no ejecutes más comandos, ediciones ni commits.**

## Modo `arreglo`

Lee la ruta recibida (la sección de la revisión de tramo, o `epic-verify.txt`) y haz un `fix(<ámbito>)` por hallazgo
bloqueante o por gate rojo, cada uno con `bash bin/verify.sh --fast`. Si un bloqueante apunta a archivos de una fase
anterior que están en «No tocar» de la fase activa en `STATE.md`, el orquestador debe haberte lanzado sobre la fase
propietaria de esos archivos; si aun así choca con el guardián, devuelve `STOP <FF>: …` indicando la fase propietaria.
No cierras nada ni tocas el estado de la fase. Devuelve `ARREGLADO <hash>`, o `STOP <FF>: …` si el arreglo choca con el alcance.
