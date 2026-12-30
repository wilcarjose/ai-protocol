---
name: fix-epic
description: Busca la revisión (## Revisión de la épica) de una épica cerrada y sus filas en BACKLOG.md, planifica la épica de corrección en modo run-epic y la ejecuta en una sola rama epic/<MM-slug-fixes> y un solo PR, todo en la misma sesión.
argument-hint: "[<NN> | <NN-slug>]"
disable-model-invocation: true
---

# /fix-epic — planificar y ejecutar la corrección de una épica revisada

Argumentos: `$ARGUMENTS`. Una épica cerrada (`NN` o `NN-slug`, como se llama su carpeta en `.ai/epics/`) o nada: sin argumento, toma la `CERRADA` más reciente de `.ai/STATE.md §Mapa de fases` que tenga `## Revisión de la épica` con filas `Revisión de la épica <NN>` abiertas sin `Destino` en `.ai/BACKLOG.md`. Si `<NN>` no corresponde a ninguna carpeta, o a más de una, pregunta cuál.

**Una sola sesión, una sola rama, un solo PR.** Sustituye el ciclo separado de pedir el prompt a `/review-epic`, lanzar `/plan-epic`, fusionar un PR de planificación y luego lanzar `/run-epic`: lee la revisión directamente del repo, planifica la épica de corrección `<MM-slug-fixes>` (con `> **Ejecución:** run-epic`) y la ejecuta entera en `epic/<MM-slug-fixes>`.

> Como el orquestador lanza subagentes `phase-runner` con `model: inherit` (`.claude/skills/run-epic/SKILL.md`), corre `/fix-epic` en **Medium** (no en **High**) para épicas de corrección acotadas. Las búsquedas amplias (`BACKLOG.md`, `FEATURES.md`, `GLOSSARY.md`, usos transversales en código/tests) van a `explorer` (`flash_lite` / Haiku); las mediciones que escriben archivos en una copia temporal van a `medidor` (`flash` / Sonnet), nunca a `general-purpose`.

**No reabres la épica origen `<NN-slug>`.** Prohibido tocar su `Estado`, su «Criterio de cierre» o sus fases cerradas. Los hallazgos **P** (proceso) ya viven en `.ai/PROTOCOL.md`: no se arreglan en una épica de corrección.

## Paso 1 — Recolectar la revisión y validar el estado (en frío)

1. **Estado de git y puntero.** Órdenes sueltas: `git fetch`, `git status` y `git branch --show-current`. Debe partir de `main` limpio y al día con `origin/main`; si el árbol está sucio, estás en otra rama o hay otra épica `EN_CURSO` en `.ai/STATE.md`, para y pregunta (`AskUserQuestion` / `ask_question`).
2. **Localizar la épica origen `<NN-slug>`.** Comprueba que `.ai/epics/<NN-slug>/epic-plan.md` existe y su cabecera dice `CERRADA`. Lee **sólo la última** sección `## Revisión de la épica` (con `awk`/`sed`, no el epic-plan entero). Si está `EN_CURSO`/`SIN_EMPEZAR` o no tiene `## Revisión de la épica`, dilo y para (sugiere `/review-epic <NN-slug>`).
3. **Extraer todos los detalles de la revisión:**
   - Veredicto (`CUMPLIDA`, `CON AJUSTES` o `NO CUMPLIDA`) y `Decisión (...)`, si ya existe.
   - Cada hallazgo **A** (ajuste) y **M** (mejora) con su id (`A1`, `M1`…), archivo(s), descripción, evidencia y `Destino` (excluye los marcados `descartado — …`).
   - Cada hallazgo **P** (sólo para informarlos como ya registrados en `.ai/PROTOCOL.md`, fuera de alcance).
4. **Cruzar con `.ai/BACKLOG.md` y el repo:**
   - Busca (con `grep` o `explorer`) todas las filas abiertas cuyo Hallazgo empiece por `Revisión de la épica <NN>` y su `Destino` sea `—`. Si algún **A** o **M** no tiene fila (o ya está cerrado/asignado a otra épica), anótalo explícitamente.
   - Si no queda ningún hallazgo **A** ni **M** pendiente, dilo y para (nada que corregir).
   - Corre `sh bin/phase-context.sh --compact` (sin argumentos, porque la épica nueva aún no existe) y lee `.ai/project/COMMIT-SCOPES.md`. Nunca leas enteros `ROADMAP*.md`, `CONTRACT.md`, `FEATURES.md` ni `GLOSSARY.md` (sólo `grep` o rangos de líneas).
   - Calcula el siguiente número de épica `<MM>` (mayor prefijo numérico de dos dígitos en `.ai/epics/` + 1) y propón el slug `<MM>-<slug-sin-NN>-fixes` (kebab-case; si el slug quedaría demasiado largo, acórtalo conservando el área).
   - Lee el código y los tests reales que tocan los hallazgos candidatos (directo si son 1–3 archivos exactos; con `explorer` si es un barrido amplio; con `medidor` si requiere medir en una copia temporal).
5. **Pregunta única al inicio (sólo si hay decisiones reales).** Agrupa cualquier duda antes de acumular >120k tokens:
   - Selección por defecto: **todos los A** y los **M** que comparten área o archivos con ellos (o que la revisión recomendó incluir).
   - **Pregunta una sola vez** (`AskUserQuestion` / `ask_question`) únicamente si: hay hallazgos **M** sin relación con los **A** (para decidir si entran ahora o esperan), algún hallazgo exige un cambio de contrato HTTP (`CAMBIO AUTORIZADO` necesita decisión fechada en `.ai/DOMAIN.md`), falta registrar un ámbito de commit dudoso, hay un hallazgo sin fila de backlog, la revisión eligió opción **b)** o el corte excede `EPIC_MAX_PHASES`.
   - Muestra de forma compacta: veredicto, **A** que entran, **M** recomendados vs opcionales, **P** excluidos, slug propuesto `<MM-slug-fixes>` y fases previstas.
   - Si sólo hay **A** (y **M** del mismo archivo/área recomendados por la revisión) sin cambios de contrato ni decisiones abiertas, **avanza directamente al Paso 2**.

