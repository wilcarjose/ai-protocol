---
name: continue
description: Retoma en una sesión nueva una épica (/run-epic), fase (/phase), planificación (/plan-epic, /plan-phase) o revisión pausada por cuota o cortada por 429, contrastando siempre el estado real del repo.
argument-hint: "[<notas opcionales>]"
disable-model-invocation: true
---

# /continue — retomar una sesión pausada o cortada

Argumentos opcionales (`$ARGUMENTS`: aclaración o decisión del Tech Lead al volver).

**Eres el enrutador de reanudación.** No dupliques reglas ni inventes pasos: lee el estado guardado, contrástalo con el código y git (única fuente de verdad, `.ai/WORKFLOW.md §El ciclo obligatorio`) y continúa directamente con la skill canónica desde el punto exacto donde quedó.

## 1. Diagnóstico rápido

1. Ejecuta `sh bin/resume-state.sh show` (orden suelta).
   - Si existe `resume.md` (en `.git/phase-runtime/`), imprime el relevo guardado y un contraste en vivo (`branch_actual`, `head_actual`, `state_pointer_actual`, árbol limpio/sucio).
   - Si no existe (corte sin hook u otra máquina), autodetecta el flujo desde la rama actual, `git status` y `.ai/STATE.md`.
2. Contrasta siempre contra la realidad: `git status`, `git log -n 5 --oneline` y `.ai/STATE.md`.
   - Si el flujo es de ejecución (`run-epic`, `phase`, `review`) y el árbol está limpio, corre `sh bin/check-docs.sh --strict`. En planificación a medias no lo exijas antes de terminar los borradores.
   - Si la rama o el `HEAD` actual difieren de lo guardado en `resume.md`, **avisa antes de tocar nada** y pregunta qué prevalece (`AskUserQuestion` / `ask_question`).
3. **Si `source: hook-stop` (corte abrupto por `429` o error)** y `Paso exacto` / `Notas` no bastan para saber qué se estaba haciendo (tanto en `/plan-epic` / `/plan-phase` como en `/run-epic` y `/phase`, donde el corte puede ocurrir justo tras una respuesta del usuario a `ask_question` o al fallar un `review` en paralelo antes de persistirse en git): lee **sólo el final** del archivo `transcript` anotado en `resume.md` (últimas ~40 líneas con `tail`, nunca el archivo entero) para recuperar el último paso y cualquier decisión ya respondida por la persona.
4. **Si el árbol está sucio (WIP sin commitear):** inspecciona `git diff --stat` (y el diff de los archivos afectados) para confirmar si corresponde a la fila de §9 en curso o a borradores de planificación antes de editar o commitear.

## 2. Resumen y enrutamiento

Muestra un resumen breve (3–5 líneas): flujo detectado, rama y `HEAD`, punto exacto desde el que continúas y estado del árbol (limpio o WIP). Después **sigue sin esperar** (salvo divergencia de rama/HEAD, pregunta abierta sin respuesta o ambigüedad real) aplicando la skill canónica:

- **`run-epic`** → sigue `.claude/skills/run-epic/SKILL.md` en el punto exacto de `Siguiente acción` (por ejemplo: si una fase ya cerró pero falló `/review` de su tramo por `429`, ejecuta primero `/review` en modo tramo sobre `Último revisado..HEAD` y luego continúa con las fases pendientes; no repitas filas de §9 ya commiteadas).
- **`fix-epic`** → si el plan ya está commiteado en `epic/<MM-slug-fixes>`, sigue `.claude/skills/run-epic/SKILL.md` desde el punto pendiente; si aún está en planificación, sigue `.claude/skills/fix-epic/SKILL.md` desde el paso anotado en `resume.md`.
- **`phase`** → sigue `.claude/skills/phase/SKILL.md` (§Qué fase se ejecuta, «Reanudar»): revalidación abreviada, revisión del WIP si existe y continuación por la primera fila pendiente de §9 hasta el cierre.
- **`plan-epic` / `plan-phase`** → sigue `.claude/skills/plan-epic/SKILL.md` o `.claude/skills/plan-phase/SKILL.md`: retoma desde las fases ya redactadas, aplica las notas/decisiones anotadas en `resume.md`, valida con `sh bin/check-plan.sh` y completa la entrega.
- **`review` / `review-epic`** → sigue `.claude/skills/review/SKILL.md` o `.claude/skills/review-epic/SKILL.md` desde la base y revisión pendientes.
- **Sin pausa pendiente (en `main` limpio)** → indica qué apunta `.ai/STATE.md` (épica/fase activa) y pregunta si lanzas `/phase`, `/run-epic` o `/plan-epic`.

## 3. Limpieza del relevo

En cuanto el flujo retomado avance un paso verificable (primer commit, revisión completada o entrega del plan), limpia el relevo viejo con `sh bin/resume-state.sh clear` para que no confunda a una sesión futura.
