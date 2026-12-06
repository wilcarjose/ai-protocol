# Plan test-epic — la prueba manual de una épica, guiada por la IA

> **Origen:** #350 (la épica cuyo último paso es probar a mano se planifica como fase `[humano]` y cierra en
> `ESPERA_EVIDENCIA`) y #341 (la validación en Android de `base-app` 08/10 se hizo con la IA, bloque a bloque). Se agrupan:
> el contrato de las fases `[humano]` y la skill nueva se diseñan juntos. Los dos siguen abiertos.
> **Base:** núcleo 2.61.1. **Sesión de diseño:** una, sin código; el resultado va a este documento antes de implementar.

## Estado

| Paso | Contenido | Estado |
|---|---|---|
| 0 | Diseño: contrato de las fases `[humano]` y forma de `/test-epic` (decisiones de abajo) | **hecho** (6 dic 2026) |
| 1a | PR A: la skill `/test-epic` (aditivo) | **hecho** (6 dic 2026, core 2.62.0) |
| 1b-i | PR B-i: prepara la retirada, aditivo (core 2.63.0): avisos, receta de salida y plantilla de runbook | **hecho** (7 dic 2026, #360) |
| 1b-ii | PR B-ii: la retirada en sí (core 3.0.0; `plan-*`, `cierre.md`, scripts, tests, stacks) | **hecho** (7 dic 2026, #361, core 3.0.0; #350 y #341 cerrados) |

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

1. **`ESPERA_EVIDENCIA` se suprime del todo (decidido).** Segunda respuesta de la persona: «quiero suprimir ESPERA_EVIDENCIA
   del todo». Desaparecen el estado, `STATE.md §Esperando evidencia`, el PR en borrador por evidencia pendiente y la vuelta con
   `/phase <epica> <FF>` para aportarla. Ninguna fase queda esperando: cierra `HECHA` con sus criterios automáticos. La
   prueba funcional propia sale de la épica y se hace con `/test-epic`. Lo que antes esperaba evidencia se reparte (ver
   §Contrato nuevo): terceros → casilla del Criterio de cierre de la épica; imposible en este entorno → paso de `/test-epic` y
   fila de BACKLOG.
2. **Casilla (decidido).** Ya no hay casillas `[humano]` de fase. Si el Criterio de cierre de la épica tiene una casilla que la
   sesión de prueba cubre, la skill pregunta «¿marco la casilla?» y, con un sí expreso, la marca anotando quién y cuándo; la IA
   no marca nada por su cuenta. La casilla de un tercero la marca quien aporta su evidencia (regla de hoy, `cierre.md`).
3. **Épica ya cerrada sin pruebas (recomendación del diseño).** La skill sólo corre si la invocan; `STATE.md` no avisa (no
   tiene sección de épicas cerradas y crecería, `archive-memory.sh` lo recorta). Mismo criterio que `/review-epic`: la épica
   sin `evidence/test-session-*.md` es la que falta por probar, se deduce, no se anota.
4. **App en local (decidido).** La skill no lanza emulador ni `eas build` (`stacks/expo/.ai/rules/plataforma.md`, `eas *`
   denegado): da a la persona las órdenes exactas de `docs/runbooks/release.md` y sigue con los pasos. Staging/preview desde el
   dispositivo es el caso normal.
5. **Una skill, un solo modo (decidido; el segundo modo cae con la decisión 1).** `/test-epic <NN-slug>`. Sin fases en espera,
   no hay `/test-epic <NN-slug> <FF>`. `phase/SKILL.md` no gana puntero: pierde las líneas de `ESPERA_EVIDENCIA`.
6. **Contexto (medido).** Ver §Coste de contexto: +117 caracteres en la sesión «cualquiera», por la fila de `CLAUDE.md`.

## Contrato nuevo (sin `ESPERA_EVIDENCIA`)

- **Estados de fase.** Se retira `ESPERA_EVIDENCIA`. Una fase sólo está pendiente, en curso o `HECHA`. `[humano]` deja de ser
  casilla de fase y `check-docs`/`check-plan` pasan a rechazarla en cualquier fase (aviso claro que remite a esta sección).
- **Prueba funcional propia** (API, web o app): ya no se planifica. La épica cierra con sus criterios automáticos y se prueba
  con `/test-epic <NN-slug>` cuando la persona quiera; no bloquea nada.
- **Evidencia de un tercero** (revisión legal, proveedor): se planifica como casilla del **Criterio de cierre de la épica**,
  con quién la aporta y dónde se pega. Esa vía ya existe (`cierre.md`, punto 5: «una evidencia que llega tarde»): la marca quien
  la cumple y, si era la última, cierra la épica en ese commit. Las fases cierran `HECHA` sin esperarla. Coste asumido: la
  épica queda `EN_CURSO` hasta que llega; `/run-epic` ya no deja PR en borrador por ello.
- **`[entorno]`** (lo que este servidor no puede comprobar, p. ej. emulador sin KVM): deja de ser casilla de fase. El Paso A lo
  declara en RESULTADOS como «No verificado aquí: <qué>», con fila de BACKLOG; `/test-epic` lo incluye como paso de la sesión.
- **Runbook.** Plantilla nueva (hoy no existe; sólo `docs/runbooks/release.md` con §Pasos por fase): lista numerada
  `n. <qué se hace> → <qué debe verse>`, entorno y hueco «Error observado» por paso. Es el guion que `/test-epic` lee.
- **Validación guiada (#341)** pasa íntegra a `/test-epic`: bloques con contador `n/total`, respuestas
  `1 Ok, 2 Ok, 3 Falla: motivo`, confirmación de entorno reutilizado («Sí»), respuestas guardadas conforme llegan, contraste
  con el código de cada fallo y escritura final de una vez.

## Forma de `/test-epic`

Frontmatter como `/review-epic`: `name`, `description` (una línea), `argument-hint: "<NN-slug>"`,
`disable-model-invocation: true`. Tamaño previsto 7-9 000 caracteres (`review-epic`: 8 984). Búsquedas a `explorer`.

**Pasos:**
1. **Qué lees:** Objetivo del epic-plan, criterios y RESULTADOS de cada fase, runbook si hay, commit/build de `main` y entorno
   (staging, local o dispositivo). Con `Ejecución: run-epic`, también el PR único; los «No verificado aquí» de RESULTADOS son pasos. Sin épica `CERRADA`, ni `EN_CURSO` con todas
   las fases `HECHA`: avisa y para.
2. **Guion:** lista numerada de pasos con su criterio observable, agrupada en bloques (pantalla/flujo/endpoint). Para cada
   bloque enseña qué cambió y qué debería verse antes de preguntar (ponerse al día).
3. **Entorno:** pregunta una vez quién prueba, dónde y qué build/commit; si hay sesión anterior en `evidence/`, ofrece repetir.
   En app local, da las órdenes del runbook y espera a la persona.
4. **Bucle:** por bloque, `AskUserQuestion` con pasa / falla / observación; en falla pide el error. Anota cada respuesta en
   un borrador en `evidence/` (se sobrescribe, nunca se pierde lo respondido).
5. **Fallos:** contrasta con el código (causa probable) y propone destino a cada uno: fila de `.ai/BACKLOG.md` (por defecto) o
   fase de corrección (si la persona lo decide). Nunca crea la fase.
6. **Entrega:** rama `phase/<NN-slug>/test-<fecha>` desde `main`
   tras `git fetch`; commit `chore(planning): test epic <NN>`, push, `gh pr create` y
   `bin/signoff.sh`, sin mergear (mismo cierre que `/review-epic`). No bloquea ninguna fase ni el cierre de la épica.
**Prohibido:** lanzar emulador/`eas`, marcar nada sin confirmación expresa, tocar código, cambiar `Estado`, mergear.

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
La retirada de 1b **baja** el contexto del ejecutor (`phase/SKILL.md` y `STATE.md` pierden las líneas de espera): hay que
medirlo y bajar la línea base (el test avisa si baja más de un 3 %). Podría compensar el +117 de la fila.

## Archivos y permisos

**`core/` (1a):** `.claude/skills/test-epic/SKILL.md` (nuevo); `core.json` (lista de archivos); `CLAUDE.md` (fila);
`README.md` (árbol de skills, líneas 98-99); `tests/structure.sh` (sección 10: `explorer`; comprobaciones de la skill al
estilo de run-epic); `tests/context-baseline.txt`; `core/CHANGELOG.md`.
**`core/` (1b), retirar `ESPERA_EVIDENCIA` (21 apariciones en `check-docs.sh`, 12 en `close-phase.sh`, 7 en `check-plan.sh`):**
`phase/SKILL.md` (6), `phase/cierre.md` §Evidencia humana (9; el Cierre de épica queda con el punto de la casilla tardía),
`plan-phase/SKILL.md`, `plan-epic/SKILL.md`, `run-epic/SKILL.md` y `run-epic/fase.md`, `close/SKILL.md`, `review/SKILL.md`,
`.ai/STATE.md` (§Esperando evidencia), `.ai/WORKFLOW.md`, `.claude/agents/reviewer.md`, `.github/pull_request_template.md`,
`bin/check-docs.sh`, `bin/check-plan.sh`, `bin/close-phase.sh`, plantilla de runbook nueva, `core/CHANGELOG.md`. Tests:
`tests/lib.sh` y `tests/run.sh` (casos de espera: se borran o pasan a comprobar el rechazo de `[humano]`/`[entorno]`).
`docs/guia.md`, `docs/modos.md` y `README.md` se actualizan; los `docs/plan-*.md` históricos no se tocan.
**Stacks (1b), sí tocan:** `stacks/*/.ai/templates/phase.template.md` (los tres, quitan `[humano]`/`[entorno]`) y
`stacks/expo/.ai/rules/tests.md:43-44` (lo de teléfono/emulador deja de ser casilla `[humano]` y pasa a `/test-epic`).
**Proyectos ya instalados:** una fase en `ESPERA_EVIDENCIA` al actualizar queda huérfana: `check-docs` debe decir cómo salir
(pasarla a `HECHA` y su evidencia a casilla de épica o a BACKLOG); lo resuelve el 1b y lo avisa el CHANGELOG (cambio rompedor).
**Permisos de los tres stacks: ninguno nuevo (en 1a y 1b).** Escribir en `evidence/` y `.ai/BACKLOG.md` ya está en `allow`; `guard-write.sh`
no los bloquea; las ramas `phase/*`, `git push origin phase/*`, `gh pr create` y `sh bin/signoff.sh` ya están permitidos.
Por eso la rama usa el prefijo `phase/` (un `chore/…` no estaría permitido). `Edit(./.claude/settings.json)` está en `deny`:
si el paso 1 descubre un permiso que falte, lo añade el Tech Lead. Los stacks sólo suben versión y CHANGELOG, más lo de 1b.

## Versiones y PRs

| PR | Contenido | Versiones |
|---|---|---|
| 1a | Skill `/test-epic`, fila de `CLAUDE.md`, `tests/`, línea base | core 2.62.0 (skill nueva = minor) · expo 1.21.0 · laravel 3.28.0 · nextjs 5.6.0 (compat con core; a confirmar contra el rango de cada `stack.json`) |
| 1b | Retirada de `ESPERA_EVIDENCIA` y de `[humano]`/`[entorno]` de fase (skills, scripts, plantillas, tests, docs) | core 3.0.0 (cambio rompedor: el estado y la casilla desaparecen) · expo, laravel y nextjs: major o minor según su `stack.json`; a decidir en 1b |

1a es aditivo y puede ir solo; 1b es rompedor y es grande (scripts, tests y tres stacks): va después, con la skill ya instalada, y es candidato a partirse en 1b-i (scripts y tests aceptan ambos mundos) y 1b-ii (retirada) si pasa de las 2 min o del tamaño revisable. Una sesión por PR.
Al cerrar 1b se comentan y cierran #350 y #341.

## Registro

- (6 de diciembre de 2026) Plan abierto desde `/kit-feedback`; sin diseño todavía. Una fase por sesión: el diseño va en otra.
- (6 de diciembre de 2026) **Paso 0 hecho:** diseño completo en este documento (decisiones 1, 2, 4 y 5 de la persona; coste de
  contexto medido; reparto en dos PR). Sin código ni cambios en `core/` ni `stacks/`. 
- (6 de diciembre de 2026) Decisión de la persona: `ESPERA_EVIDENCIA` se suprime del todo. Rediseñados: decisiones 1, 2 y 5,
  contrato, modo único de `/test-epic`, archivos, stacks afectados y 1b rompedor (core 3.0.0).
- (6 de diciembre de 2026) **Paso 1a hecho:** skill `/test-epic`, fila de `CLAUDE.md`, `core.json`, README, `tests/structure.sh`, línea base y CHANGELOG, core 2.62.0. Los stacks no suben versión: su rango `>=2.60.0 <3.0.0` ya admite 2.62.0 y no cambia ningún archivo suyo (como en core 2.61.1). Línea base: cualquiera 5038 (+3,0 %), ejecutor 55054/57022/59555. `tests/run.sh` y `structure.sh` en verde (la suite completa tarda ~4 min en este VPS, por encima de las 2 min; la CI la corre). Sin tocar `ESPERA_EVIDENCIA` (1b).
- (6 de diciembre de 2026) **Paso 1b-i hecho (core 2.63.0, aditivo):** corte acordado con el conteo de un explorer (hoy
  `ESPERA_EVIDENCIA`: check-docs 17, close-phase 10, check-plan 7; el plan decía 21/12/7). Hecho: `check-docs.sh` avisa por
  cada fase en `ESPERA_EVIDENCIA` o con casillas `[humano]`/`[entorno]` y dice cómo salir; `check-plan.sh` P10 avisa de las
  casillas; los avisos se imprimen pero **no cuentan con `--strict`** (si contaran, romperían la fixture y las CI de los
  proyectos antes de 3.0.0); plantilla `docs/runbooks/test-epic.template.md` (en `core.json`, enlazada desde `/test-epic`);
  `plan-phase` y `plan-epic` marcan las casillas en desuso; CHANGELOG 2.63.0; tests nuevos en `tests/run.sh`
  (test_run_epic_contract) y `tests/structure.sh`. Stacks sin tocar y sin subir (rango `>=2.60.0 <3.0.0`); sin permisos
  nuevos. Línea base: plan-fase 72258→72476 (+0,3 %), el resto igual: no se actualiza. Verificado en local: `structure.sh`
  y, con una copia de `run.sh` limitada, guardian_cases + check_plan + run_epic_contract en laravel (~110 s); la suite
  completa y los e2e, a la CI.
  **Queda para 1b-ii (core 3.0.0):** `close-phase.sh` (argumento, puntero, PR borrador, cuerpo «espera»), quitar el estado
  de `check-docs.sh` y su §Esperando evidencia y pasar los avisos a error, P10 a rechazo, borrar los casos 1e/2w/2x/2y/2z y la
  fixture de espera (2h y p10 pasan a rechazo), skills (`phase`, `cierre.md`, `run-epic`, `close`, `review`, `reviewer.md`),
  `STATE.md`, `WORKFLOW.md:111`, `pull_request_template.md`, tres `phase.template.md` y `expo/.ai/rules/tests.md:43-44`
  (stacks suben versión y rango de core), `README.md`, `docs/guia.md`, `docs/modos.md`, línea base a la baja y cierre de
  #350 y #341. Nota: el 1a no subió los stacks (el plan preveía expo 1.21.0, etc.); esa fila ya no aplica.
- (7 de diciembre de 2026) **Paso 1b-ii hecho (core 3.0.0, rompedor):** lista previa de un explorer (117 líneas en 21 archivos).
  Hecho: `close-phase.sh` sin `ESPERA_EVIDENCIA` (argumento, puntero, PR en borrador, `§Esperando evidencia` y la sección
  «Evidencia pendiente» del cuerpo del PR, que quedaba siempre vacía); `check-docs.sh` sin el estado ni su sección, con
  `ESPERA_EVIDENCIA` y `[humano]`/`[entorno]` de fase como **error** con la salida (fases huérfanas); `check-plan.sh` P10
  rechaza las casillas; skills (`phase`, `cierre.md` sin §Evidencia humana, `run-epic` sin su cola, `close`, `review`,
  `reviewer`, `plan-phase`, `plan-epic`), `STATE.md`, `WORKFLOW.md`, `pull_request_template.md`, tres `phase.template.md`,
  `expo/.ai/rules/tests.md`, README, `docs/guia.md` y `docs/modos.md`. Tests: fixture con la fase 02 `HECHA`; borrados 1e, 7e,
  2y y 2z; 2h, 2w, 2x y P10 comprueban el rechazo; el caso de aviso del 1b-i comprueba el error. Versiones: core 3.0.0; expo
  2.0.0, laravel 4.0.0 y nextjs 6.0.0 (rango de core `>=3.0.0 <4.0.0`; mayor porque ya no valen con un core 2.x). Sin permisos
  nuevos. **Decisión del diseño del 1b-ii:** las fases ya `HECHA` con casillas `[humano]`/`[entorno]` marcadas no se miran (es
  historia y rompería todas las CI de los proyectos al subir); el error es para las abiertas, como el aviso del 1b-i.
  Línea base: ejecutor laravel 54542 (−0,9 %), nextjs 56510, expo 59043; cualquiera 5038: dentro del 3 %, no se actualiza.
  Verificado en local: `structure.sh` y una copia limitada de `run.sh` (laravel: guardián, check-plan, run-epic contract,
  close, archive, phase-context, incremental); la suite entera y los e2e, a la CI.
- (7 de diciembre de 2026) #361 fusionado; #350 y #341 comentados y cerrados. Plan completo. Los stacks (expo 2.0.0, laravel 4.0.0, nextjs 6.0.0) los actualiza el Tech Lead en los proyectos instalados.
