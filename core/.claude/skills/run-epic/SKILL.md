---
name: run-epic
description: Ejecuta una épica entera (declarada «Ejecución: run-epic») en una sola rama epic/<NN-slug> y un solo PR, con relevo de sesión por umbral. /phase no cambia.
argument-hint: "<NN-slug>"
disable-model-invocation: true
---

# /run-epic — una épica, una rama, un PR

Argumentos: `$ARGUMENTS` (el slug de la épica). Sólo vale si su `epic-plan.md` dice `> **Ejecución:** run-epic`
(sin `Rama base`: `sh bin/check-plan.sh <slug>` lo comprueba, P10). Si no lo dice, pregunta (`AskUserQuestion`) entre
convertirla en una sesión de planificación (`.claude/skills/plan-epic/SKILL.md §Ejecución con run-epic`) y usar `/phase`. Sin subagente ejecutor: las fases
las haces tú, en esta sesión. Valen las mismas reglas que en `/phase` (`.claude/skills/phase/SKILL.md §Commits durante
la fase`, `§Verificación`; `.ai/WORKFLOW.md §STOP & ASK`, que sigue vigente: `AskUserQuestion`, y el estado queda en el
archivo de la fase). Cada orden, suelta (`.claude/skills/phase/cierre.md §Entrega`).

Los topes salen de `.ai/project/verify.conf` (el entorno gana): `EPIC_MAX_PHASES`, `EPIC_RELAY_CONTEXT`, `EPIC_RELAY_TOOLS`,
`EPIC_REVIEW_MAX_FILES`, `EPIC_MAX_CODE_FILES` (0 = sin tope), `PERF_LOG`. Los hooks anotan el log de desempeño solos.

## Paso A — único, al empezar la sesión

1. `git fetch`; `sh bin/check-docs.sh --strict`; `sh bin/check-plan.sh <slug>`; `sh bin/phase-context.sh <slug>`. Lee el
   epic-plan (con `## Relevo` y `## Revisiones de tramo`, si los tiene) y las fases pendientes del mapa de `.ai/STATE.md`.
   Si falla uno, STOP & ASK. **Una épica a medias** (fases ya cerradas con `/phase`) es válida: las `HECHA` y las
   `ESPERA_EVIDENCIA` no se rehacen ni cuentan para `EPIC_MAX_PHASES`, y empiezas por la primera pendiente. Antes de seguir:
   una `POSPUESTA` o `SIN_PLANIFICAR` entre las pendientes (`/phase` la reactiva, `/plan-phase` la escribe), o una
   `EN_CURSO`/`BLOQUEADA`/`VERIFICACION_ROJA` empezada con `/phase` (no existe aún `epic/<slug>`), es STOP & ASK: no
   la rehagas por tu cuenta. Las fases cerradas tienen que estar ya en `origin/main`; si la épica usaba `Rama base`,
   quítala del epic-plan y sigue en esa misma `epic/<slug>` (el paso 2 la reanuda). Con `EPIC_MAX_CODE_FILES` > 0, cuenta los archivos de código de las fases y para si lo pasa.
2. **La rama es `epic/<slug>`**, desde `origin/main`. Si no existe: `git switch -c epic/<slug> origin/main`, la épica y la
   primera fase pendiente pasan a `EN_CURSO` (cabecera y mapa, `.claude/skills/phase/SKILL.md §Estado de una fase`; lo
   que ya lo está no cambia) y el commit `chore(epic-<NN>): start` (`--allow-empty` si no hay nada que commitear). Si existe (relevo, corte, STOP & ASK o verify rojo): `git switch epic/<slug>`,
   `git pull --ff-only` y el commit `chore(epic-<NN>): resume` si cambias algo. `<NN>` es el prefijo numérico del slug.
3. **Reanudación.** La fase `EN_CURSO` (o `BLOQUEADA`, o `VERIFICACION_ROJA`) es por donde sigues. Las filas de su §9
   que ya tienen commit (`git log --oneline origin/main..HEAD`) no se repiten. Con el epic-plan en `## Relevo`, sigue
   desde ahí; la rama ya está empujada.

## Bucle de fases (la fase activa de `.ai/STATE.md`, hasta que no queden)

1. Revalida la fase contra el código (lo mecánico se corrige en su archivo, el resto a «Preguntas abiertas»).
2. **Una fila de §9 a la vez:** implementa, `bash bin/verify.sh --fast`, commit con **el ámbito de la fila**
   (`feat(<ámbito>): …`, atómico). Los commits de fase no llevan `phase-<NN>-<FF>`: sólo el de cierre.
