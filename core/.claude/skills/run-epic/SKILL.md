---
name: run-epic
description: Ejecuta una épica entera (declarada «Ejecución: run-epic») en una sola rama epic/<NN-slug> y un solo PR, sin pararse salvo en un STOP & ASK. Un orquestador lanza un phase-runner por fase; el relevo del gate es un checkpoint (push) que sigue. /phase no cambia.
argument-hint: "<NN-slug>"
disable-model-invocation: true
---

# /run-epic — una épica, una rama, un PR

Argumentos (`$ARGUMENTS`, o el slug indicado por la persona). Sólo vale si su `epic-plan.md` dice `> **Ejecución:** run-epic`
(sin `Rama base`: `sh bin/check-plan.sh <slug>` lo comprueba, P10). Si no lo dice, pregunta (`AskUserQuestion` / `ask_question`) entre
convertirla en una sesión de planificación (`.claude/skills/plan-epic/SKILL.md §Ejecución con run-epic`) y usar `/phase`.

**Eres el orquestador.** No implementas ni lees código: lanzas un agente `phase-runner` por fase (`.claude/agents/phase-runner.md` o `.agents/agents/phase-runner.md`,
que sigue `.claude/skills/run-epic/fase.md`), revisas, preguntas y cierras. **No te detienes nunca, salvo en un STOP & ASK**
(`.ai/WORKFLOW.md §STOP & ASK`): el ejecutor no puede preguntar, devuelve `STOP` y preguntas tú (`AskUserQuestion` / `ask_question`); el estado
queda en el archivo de la fase. Cada orden, suelta (`.claude/skills/phase/cierre.md §Entrega`).

Los topes salen de `.ai/project/verify.conf` (el entorno gana): `EPIC_MAX_PHASES`, `EPIC_RELAY_CONTEXT` (en Antigravity, `AGY_EPIC_RELAY_CONTEXT`), `EPIC_RELAY_TOOLS`,
`EPIC_REVIEW_MAX_FILES` (en Antigravity, `AGY_EPIC_REVIEW_MAX_FILES`, defecto 80), `EPIC_MAX_CODE_FILES` (0 = sin tope), `PERF_LOG`. Los hooks anotan el log de desempeño solos.

## Paso A — único, al empezar

1. `git fetch`; `sh bin/check-docs.sh --strict`; `sh bin/check-plan.sh <slug>`; `sh bin/phase-context.sh --compact <slug>`. Del epic-plan
   **no lo leas entero**: sólo `## Fases`, `## Relevo` y `## Revisiones de tramo`, con `sed -n '/^## X/,/^## /p'`; y las
   fases pendientes del mapa de `.ai/STATE.md`. Si falla uno, STOP & ASK. **Una épica a medias** (fases ya cerradas con
   `/phase`) es válida: las `HECHA` no se rehacen ni cuentan para `EPIC_MAX_PHASES`, y empiezas por
   la primera pendiente. Antes de seguir: una `POSPUESTA` o `SIN_PLANIFICAR` entre las pendientes (`/phase` la reactiva,
   `/plan-phase` la escribe), o una `EN_CURSO`/`BLOQUEADA`/`VERIFICACION_ROJA` empezada con `/phase` (no existe aún
   `epic/<slug>`), es STOP & ASK: no la rehagas por tu cuenta. Las fases cerradas tienen que estar ya en `origin/main`; si la
   épica usaba `Rama base`, quítala del epic-plan y sigue en esa misma `epic/<slug>` (el paso 2 la reanuda). Con
   `EPIC_MAX_CODE_FILES` > 0, cuenta los archivos de código de las fases y para si lo pasa.
2. **La rama es `epic/<slug>`**, desde `origin/main`. Si no existe: `git switch -c epic/<slug> origin/main`, la épica y la
   primera fase pendiente pasan a `EN_CURSO` (cabecera y mapa, `.claude/skills/phase/SKILL.md §Estado de una fase`; lo
   que ya lo está no cambia) y el commit `chore(epic-<NN>): start` (`--allow-empty` si no hay nada que commitear). Si existe
   (checkpoint, corte, STOP & ASK o verify rojo): `git switch epic/<slug>`, `git pull --ff-only` y el commit
   `chore(epic-<NN>): resume` si cambias algo. `<NN>` es el prefijo numérico del slug.
3. **Reanudación.** La fase `EN_CURSO` (o `BLOQUEADA`, o `VERIFICACION_ROJA`) es por donde sigues; el ejecutor no repite las
   filas de su §9 que ya tienen commit. Con el epic-plan en `## Relevo`, el `Último revisado` es la base del siguiente tramo.

## Bucle de fases (para cada fase pendiente del mapa, hasta que no queden)

