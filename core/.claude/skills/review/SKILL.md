---
name: review
description: Revisa la rama de una fase con el subagente revisor, de solo lectura, y escribe sus hallazgos en la sección «Revisión» de la fase. /phase la ejecuta antes de cerrar; también se lanza a mano.
argument-hint: "[epica numero-de-fase]"
---

# /review — revisar una fase

Argumentos: `$ARGUMENTS`. Sin argumentos, la fase activa de `.ai/STATE.md`; con argumentos, `<epica>` y `<FF>`. Se
ejecuta en la rama de la fase, sin nada por commitear fuera de `.ai/`: lo que no está commiteado no se revisa, y
la memoria que el cierre ya escribió (o una revisión anterior) no es parte del diff.

1. **La base** es el punto donde la rama de la fase sale de su rama base (`epic/<NN-slug>` si la épica la declara,
   `main` si no; si la persona abrió la fase desde otra rama, por ejemplo la de un traspaso, esa es la base;
   `.claude/skills/phase/SKILL.md §Rama de la fase`), **resuelta a un hash corto** antes de seguir. Las órdenes van
   sueltas, sin `$(…)` (no encaja con el `allow` en modo `dontAsk`): `git fetch`, `git merge-base HEAD origin/<rama base>`
   y después `git rev-parse --short <hash>`. Es ese hash, y no la expresión, el que se pasa al revisor y el que va en
   el rango que se escribe. No el padre del commit de arranque: un commit de la fase anterior a ese (un refactor
   previo, por ejemplo) quedaría fuera del diff y el revisor no lo vería. Sin commit de arranque no hay nada que
   revisar: se comprueba con `git log --oneline origin/<rama base>..HEAD` (sin `--grep`, que con paréntesis también se
   deniega) buscando `chore(phase-<NN>-<FF>): start`; si no está, dilo y para.
2. **Primera revisión o seguimiento.** Si «Revisión» ya tiene alguna, esta es un **seguimiento** y el revisor sólo
   lee lo que entró después: `desde` es el HEAD de la cabecera de la última (`` `<base>..<head>` ``, el segundo
   hash). Si ese commit ya no está en la historia (un rebase, un amend), no hay desde donde seguir: revisión
   completa desde la base.
3. **Completa o reducida.** Es **reducida** si la cabecera de la fase dice `> **Modo:** ligero` o su
   `> **Tipo:**` es `operación` o `validación externa`. Una ligera no toca contrato, migraciones, dependencias ni
   zonas sensibles; una de operación o de validación externa entrega scripts, configuración y documentos, no
   comportamiento del producto. El revisor comprueba lo mismo, pero de `.ai/project/` sólo abre lo que el diff toca
   (`.claude/agents/reviewer.md §Qué lees`). Una fase de código en modo normal es siempre completa, y
   `bin/check-docs.sh` rechaza en ella una revisión «reducida».
4. **El revisor.** Lanza el subagente `reviewer` (`.claude/agents/reviewer.md` o `.agents/agents/reviewer.md`) con la ruta de la fase, la base
   (el hash del paso 1), el número de esta revisión (las que ya tiene «Revisión», más una), `desde` en un seguimiento y `reducida` si lo es.
   Sólo eso: ni tu opinión ni la conversación, que son lo que la revisión tiene que poder contradecir. Corre en
   Sonnet (`flash` en Antigravity), sea cual sea el contrato de la fase. Si vuelve marcado como parcial y sin el bloque,
   reanúdalo una vez pidiéndole sólo el bloque. **Opus (`pro` en Antigravity) es una segunda pasada, no el punto de partida:** corre
   `sh bin/review-route.sh <hash del paso 1>` (suelta); imprime las rutas del diff que
   `.ai/project/SENSITIVE-ZONES.md §Rutas` marca y las migraciones que añaden un drop, un rename o un `->change()`
   en `up()`. Si imprime algo **y** el informe de la primera pasada deja un bloqueante en una de esas rutas, o sigue parcial tras
   el reintento, lanza el `reviewer` otra vez con `model: opus` (en Antigravity, `Model: "pro"`), **la misma base** (no el HEAD de la primera pasada
   como `desde`: el diff saldría vacío) y esas rutas como `rutas`, para que audite el diff real de esos archivos.
   El informe de esa pasada es el que se escribe (paso 5), con los hallazgos de Sonnet que no repite. Sin salida del
   script, o sin bloqueante en esas rutas, no hay segunda pasada. Un seguimiento usa el modelo de la pasada que
   levantó el bloqueante. Si tampoco llega el bloque, la revisión no vale y lo dices. El informe
   llega como el último bloque de texto de asistente del subagente, no como un registro `"type":"result"`: una espera
   en segundo plano que busque esa marca no dispara nunca; mira el texto del bloque. Si el subagente falla con `429` / `RESOURCE_EXHAUSTED`, guarda el relevo (`sh bin/resume-state.sh save`) y pregunta si pausar para `/continue` (recomendado) antes de ofrecer revisar en la misma sesión. Sin
   subagentes, ábrelo en una sesión nueva con ese archivo como instrucciones; en la misma sesión, sólo si el Tech Lead lo acepta, y dilo en la revisión.
