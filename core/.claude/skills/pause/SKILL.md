---
name: pause
description: Pausa limpiamente una épica, fase o planificación (por cuota o a mano) y guarda en .git/phase-runtime/resume.md todo lo necesario para retomar en sesión nueva con /continue.
argument-hint: "[<motivo>]"
disable-model-invocation: true
---

# /pause — pausar y dejar relevo limpio

Motivo opcional (`$ARGUMENTS`, o el indicado por la persona / por un aviso de cuota o un `429`).

**No empieces trabajo nuevo** (ni una fase, ni otra fila de §9, ni otro subagente). Asegura el estado real y deja todo listo para que una sesión nueva retome sin perder contexto con `/continue`.

## 1. Asegura lo ya hecho (según el flujo en curso)

Inspecciona el estado real con órdenes sueltas (`git status`, `git branch`, `git rev-parse --short HEAD`, `.ai/STATE.md`):

- **`/run-epic` (`epic/<NN-slug>`):**
  - Si hay una fila de §9 terminada y verificada con `bash bin/verify.sh --fast`, commitéala; si el WIP está a medias o rojo, **no lo commitees**: déjalo en el árbol y descríbelo en `--notes`.
  - Si cerraste una fase o una revisión de tramo y `## Relevo` del epic-plan necesita actualizar `Último revisado` o `Checkpoint`, actualízalo con commit `chore(epic-<NN>): checkpoint`.
  - Si hay commits locales por delante del remoto, `git push -u origin epic/<NN-slug>` (nunca a `main` ni forzado).
- **`/phase` (`phase/<NN-slug>/<FF>`):**
  - Commitea sólo filas completas en verde; deja el WIP incompleto sin commitear y explícalo en `--notes`.
  - Si hay commits locales sin subir, `git push -u origin phase/<NN-slug>/<FF>`.
  - No cierres la fase como `BLOQUEADA` si sólo es una pausa temporal por cuota: basta con guardar el relevo en `resume.md` y retomar con `/continue`.
- **Planificación (`/plan-epic`, `/plan-phase`, `/review-epic`, `/fix-epic` antes del plan):**
  - **No descartes borradores** ni archivos en `.ai/epics/`. Si ya estás en una rama `chore/plan-*` y quieres asegurarlos en git, puedes hacer un commit `chore(planning): checkpoint <resumen>`; si estás en `main`, déjalos en el árbol tal cual y lístalos en `--notes`.
  - Anota explícitamente: qué fases ya existen, cuáles pasaron `sh bin/check-plan.sh`, qué mediciones de código ya se comprobaron y qué decisiones respondió el Tech Lead en el chat que todavía no se escribieron en `.ai/DOMAIN.md`.

## 2. Guarda el estado de relevo

Ejecuta (orden suelta, fuera del árbol versionado: `bin/resume-state.sh` escribe `resume.md` dentro de `.git/phase-runtime/` y no ensucia PRs):

`sh bin/resume-state.sh save --workflow <run-epic|fix-epic|phase|plan-epic|plan-phase|review|review-epic> --args "<argumentos>" --reason "<quota_5h|quota_7d|429_subagent|manual>" --reset "<hora o ~Xh Ym, o —>" --step "<punto exacto donde se detuvo>" --notes "<decisiones de chat, estado de WIP, intentos de verify o hallazgos pendientes>" --next "<primera acción concreta al retomar>" --source agent`

## 3. Cierre del turno

Responde en 4–6 líneas con:
- qué flujo se pausó, rama y último commit (`HEAD`);
- qué quedó pendiente exactamente y si hay cambios sin commitear;
- cuándo se restablece la cuota (si se conoce);
- indicación clara: **abre una sesión nueva cuando se restablezca la cuota y ejecuta `/continue`**.

No lances `/end-session` si el Tech Lead quiere conservar la sesión, ni programes temporizadores para esperar el reset (`phase/SKILL.md §Paso 0`).

> **Nota para Google Antigravity:**
> - El aviso preventivo al 90 % (`budget-tracker.sh` + `statusLine`) solo existe en Claude Code; en Antigravity no hay API de cuota previa y la protección automática es el hook `Stop` silencioso (`on-quota-stop.sh`) al ocurrir el `429` (verificable con `sh bin/resume-state.sh show`).
> - Si quieres ejecutar `/pause` manualmente mientras hay subagentes corriendo, detén/cancela el turno primero para que `/pause` no quede encolado (solo funciona si aún queda cuota; si ya saltó `429`, basta abrir sesión nueva y ejecutar `/continue`).