1. **Un solo `phase-runner` activo a la vez.** Antes de lanzar o relanzar un `phase-runner` (fase nueva o reintento tras
   `STOP`, `ROJO` o salida parcial), en clientes con subagentes persistentes (Antigravity) comprueba
   `manage_subagents(Action: "list")` y asegúrate de que no quede ningún `phase-runner` en ejecución; si el anterior sigue
   activo, mátalo (`manage_subagents(Action: "kill", ConversationIds: [...])`) antes de invocar uno nuevo. **Nunca lances
   un `phase-runner` de la fase siguiente en el mismo turno que un reintento de la anterior** (evita colisiones
   concurrentes de tests/BD). Registra el
   `conversationId` del `phase-runner` activo de la fase e **ignora** (anotándolo en el aviso si llega) cualquier mensaje
   tardío de un `conversationId` distinto al activo o que llegue mientras haya una pregunta de `STOP`/`ROJO` pendiente de
   respuesta del usuario: nunca avances a la fase siguiente con una pregunta abierta.
2. **Orquestador ligero (<50k tokens) y modelo adecuado.** No leas enteros `epic-plan.md`, `phase-XX.md` ni `epic-pr.md`
   en el hilo principal (en Antigravity la caché expira tras esperas >60–120s: cada fallo re-lee todo el contexto del
   orquestador). `inicio` = `git rev-parse --short HEAD`. Lanza `Agent(subagent_type: phase-runner)` (en Antigravity, `invoke_subagent` con `TypeName: "phase-runner"`, en el mismo árbol; no uses `run_workflow` para el bucle, porque impide preguntar ante un `STOP`; como `phase-runner` usa `model: inherit`, corre `/run-epic` en **Medium** —en especial en épicas `*-corrections` o acotadas, no en **High**— y pasa `Model: "flash"` explícitamente en fases con `> **Modo:** ligero` o documentales/mecánicas) con la línea
   `épica <slug> · fase <FF> · inicio <hash> · última: sí|no · modo: fase`.
3. Según la **primera palabra** de la respuesta (del `phase-runner` activo):
   - **`HECHA`** → revisa el tramo (§Revisión) **sólo** si el tramo acumulado desde `Último revisado` (o el `merge-base` con `origin/main`) alcanza `EPIC_REVIEW_MAX_FILES` (40 archivos; en Antigravity, `AGY_EPIC_REVIEW_MAX_FILES`, 80) o si `sh bin/review-route.sh <base>` reporta rutas sensibles/migración destructiva; si no, acumula la fase en el tramo y sigue sin revisión intermedia (se revisa en el siguiente corte o en `LISTA`). Cuando revisa y hay bloqueantes: `phase-runner` en modo `arreglo` con la ruta de esa sección, seguimiento, y anota `Último revisado`.
   - **`STOP`** o **`ROJO`** → si es `ROJO` por colisión con otro proceso de tests/BD, comprueba antes `manage_subagents(Action: "list")` y que no quede otro runner o proceso concurrente vivo. Lanza `AskUserQuestion` (o `ask_question`) con la pregunta y las opciones del ejecutor. La respuesta se escribe bajo la
     pregunta, en la fase, y se commitea `chore(epic-<NN>): answer`. Tras confirmar que no queda ningún `phase-runner`
     activo (paso 1), se relanza uno nuevo para la misma fase: reanuda por los commits.
   - **Salida parcial** (`maxTurns`) o sin palabra clave → tras confirmar que no queda ningún `phase-runner` activo (paso 1), se relanza una vez para la misma fase. La segunda vez,
     `AskUserQuestion`: «la fase NN es demasiado grande: ¿la divido con `/plan-phase` o sigo?».
   - **Cuota agotada / `429` (`RESOURCE_EXHAUSTED`) en `phase-runner` o `reviewer`**, o aviso preventivo de cuota (`budget-tracker.sh`): **no** reintentes a ciegas ni recomiendes revisar en el hilo principal si el error afecta al mismo pool. Primero asegura el estado (`## Relevo` si aplica, `git push -u origin epic/<slug>` si hay commits sin subir y `sh bin/resume-state.sh save` con `--workflow run-epic --args <slug> --reason 429_subagent --reset <tiempo> --step <paso exacto> --next <primera acción> --source agent`), y luego pregunta (`AskUserQuestion` / `ask_question`) poniendo como opción `(Recommended)` **pausar hasta el reset y retomar con `/continue`** (y como secundarias cambiar de pool de modelo o revisar en esta sesión sólo si la persona lo pide).
   - **`LISTA`** → §Última fase.
