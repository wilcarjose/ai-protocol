# Plan test-epic — la prueba manual de una épica, guiada por la IA

> **Origen:** #350 (la épica cuyo último paso es probar a mano se planifica como fase `[humano]` y cierra en
> `ESPERA_EVIDENCIA`) y #341 (la validación en Android de `base-app` 08/10 se hizo con la IA, bloque a bloque). Se agrupan:
> el contrato de las fases `[humano]` y la skill nueva se diseñan juntos. Los dos siguen abiertos.
> **Base:** núcleo 2.61.1. **Sesión de diseño:** una, sin código; el resultado va a este documento antes de implementar.

## Estado

| Paso | Contenido | Estado |
|---|---|---|
| 0 | Diseño: contrato de las fases `[humano]` y forma de `/test-epic` (decisiones de abajo) | **hecho** (6 dic 2026) |
| 1a | PR A: la skill `/test-epic` (aditivo) | pendiente |
| 1b | PR B: contrato nuevo de las fases `[humano]` (`plan-*`, `cierre.md`, runbook) | pendiente |

## Lo que piden los issues

- **#350:** no planificar la validación propia como fase de la épica (cierra con sus criterios automáticos); skill opcional
  `/test-epic <NN-slug>` que guía por los pasos (Objetivo del epic-plan, criterios y RESULTADOS de las fases, runbook si hay),
  pregunta el resultado de cada paso con `AskUserQuestion` y escribe `.ai/epics/<slug>/evidence/test-session-<fecha>.md`
  (quién, cuándo, entorno, commit/build, una línea por paso). Lo que falla va a `.ai/BACKLOG.md` o a una fase de corrección.
  No bloquea el cierre. Sirve a API, web y app.
- **#341:** formalizar la validación guiada de las fases `[humano]`/`ESPERA_EVIDENCIA` en `phase/SKILL.md`, `cierre.md` §Evidencia
  humana y la plantilla del runbook: lista numerada por casilla con su criterio observable, contador n/total, respuestas
  `1 Ok, 2 Ok, 3 Falla: motivo`, confirmar si se reutiliza el entorno anterior, y el hueco para el error de cada fallo.

## Decisiones tomadas

Las 1, 2, 4 y 5 las decidió la persona (AskUserQuestion, 6 dic 2026); la 3 y la 6 son del diseño.

1. **Dos vías separadas (decidido).** La prueba funcional propia sale del contrato: `plan-epic` y `plan-phase` dejan de
   planificarla como fase y la épica cierra con sus criterios automáticos; se prueba con `/test-epic`. `[humano]` y
   `ESPERA_EVIDENCIA` quedan sólo para lo que otra parte o el entorno aporta y que ninguna prueba guiada sustituye (revisión
   legal, proveedor, un dato de producción). Palabras de la persona: «no deberían haber fases con espera evidencia». El
   diseño lo lee así: la prueba propia **nunca** deja una fase en espera; el estado sigue existiendo sólo para terceros. Si la
   intención es suprimirlo del todo, se dice en el PR de diseño y el paso 1b lo retira.
2. **Casilla (decidido).** La IA sigue sin marcar `[humano]` por su cuenta. Con `/test-epic <NN-slug> <FF>` pregunta al final
   «¿marco las casillas que pasaron?» y, sólo con un sí expreso, las marca anotando quién y cuándo. `[entorno]` no entra.
3. **Épica ya cerrada sin pruebas (recomendación del diseño).** La skill sólo corre si la invocan; `STATE.md` no avisa (no
   tiene sección de épicas cerradas y crecería, `archive-memory.sh` lo recorta). Mismo criterio que `/review-epic`: la épica
   sin `evidence/test-session-*.md` es la que falta por probar, se deduce, no se anota.
4. **App en local (decidido).** La skill no lanza emulador ni `eas build` (`stacks/expo/.ai/rules/plataforma.md`, `eas *`
   denegado): da a la persona las órdenes exactas de `docs/runbooks/release.md` y sigue con los pasos. Staging/preview desde el
   dispositivo es el caso normal.
5. **Una skill con dos modos (decidido).** `/test-epic <NN-slug>` (épica cerrada) y `/test-epic <NN-slug> <FF>` (casillas
   `[humano]` de una fase en espera). `phase/SKILL.md` sólo gana una línea de puntero.
