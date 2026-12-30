# Protocolo de trabajo con IA

> Punto de entrada de cualquier sesión de IA en este repositorio: qué leer, qué no se hace y dónde vive cada cosa.
> Es del kit `ai-protocol`, como `.ai/RULES.md`, `.ai/rules/`, `.ai/WORKFLOW.md`, `.claude/` y `.agents/`, y lo actualiza
> `install.sh --upgrade`. Lo que decide este proyecto vive en `.ai/project/`, que el instalador no toca nunca.
>
> Jerarquía si algo choca: `.ai/RULES.md` > `.ai/WORKFLOW.md` > las skills > este archivo. **Cada regla vive en un
> solo archivo** y los demás la citan por el nombre de su sección; si puede incumplirse en silencio, lleva su
> chequeo en `bin/check-docs.sh`. `AGENTS.md` sólo redirige aquí.

## Orden de lectura (sesión en frío)

1. `.ai/STATE.md`: qué fase está activa y qué la bloquea.
2. `sh bin/phase-context.sh [<epica> <FF>]`: lo que dejó la fase anterior, el contexto operativo, lo decidido
   (**no se vuelve a preguntar**; `--decision`) y el backlog. `.ai/DOMAIN.md` y `.ai/BACKLOG.md` no se leen
   enteros; el resto de `.ai/project/`, cuando una regla lo cita.
3. `.ai/RULES.md`: el núcleo de las reglas de código. Los temas de `.ai/rules/` se leen cuando la fase los cita o cuando el cliente carga su puente de `.claude/rules/` o `.agents/rules/`.
4. `.ai/WORKFLOW.md`: cuándo parar, cómo preguntar y cómo verificar.
5. El archivo de la fase activa y lo que cite en «Contexto que debes leer antes».
6. **El código real**, antes de citar un documento como evidencia de algo: si discrepan, gana el código y lo
   reportas (`.ai/WORKFLOW.md §El ciclo obligatorio`).

## Qué hace cada sesión

| Para | Skill | Sin skills, lee |
|---|---|---|
| Ejecutar la fase activa, o la que se pida | `/phase [<epica> <FF>]` | `.claude/skills/phase/SKILL.md` |
| Rescatar una fase interrumpida | `/close [<epica> <FF>]` | `.claude/skills/close/SKILL.md` |
| Planificar una épica o un paquete de tareas | `/plan-epic` | `.claude/skills/plan-epic/SKILL.md` |
| Planificar una fase | `/plan-phase` | `.claude/skills/plan-phase/SKILL.md` |
| Ejecutar una épica entera `Ejecución: run-epic`, en una rama y un PR, sin parar salvo STOP & ASK | `/run-epic <NN-slug>` | `.claude/skills/run-epic/SKILL.md` |
| Revisar la rama de una fase | `/review` | `.claude/skills/review/SKILL.md` |
| Revisar una épica cerrada | `/review-epic` | `.claude/skills/review-epic/SKILL.md` |
| Planificar y ejecutar la corrección de una épica revisada (una rama, un PR) | `/fix-epic <NN-slug>` | `.claude/skills/fix-epic/SKILL.md` |
| Probar a mano una épica cerrada, guiado por la IA | `/test-epic <NN-slug>` | `.claude/skills/test-epic/SKILL.md` |
| Subir el protocolo, entre fases | `/protocol-upgrade` | `.claude/skills/protocol-upgrade/SKILL.md` |
| Marcar la sesión como terminada | `/end-session` | `.claude/skills/end-session/SKILL.md` |
| Pausar por cuota o retomar tras un corte | `/pause` · `/continue` | `.claude/skills/continue/SKILL.md` |
| Volver a main tras un merge | `/sync-main` | `.claude/skills/sync-main/SKILL.md` |

«Ejecuta la siguiente fase» equivale a `/phase` sin argumentos. Una sesión, una fase
(la excepción, en `.claude/skills/phase/SKILL.md §Paso 0`).

## Alcance

- Lo que encuentres de más y no haga falta tocar va a `.ai/BACKLOG.md`. **No lo arregles.**
- Si para dejar tu cambio coherente tienes que tocar algo contiguo (el resto del comentario que reescribes, un
  import que queda huérfano), hazlo y decláralo en el RESULTADO. Es alcance mínimo, no ampliación.
- Si el cambio obliga a tocar otro archivo que no está en los «Archivos» de la fase, o un comportamiento que la fase
  no nombra: **para y pregunta** antes de tocarlo.

## El otro repositorio

Los repos hermanos se declaran en `.ai/project/README.md §Repos hermanos`, cada uno en su carpeta (`../<repo>/`) y
con su propio protocolo.

- **Su código se lee y se cita** (`../<repo>/app/...`) cuando hay una duda real del contrato. Escribe también el
  hecho observable por HTTP, que es lo que no envejece.
- **En él no se escribe**: ni archivos, ni documentos, ni comandos que cambien sus archivos versionados, su `.env`
  o su esquema. Levantar su servidor para un E2E no lo cambia: cómo, en `.ai/rules/tests.md`.
- **Sus documentos no se citan** (su `CLAUDE.md`, su `.ai/`, su `docs/`), ni al revés. Lo que entrega llega copiado
  a `.ai/handoffs/`. Lo vigila el chequeo «cross-repo» de `bin/check-docs.sh`.
- La fase que cambia algo que el otro repo consume deja su traspaso
  (`.claude/skills/phase/cierre.md §Traspaso al otro repo`).

## Cosas que no se hacen

- Instalar una dependencia nueva sin preguntar (`.ai/WORKFLOW.md §Dependencia nueva`).
- Ampliar el alcance de la fase o arreglar lo que encuentres de paso (§Alcance).
- Modificar, saltar o debilitar un test para que pase un cambio, o bajar el nivel de un linter o de un analizador.
- Añadir exenciones a un gate (`.ai/WORKFLOW.md §Obediencia arquitectónica`).
- Dejar llamadas de depuración en el código (las de `.ai/RULES.md §Lista negra`).
- Tocar los archivos de «No tocar» de la fase o lo que `.ai/RULES.md §Alcance` deja fuera.
- Escribir en el otro repositorio o citar sus documentos (§El otro repositorio).
- Modificar los archivos del protocolo desde una fase (`.ai/WORKFLOW.md §Archivos del protocolo`).
- `git push` a `main` o forzado (`.claude/skills/phase/SKILL.md §Commits durante la fase`).