3. Con las filas hechas, **cada casilla de §5 literal** (`.ai/WORKFLOW.md §Un criterio de éxito no se puede
   cumplir`); salida de más de 40 líneas, a `.ai/epics/<slug>/evidence/<FF>-<nombre>.txt`. Marca las casillas y escribe el RESULTADO
   (`cierre.md §Cierre de fase`, pasos 2 y 4 a 9). Una fase de run-epic no lleva «Revisión» ni `<FF>-verify.txt`.
   Antes de marcarlas, corre también los tests de las carpetas de las features que la fase tocó, no sólo los de §5:
   el verify completo no llega hasta la última fase. Si cae un test que la fase no tocaba, es suyo: `fix(<ámbito>)`.
4. (En la última fase, antes de este paso van el `/review` y el verify completo del paso 6.) `sh bin/close-phase.sh HECHA --epic-run -m "<línea>"` (no genera `<FF>-pr.md`), la siguiente fase a `EN_CURSO` en
   el mismo commit, `sh bin/check-docs.sh --strict` y `chore(phase-<NN>-<FF>): close`.
5. **Válvula de relevo.** `sh bin/perf-log.sh gate <slug>`: lee la primera palabra de lo que imprime.
   - `SEGUIR`: sigue con la fase siguiente.
   - `RELEVO` y quedan fases: §Relevo. Si no quedan, sigue al §Cierre.
6. **La última fase** no se cierra sin antes: `/review` del último tramo (§Revisión), el único `bash bin/verify.sh`
   completo y su salida entera a `.ai/epics/<slug>/evidence/epic-verify.txt`. Hasta 3 intentos (`phase/SKILL.md
   §Verificación`), con un `fix(<ámbito>)` por intento y `--fast`; al tercero rojo, `close-phase.sh VERIFICACION_ROJA
   --epic-run`, empuja, PR `--draft` y para: se reanuda con `/run-epic <slug>`.

## Revisión (modo tramo)

`/review` en `epic/<slug>` revisa `Último revisado..HEAD` (`.claude/skills/review/SKILL.md §Tramo`) y escribe en
`## Revisiones de tramo` del epic-plan. Los bloqueantes se arreglan con `fix(...)` y `--fast` antes de seguir.

## Relevo

1. `/review` del tramo; arregla los bloqueantes. Anota `- **Último revisado:** <hash corto>` bajo `## Relevo` del
   epic-plan (créalo) y, debajo, `- **Relevo:** AAAA-MM-DD — sigue la fase <FF>; <motivo del gate>`.
2. `sh bin/session-tokens.sh --out .ai/epics/<slug>/evidence/epic-tokens-<FF>.txt` y `sh bin/perf-log.sh report --tramo <slug>`
   (resumen en el chat, no se commitea).
3. Commit `chore(epic-<NN>): relay`; `git push -u origin epic/<slug>` (checkpoint; nunca a `main` ni forzado).
4. **Termina:** «abre una sesión nueva y lanza `/run-epic <slug>`». No sigas con la fase siguiente.

## Cierre único (todas las fases hechas)

1. Con el verify completo ya en `epic-verify.txt`: cada casilla del «Criterio de cierre» literal y marcada, el enlace
   a `.ai/epics/<slug>/evidence/epic-verify.txt` en el epic-plan, `MIN_TESTS` una sola vez (`cierre.md §Cierre de fase`, paso 10) y la
   épica `CERRADA` (`cierre.md §Cierre de épica`; `sh bin/archive-memory.sh`).
2. `sh bin/session-tokens.sh --out .ai/epics/<slug>/evidence/epic-tokens.txt`; escribe con `Write` la salida de
   `sh bin/perf-log.sh report --final <slug>` en `.ai/epics/<slug>/evidence/epic-perf.txt`.
3. Completa «Para el Tech Lead» y «Protocolo» de `.ai/epics/<slug>/evidence/epic-pr.md`; `sh bin/protocol-feedback.sh`;
   `sh bin/check-docs.sh --strict`; commit `chore(epic-<NN>): close`; `git status` limpio.
4. `git push -u origin epic/<slug>`, `sh bin/signoff.sh` (suelta; si se deniega, `cierre.md §Entrega` paso 5: lo lanza el
   Tech Lead) y `gh pr create --base main --body-file .ai/epics/<slug>/evidence/epic-pr.md`, título en inglés. Nunca
   mergeas. **Tu última respuesta lleva la URL completa del PR.**

## Cola `[humano]` / `[entorno]`

Las fases con esas casillas (u operación o validación externa) son siempre las últimas (`check-plan`). Haz lo automatizable
de cada una y ciérrala con `close-phase.sh ESPERA_EVIDENCIA --epic-run`; la épica **no** se cierra (sin `CERRADA`) y el
PR sale con `--draft`, con «Evidencia pendiente» en `epic-pr.md`. Las casillas se resuelven después con `/phase <epica> <FF>`
(`cierre.md §Evidencia humana`). El `epic-verify.txt` y la revisión del último tramo se hacen igual, antes de esa cola.