5. **Escríbela** en la sección «Revisión» de la fase tal como la devuelve: sustituye «Sin revisar.» o va debajo de
   la anterior, que no se borra. Si la fase no tiene la sección (se escribió con una plantilla anterior), créala
   justo antes de `---`.
6. **Cada bloqueante** se resuelve antes de cerrar:
   - Si se arregla dentro del alcance, su `fix(...)` va en su propio commit con `bash bin/verify.sh --fast`
     (`.claude/skills/phase/SKILL.md §Commits durante la fase`), la casilla se marca con `— resuelto en <hash>` y
     sigue un seguimiento. El verify completo va después, una sola vez
     (`.claude/skills/phase/SKILL.md §Paso B — Ejecución`).
   - Si el arreglo sale del alcance, o el hallazgo te parece falso: STOP & ASK (`.ai/WORKFLOW.md §STOP & ASK`).
     Sólo el Tech Lead lo descarta, y la casilla se marca con `— descartado por el Tech Lead (<fecha>): <motivo>`.
   - Si el seguimiento sigue con bloqueantes: STOP & ASK.
7. **Los no bloqueantes van a `.ai/BACKLOG.md`** (`CLAUDE.md §Alcance`), salvo un **ajuste trivial** (las tres
   condiciones del paso 8), que se arregla antes del verify completo; con el completo ya en verde, ninguno. **Un
   seguimiento sin bloqueantes cierra la revisión:** lo que quede va al BACKLOG, salvo que el Tech Lead pida otra
   cosa. Si no, cada arreglo abre otra vuelta con hallazgos nuevos y el ciclo no tiene fin.
   Uno que se deja para una fase posterior de la misma épica lleva `Destino` = la épica (nunca `—`) y se cita en «Lo
   que la siguiente fase necesita saber»: así lo encuentra el cierre de la épica (`.claude/skills/phase/cierre.md
   §Cierre de épica`).
8. **Lo que se cierra está revisado.** Si después de la última revisión entra un commit de código (el arreglo de un
   verify en rojo), el verify completo vuelve a pasar, y además:
   - **Por regla general, un seguimiento:** un arreglo puede introducir lo que ninguna revisión vio. Cuesta poco,
     porque sólo lee ese cambio (paso 2).
   - **Sin revisión nueva,** sólo un **ajuste trivial**, que cumple las tres condiciones: está en el alcance de la
     fase; sólo toca archivos que el diff revisado ya tocaba, y ninguno es un test existente, el
     contrato, una dependencia, una migración ni una zona sensible; y cambia 30 líneas o menos en total
     (`git diff --shortstat <head de la última revisión>..HEAD`). El RESULTADO lo declara en «Qué se hizo», con su
     hash. Si no cumple una, seguimiento.

`bin/check-docs.sh` no deja una fase en `HECHA` sin revisión, con un bloqueante sin
marcar o con una revisión reducida que no le corresponde. La revisión entra en el commit de cierre
(`.claude/skills/phase/cierre.md §Cierre de fase`); lanzada a mano fuera del cierre, no se commitea.

## Tramo (`/run-epic`)

En `epic/<NN-slug>` de una épica `Ejecución: run-epic` no hay fase que revisar sino un **tramo**: lo que entró desde
la última revisión. Cambia respecto a lo de arriba:

- **Base:** `- **Último revisado:** <hash>` de `## Relevo` (lo anota el checkpoint de `/run-epic`) en `.ai/epics/<NN-slug>/epic-plan.md`; sin él, `git merge-base HEAD
  origin/main`, resuelta a hash corto. No se exige `chore(phase-NN-FF): start` (no existe) ni hay revisión reducida.
- **Archivos:** `git diff --shortstat <base>..HEAD`; si pasa de `EPIC_REVIEW_MAX_FILES` (40 en Claude Code; en Antigravity,
  `AGY_EPIC_REVIEW_MAX_FILES`, defecto 80; `.ai/project/verify.conf`),
  se parte en subtramos por fase, cortando en sus `chore(phase-NN-FF): close`: un revisor por subtramo (pueden correr
  en paralelo), con su base, su `hasta` (el close que lo cierra) y el archivo de **esa** fase.
- **El revisor** recibe el archivo de la fase (la última del tramo, o la del subtramo), la base, el número de revisión
  y `tramo`. `sh bin/review-route.sh <base>` decide la segunda pasada en Opus igual que arriba.
- **Se escribe** en `## Revisiones de tramo` del epic-plan (créala), con el formato del revisor; su cabecera es
  `**Revisión <n> · <fecha> · \`<base>..<head>\`:**`. Los bloqueantes se resuelven como en el paso 6 y, resueltos, se
  anota `Último revisado: <head>`. `bin/check-docs.sh` no cierra la épica sin una revisión y con un bloqueante abierto.