4. **Checkpoint, nunca un corte.** `sh bin/perf-log.sh gate <slug>`: lee la primera palabra.
   - `SEGUIR`: sigue con la fase siguiente.
   - `RELEVO`: anota bajo `## Relevo` del epic-plan (créalo) `- **Último revisado:** <hash corto>` y
     `- **Checkpoint:** AAAA-MM-DD — fase <FF>; <motivo del gate>`, commit `chore(epic-<NN>): checkpoint`,
     `git push -u origin epic/<slug>` (nunca a `main` ni forzado) y **sigue**. Si la sesión autocompacta, `phase-brief.sh`
     (SessionStart compact) la reorienta. Si se cae, `/run-epic <slug>` reanuda.

## Revisión (modo tramo)

`/review` en `epic/<slug>` revisa `Último revisado..HEAD` (`.claude/skills/review/SKILL.md §Tramo`; aquí, el tramo es la fase
que acaba de cerrar) y escribe en `## Revisiones de tramo` del epic-plan. **No lances varios `reviewer` en paralelo**:
haz una sola revisión secuencial por tramo para no disparar `429`/cuota simultáneos ni perder el trabajo de todos a la vez (pide al `reviewer` `git diff --stat` primero y diff por archivo, nunca un `git diff` entero sin rutas). Los bloqueantes los arregla un `phase-runner` en
modo `arreglo`; tú no tocas código. **Si un bloqueante apunta a archivos creados en una fase anterior que están en
«No tocar» de la fase actual** (p. ej. una fase final de documentación o runbook), `bin/hooks/guard-write.sh` lee la
fase activa de `STATE.md`: apunta el arreglo a la **fase propietaria** de esos archivos (moviendo temporalmente
`Archivo de la fase` en `STATE.md` y devolviéndolo tras `ARREGLADO`, o acotando la excepción de «No tocar» en la fase
actual con los archivos exactos del bloqueante) antes de lanzar el `phase-runner`, evitando un `STOP & ASK` evitable.

## Última fase (`LISTA`), en este orden

1. `/review` del último tramo y sus arreglos (§Revisión).
2. El único `bash bin/verify.sh` completo, con su salida entera a `.ai/epics/<slug>/evidence/epic-verify.txt` (redirigida, y
   después `tail -n 3` del archivo, cada orden suelta). Tarda ~5 min: lánzalo con `timeout: 600000` o en segundo plano (`run_in_background` + `Monitor`; en Antigravity, `run_command` con `WaitMsBeforeAsync: 10000` y `NotificationTimeoutSeconds: 600`, espera reactiva). Si sale rojo: `phase-runner` en modo `arreglo` con esa ruta y otro verify completo, hasta 3 intentos (`phase/SKILL.md
   §Verificación`). Al tercer rojo: `sh bin/close-phase.sh VERIFICACION_ROJA --epic-run`, push, PR `--draft` y para: se
   reanuda con `/run-epic <slug>`.
3. `sh bin/close-phase.sh HECHA --epic-run -m "<línea>"`, `sh bin/check-docs.sh --strict` y `chore(phase-<NN>-<FF>): close`,
   **antes** del reporte, para que la última fase salga en él.

## Cierre único (todas las fases hechas)

1. Cada casilla del «Criterio de cierre» literal y marcada, el enlace a `.ai/epics/<slug>/evidence/epic-verify.txt` en el
   epic-plan, `MIN_TESTS` una sola vez (`cierre.md §Cierre de fase`, paso 10) y la épica `CERRADA`
   (`cierre.md §Cierre de épica`; `sh bin/archive-memory.sh`).
2. `sh bin/session-tokens.sh --epic <slug> --out .ai/epics/<slug>/evidence/epic-tokens.txt` (todas las sesiones y subagentes);
   escribe con `Write` la salida de `sh bin/perf-log.sh report --final <slug>` en `.ai/epics/<slug>/evidence/epic-perf.txt`.
3. En `.ai/epics/<slug>/evidence/epic-pr.md`: completa «Para el Tech Lead» y «Protocolo», y **marca las casillas del
   Checklist que se cumplen** (verify con `epic-verify.txt`, check-docs, criterios, revisiones sin bloqueantes, protocolo,
   contrato y despliegue). La de la firma se marca sólo si `signoff.sh` corrió. Luego `sh bin/protocol-feedback.sh`;
   `sh bin/check-docs.sh --strict`; commit `chore(epic-<NN>): close`; `git status` limpio.
4. `git push -u origin epic/<slug>`, `sh bin/signoff.sh` (suelta; si se deniega, `cierre.md §Entrega` paso 5: lo lanza el
   Tech Lead) y `gh pr create --base main --body-file .ai/epics/<slug>/evidence/epic-pr.md`, título en inglés. Nunca
   mergeas. **Tu última respuesta lleva la URL completa del PR.**