## Paso 2 — Planificar la épica de corrección en `epic/<MM-slug-fixes>`

1. **Rama única desde `origin/main`:** `git switch -c epic/<MM-slug-fixes> origin/main`. No se abre un PR separado de planificación: el plan y los arreglos van juntos en el mismo PR.
2. **Seguir las reglas canónicas de planificación** (sin duplicarlas): `.claude/skills/plan-epic/SKILL.md` (`§Épica` y `§Ejecución con run-epic`) y `.claude/skills/plan-phase/SKILL.md` (con `checklist.md`).
   - Registra el ámbito en `.ai/project/COMMIT-SCOPES.md` si la épica estrena uno.
   - Si el Paso 1 aprobó un `CAMBIO AUTORIZADO` de contrato HTTP, anota antes la decisión fechada en `.ai/DOMAIN.md §Decisiones tomadas` con `(épica <MM>)` en el título.
   - Crea `.ai/epics/<MM-slug-fixes>/epic-plan.md` desde `.ai/templates/epic-plan.template.md`:
     - Cabecera con `> **Ejecución:** run-epic` y **sin** `Rama base`.
     - **Objetivo** citando la épica origen `<NN-slug>`, los hallazgos (`A*`, `M*` incluidos) y sus `#` de `.ai/BACKLOG.md`.
     - **Fuera de alcance** listando los `M*` dejados fuera, los `P*` (en `.ai/PROTOCOL.md`) y cualquier cambio ajeno.
     - **Contrato HTTP** y campos propios del stack (p. ej. migraciones).
     - **Fases**: normalmente 1 o 2 fases cortas (nunca más de `EPIC_MAX_PHASES`; si no cabe, para y pregunta). Marca `> **Modo:** ligero` en fases de 1–2 entregables triviales o documentales.
     - **Criterio de cierre**: una casilla observable por **cada** hallazgo **A** y **M** incluido (que sus filas estén archivadas **no** sustituye a esa casilla), más `bash bin/verify.sh` completo (y la suite E2E entera si el stack tiene una).
     - `Estado: SIN_EMPEZAR`.
   - En `.ai/BACKLOG.md`: pon `Destino` = `<MM-slug-fixes>` en cada fila incluida (las excluidas quedan en `—`). Si un hallazgo seleccionado no tenía fila, créala con `Revisión de la épica <NN> <id>:` al inicio y `Destino: <MM-slug-fixes>`.
   - Escribe `.ai/epics/<MM-slug-fixes>/phase-<FF>.md` desde `.ai/templates/phase.template.md` (sin casillas `[humano]`/`[entorno]`; las intermedias llevan `- [ ] bash bin/verify.sh --fast en verde` y sus tests focalizados en §5). **Corre `sh bin/check-plan.sh <MM-slug-fixes> 01` en cuanto exista `phase-01.md`**, antes de redactar `phase-02.md` o posteriores.
   - Añade cada fase a `.ai/STATE.md §Mapa de fases` como `LISTA_PARA_EJECUTAR`.
3. **Validar y commitear el plan en la misma rama:**
   - Corre `sh bin/check-plan.sh <MM-slug-fixes>` y `sh bin/check-docs.sh --strict` (órdenes sueltas). Corrige cualquier error antes de seguir.
   - Commit: `chore(planning): plan epic <MM>, corrections from <NN-slug>`.