6. **Contexto (medido).** Ver §Coste de contexto: +117 caracteres en la sesión «cualquiera», por la fila de `CLAUDE.md`.

## Contrato nuevo de las fases `[humano]`

- **Qué se planifica.** `[humano]` sólo para evidencia de terceros o del entorno que la IA no puede obtener. Una fase cuyo
  único contenido es probar a mano lo construido no existe: `plan-epic` lo dice y `plan-phase` rechaza la casilla.
  `/run-epic` no cambia (las `[humano]` siguen al final).
- **Cada casilla `[humano]` lleva un criterio observable** y un número: `n. <qué se hace> → <qué debe verse>`, para poder
  responder por número. La plantilla del runbook (hoy no existe; sólo `docs/runbooks/release.md` con §Pasos por fase) pasa a
  ser una lista numerada con esas dos partes, el entorno (dispositivo/URL/build) y un hueco «Error observado» por paso.
- **Validación guiada (#341).** `/test-epic <NN-slug> <FF>` recorre los bloques con contador `n/total`, respuestas
  `1 Ok, 2 Ok, 3 Falla: motivo`, pregunta una vez si se reutiliza el entorno de la validación anterior (basta «Sí»), guarda
  las respuestas conforme llegan, contrasta con el código lo que falla y al final escribe de una vez
  `evidence/<FF>-<nombre>.txt` (el formato y la ruta de hoy, `cierre.md:27`), con quién y cuándo, y marca según la decisión 2.
- **Cierre.** Sin cambios: con todas marcadas la fase pasa a `HECHA`, y `cierre.md` §Evidencia humana apunta a la skill como
  vía normal en vez de describir el trabajo manual.

## Forma de `/test-epic`

Frontmatter como `/review-epic`: `name`, `description` (una línea), `argument-hint: "<NN-slug> [<FF>]"`,
`disable-model-invocation: true`. Tamaño previsto 7-9 000 caracteres (`review-epic`: 8 984). Búsquedas a `explorer`.

**Pasos (modo épica):**
1. **Qué lees:** Objetivo del epic-plan, criterios y RESULTADOS de cada fase, runbook si hay, commit/build de `main` y entorno
   (staging, local o dispositivo). Con `Ejecución: run-epic`, también el PR único. Sin épica `CERRADA` o `EN_CURSO` con todas
   `HECHA`: avisa y para.
2. **Guion:** lista numerada de pasos con su criterio observable, agrupada en bloques (pantalla/flujo/endpoint). Para cada
   bloque enseña qué cambió y qué debería verse antes de preguntar (ponerse al día).
3. **Entorno:** pregunta una vez quién prueba, dónde y qué build/commit; si hay sesión anterior en `evidence/`, ofrece repetir.
   En app local, da las órdenes del runbook y espera a la persona.
4. **Bucle:** por bloque, `AskUserQuestion` con pasa / falla / observación; en falla pide el error. Anota cada respuesta en
   un borrador en `evidence/` (se sobrescribe, nunca se pierde lo respondido).
5. **Fallos:** contrasta con el código (causa probable) y propone destino a cada uno: fila de `.ai/BACKLOG.md` (por defecto) o
   fase de corrección (si la persona lo decide). Nunca crea la fase.
6. **Entrega:** rama `phase/<NN-slug>/test-<fecha>` (modo épica) o `phase/<NN-slug>/<FF>-evidence` (modo fase) desde `main`
   tras `git fetch`; commit `chore(planning): test epic <NN>` (o `chore(phase-<NN>-<FF>): evidence`), push, `gh pr create` y
   `bin/signoff.sh`, sin mergear (mismo cierre que `/review-epic`). No bloquea ninguna fase ni el cierre de la épica.
**Prohibido:** lanzar emulador/`eas`, marcar `[entorno]`, tocar código, cambiar `Estado`, mergear.

**Formato `.ai/epics/<NN-slug>/evidence/test-session-<AAAA-MM-DD>.md`:**
```
# Prueba de la épica <NN-slug> — <fecha>
- Quién: <persona> · Cuándo: <fecha y hora> · Entorno: <staging|local|dispositivo+SO>
- Commit/build: <sha de main o perfil EAS + id de build>
- Resultado: <n ok / n fallos / n observaciones> de <total>
## Pasos
1. <paso> → Ok
2. <paso> → Falla: <motivo> · Error: <texto o captura> · Destino: BACKLOG B-<n> | fase de corrección
3. <paso> → Observación: <texto>
```
Una línea por paso. Con varias sesiones el mismo día, sufijo `-2`.

**Qué va a BACKLOG:** cada falla y cada observación que la persona quiera conservar, con origen
`/test-epic <NN-slug>, paso <n>`, el error y la causa probable; el formato de fila es el que ya usa `/review-epic`.

## Coste de contexto

Medido con `core/bin/measure-context.sh` sobre una instalación limpia de laravel, añadiendo bajo `/review-epic` la fila
`| Probar a mano una épica cerrada, guiado por la IA | `/test-epic <NN-slug>` | `.claude/skills/test-epic/SKILL.md` |` (117 caracteres):

| Sesión | Hoy | Con la fila | Línea base | Sobre la base |
|---|---|---|---|---|
| cualquiera | 4921 | 5038 | 4893 | +2,96 % (límite 3 %: 5039) |
| ejecutor (laravel) | 54937 | 55054 | 54775 | +0,5 % |

La skill en sí no se mide (la lee una sesión propia, como `review-epic`). Quedan 2 caracteres de margen: el paso 1a **debe**
subir la línea base (`cualquiera`, y `ejecutor` de los tres stacks) en el mismo PR con su explicación, o acortar la fila.
El puntero de `phase/SKILL.md` (una línea) y los cambios de `plan-*`/`cierre.md` hay que medirlos en 1b: `plan-fase` y
`ejecutor` los leen.

## Archivos y permisos

**`core/` (1a):** `.claude/skills/test-epic/SKILL.md` (nuevo); `core.json` (lista de archivos); `CLAUDE.md` (fila);
`README.md` (árbol de skills, líneas 98-99); `tests/structure.sh` (sección 10: `explorer`; comprobaciones de la skill al
estilo de run-epic); `tests/context-baseline.txt`; `core/CHANGELOG.md`.
**`core/` (1b):** `phase/SKILL.md` (puntero), `phase/cierre.md` §Evidencia humana, `plan-phase/SKILL.md` (`[humano]` sólo
terceros/entorno, casilla numerada), `plan-epic/SKILL.md` (la prueba propia no es fase), plantilla de runbook nueva (ruta a
fijar junto a las demás plantillas), `bin/check-docs.sh` sólo si se decide que rechace la fase de prueba propia (a evaluar).
**Permisos de los tres stacks: ninguno nuevo.** Escribir en `evidence/` y `.ai/BACKLOG.md` ya está en `allow`; `guard-write.sh`
no los bloquea; las ramas `phase/*`, `git push origin phase/*`, `gh pr create` y `sh bin/signoff.sh` ya están permitidos.
Por eso la rama usa el prefijo `phase/` (un `chore/…` no estaría permitido). `Edit(./.claude/settings.json)` está en `deny`:
si el paso 1 descubre un permiso que falte, lo añade el Tech Lead. Cada stack sólo sube versión y CHANGELOG.

## Versiones y PRs

| PR | Contenido | Versiones |
|---|---|---|
| 1a | Skill `/test-epic` en ambos modos, fila de `CLAUDE.md`, `tests/`, línea base | core 2.62.0 (skill nueva = minor) · expo 1.21.0 · laravel 3.28.0 · nextjs 5.6.0 (compat con core; a confirmar contra el rango de cada `stack.json`) |
| 1b | Contrato `[humano]`: `plan-*`, `cierre.md`, runbook, puntero en `phase/SKILL.md` | core 2.63.0 · stacks sólo si cambian sus reglas |

1a es aditivo y puede ir solo; 1b cambia cómo se planifica, por eso va después y con la skill ya instalada. Una sesión por PR.
Al cerrar 1b se comentan y cierran #350 y #341.

## Registro

- (6 de diciembre de 2026) Plan abierto desde `/kit-feedback`; sin diseño todavía. Una fase por sesión: el diseño va en otra.
- (6 de diciembre de 2026) **Paso 0 hecho:** diseño completo en este documento (decisiones 1, 2, 4 y 5 de la persona; coste de
  contexto medido; reparto en dos PR). Sin código ni cambios en `core/` ni `stacks/`. Pendiente de confirmar en el PR: si
  `ESPERA_EVIDENCIA` desaparece del todo o queda sólo para terceros.