## Paso 3 — Ejecutar la épica en la misma sesión (`/run-epic`)

Sin pedir una sesión nueva ni detenerte, ejecuta la épica recién planificada siguiendo **literalmente** `.claude/skills/run-epic/SKILL.md`:

1. **Arranque:** en `epic/<MM-slug-fixes>`, pasa `epic-plan.md` y la fase `01` a `EN_CURSO` (cabecera, `.ai/STATE.md §Mapa de fases` y puntero) y haz el commit `chore(epic-<MM>): start`.
2. **Bucle de fases (`run-epic/SKILL.md §Bucle de fases`, `§Revisión`):**
   - Eres el **orquestador**: no editas código de producto en el hilo principal. Lanzas un solo `phase-runner` a la vez (`.claude/skills/run-epic/fase.md`), pasando `Model: "flash"` en Antigravity para fases `> **Modo:** ligero` o mecánicas/documentales.
   - Revisión de tramo secuencial (`/review` en modo tramo, `.claude/skills/review/SKILL.md §Tramo`); los bloqueantes los corrige un `phase-runner` en modo `arreglo` (si un archivo está en «No tocar» de la fase activa, apunta el arreglo a la fase propietaria).
   - `STOP` y `ROJO` se preguntan con `AskUserQuestion` / `ask_question`, anotando la respuesta en la fase (`chore(epic-<MM>): answer`) antes de relanzar.
   - Checkpoint `RELEVO` (`sh bin/perf-log.sh gate <MM-slug-fixes>`) guarda `## Relevo`, hace push y **sigue**.
3. **Última fase y cierre único (`run-epic/SKILL.md §Última fase`, `§Cierre único`):**
   - Revisión del último tramo y sus arreglos.
   - Único `bash bin/verify.sh` completo, salida entera a `.ai/epics/<MM-slug-fixes>/evidence/epic-verify.txt` (en Antigravity: `run_command` con `WaitMsBeforeAsync: 10000` y `NotificationTimeoutSeconds: 600`; en Claude Code: `timeout: 600000`), seguido de `tail -n 3` del archivo.
   - `sh bin/close-phase.sh HECHA --epic-run -m "<línea>"`, `sh bin/check-docs.sh --strict`, commit `chore(phase-<MM>-<FF>): close`.
   - Marca cada casilla del «Criterio de cierre», enlaza `.ai/epics/<MM-slug-fixes>/evidence/epic-verify.txt`, actualiza `MIN_TESTS` si mejoró, pasa la épica a `CERRADA` y corre `sh bin/archive-memory.sh`.
   - **Tokens (planificación + ejecución juntas):** `sh bin/session-tokens.sh --epic <MM-slug-fixes> --out .ai/epics/<MM-slug-fixes>/evidence/epic-tokens.txt` (no hace falta un `plan-epic-tokens.txt` aparte, porque toda la sesión cuenta aquí). Guarda la salida de `sh bin/perf-log.sh report --final <MM-slug-fixes>` en `.ai/epics/<MM-slug-fixes>/evidence/epic-perf.txt`.
   - Completa `.ai/epics/<MM-slug-fixes>/evidence/epic-pr.md`, corre `sh bin/protocol-feedback.sh`, `sh bin/check-docs.sh --strict`, commit `chore(epic-<MM>): close`, `git status` limpio.
   - Entrega: `git push -u origin epic/<MM-slug-fixes>`, `sh bin/signoff.sh` (suelta; si se deniega, deja `! sh bin/signoff.sh` al final), y `gh pr create --base main --body-file .ai/epics/<MM-slug-fixes>/evidence/epic-pr.md` con título en inglés. **Nunca mergees.**
4. **Respuesta final:** resume la épica origen revisada (`<NN-slug>`), la épica de corrección (`<MM-slug-fixes>`), qué hallazgos **A**/**M** se cerraron (y cuáles quedaron fuera), el resultado de `epic-verify.txt` y la **URL completa del PR** en una línea propia.

## Pausa por cuota y reanudación

- Si hay aviso de cuota o `429` **antes** de commitear el plan en `epic/<MM-slug-fixes>`, sigue `/pause` con `sh bin/resume-state.sh save --workflow fix-epic --args "<NN-slug>" ...` (no descartes borradores).
- Una vez commiteado el plan en `epic/<MM-slug-fixes>`, el relevo guarda `--workflow run-epic --args "<MM-slug-fixes>"` para que `/continue` o `/run-epic <MM-slug-fixes>` retomen directo en la ejecución sin replanificar.
