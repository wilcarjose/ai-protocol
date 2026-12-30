---
name: review-epic
description: Revisa una épica CERRADA en una sesión nueva — si cumplió su Objetivo, cómo se ejecutó y qué hay que ajustar — y deja cada hallazgo con destino. Lo lanza la persona tras el cierre; no la ejecuta la sesión que hizo las fases.
argument-hint: "[<NN> | <NN-slug>]"
disable-model-invocation: true
---

# /review-epic — revisar una épica cerrada

Argumentos: `$ARGUMENTS`. Una épica (`NN` o `NN-slug`, como se llama su carpeta en `.ai/epics/`) o nada, y entonces
la `CERRADA` más reciente de `.ai/STATE.md §Mapa de fases` que no tenga «## Revisión de la épica». Si no hay
ninguna, dilo y para.

La épica tiene que estar `CERRADA` en su epic-plan. Si está `EN_CURSO` o `SIN_EMPEZAR`, dilo y para: lo que falta
por hacer lo dicen sus fases, no una revisión. Si el número no corresponde a ninguna carpeta, o a más de una,
pregunta cuál.

`/review` mira el diff de **una** fase. Esta mira la épica entera y contesta lo que ninguna fase ve: si el
**Objetivo** se cumplió de verdad (el «Criterio de cierre» sólo prueba lo que alguien escribió como comando), si las
fases encajan entre sí y cómo trabajó la ejecución. No bloquea el cierre: es lo que decide qué hacer después.

**Sesión nueva, sin contexto de ejecución.** Si esta sesión ejecutó o planificó fases de la épica, dilo y para: la
revisión tiene que poder contradecir lo que se pretendía. Sólo lees; escribes en el epic-plan, en `.ai/BACKLOG.md`,
en `.ai/PROTOCOL.md`, en `.ai/STATE.md` (sólo si se elige la opción **a)** de §4) y en el archivo de los tokens (§5), y nada más. **No arreglas ni planificas**: arreglar es una fase y planificar es `/plan-epic`.

## 1. Qué lees

1. El epic-plan entero y, de `.ai/DOMAIN.md`, las decisiones que cita.
2. De cada fase: la cabecera, los entregables, las «Preguntas abiertas», el RESULTADO (lo que dice que hizo) y sus
   «Revisión» (qué bloqueó cada una y cuántas vueltas hizo). La evidencia de `.ai/epics/<NN-slug>/evidence/` sólo
   cuando una afirmación del RESULTADO se contrasta con ella.
3. Las filas de `.ai/BACKLOG.md` y `.ai/archive/BACKLOG.md` cuyo hallazgo cita una fase de la épica.
4. El código: `git log --oneline --grep='(phase-<NN>-'` da los commits de la épica, y `git diff --stat <padre del
   primer chore(phase-<NN>-<FF>): start>..<HEAD>` su alcance. Con `Ejecución: run-epic` (fusionada con squash en un
   solo commit), no existe `chore(phase-<NN>-<FF>): start`: localiza el commit del squash (p. ej.
   `git log --oneline -- .ai/epics/<NN-slug>/epic-plan.md`, o el posterior a `plan epic <NN>`) y usa
   `git diff --stat <squash>^..<squash>`. Lo que se contrasta se lee en el repo, no en el
   RESULTADO (`.ai/WORKFLOW.md §El ciclo obligatorio`, la regla del `grep`). Para barridos iniciales de `.ai/BACKLOG.md`
   (filas abiertas/diferidas), `FEATURES.md` o búsquedas transversales de símbolos (conteos, usos en muchos archivos),
   usa el subagente `explorer` (Haiku / `flash_lite`, en paralelo si son independientes) antes de hacer `grep`/`read_file`
   masivos en el hilo principal; si ya conoces 1–3 archivos exactos, léelos directo. Lo que escribe o ejecuta en una copia
   va a `medidor` (Sonnet / `flash`), nunca a `general-purpose`.

## 2. Qué comprobar

Cada hallazgo cita la evidencia (archivo y fragmento, o un comando y su salida); sin ella, no se escribe.

1. **Objetivo.** Parte el «Objetivo» en las afirmaciones que contiene y, de cada una, di si el repo la cumple
   (`cumple` · `parcial` · `no`), con la prueba que **tú** ejecutaste o leíste. Las del «Por qué ahora» también:
   si la ventana que justificó la épica sigue abierta, no cumplió.
2. **Criterio de cierre.** Corre `bash bin/verify.sh --all` y cita el recuento de tests de **su salida**, no el de un
   sello: sin `--all`, si desde el último verde sólo cambiaron documentos, reutiliza el sello y no corre un test. Si el
   stack tiene suite E2E, córrela entera aquí (las fases sólo corrieron sus specs) y cita el recuento. Cada casilla marcada: ¿su salida prueba lo que dice o sólo que un comando pasó? Un
   criterio que se cumplió sin acercar el Objetivo es un hallazgo sobre el plan, no sobre la ejecución.
3. **Fronteras.** «Fuera de alcance» respetado, y el «Contrato HTTP» y las «Migraciones» como la épica declaró
   (`git diff` de rutas, verbos, campos y migraciones).
4. **Coherencia entre fases.** Lo que una fase por separado no ve: lo mismo hecho dos veces o de dos maneras, una
   decisión que una fase posterior contradice, código o documentación que una fase dejó huérfano, un nombre que
   `.ai/project/GLOSSARY.md` no recoge.
5. **Ejecución.** Sólo hechos del repo: fases que acabaron `BLOQUEADA` o `VERIFICACION_ROJA` y por qué; STOP & ASK y
   su causa; bloqueantes de `/review` que se repiten entre fases (la señal de que el plan o una regla no los
   evitaba); archivos fuera de los «Archivos» de la fase; filas que la épica abrió en `.ai/BACKLOG.md` y de qué tipo;
   y lo que costó cada fase, de la primera línea de cada `evidence/*-tokens.txt`.
6. **Lo que se pudo hacer mejor.** Para el plan (un corte de fases, un criterio, un riesgo que no se previó), para
   el código y para el proceso.

## 3. Qué escribes

En el epic-plan, al final, la sección «## Revisión de la épica» (créala; si ya hay una, la nueva va debajo y la
anterior no se borra):

```markdown
## Revisión de la épica

**Revisión <n> · <AAAA-MM-DD> · `<base corto>..<HEAD corto>` · <veredicto>**

Veredicto: `CUMPLIDA` (el Objetivo se cumple y nada pide acción) · `CON AJUSTES` (se cumple, pero hay algo que
corregir) · `NO CUMPLIDA` (una afirmación del Objetivo no se cumple).

Comprobado: <las afirmaciones del Objetivo, las casillas del criterio de cierre, las fases leídas y los comandos
que ejecutaste>.

| Afirmación del Objetivo | Estado | Evidencia |
|---|---|---|

- **A1** · `<archivo>` — <qué hay que corregir, en una frase>. Evidencia: <…>. Destino: <ver §4>.
- **M1** · <mejora que ninguna regla exige>. Destino: <ver §4>.
- **P1** · <lo que estorbó del proceso>. Destino: <ver §4>.
```

**A** (ajuste) es lo que impide dar por cumplido el Objetivo o rompe una frontera; **M** (mejora) es código o plan
que se puede dejar mejor; **P** (proceso) es lo que estorbó del protocolo, no del código. Un solo ajuste no hace
`NO CUMPLIDA`: eso es una afirmación del Objetivo en `no`.

## 4. Que nada quede en el aire

Ningún hallazgo se cierra sin un destino. La IA propone y **la persona decide**:

- **A y M** → una fila de `.ai/BACKLOG.md` (columnas y reglas en su cabecera), con «Revisión de la épica `<NN>`
  `<id>`:» al principio del Hallazgo. `Destino` queda en `—`: la épica de corrección todavía no existe, y
  `bin/check-docs.sh` rechaza un `Destino` que no tiene carpeta. El destino real lo pone `/plan-epic`.
  Un hallazgo que no merece fila (ya cubierta, o el Tech Lead la descarta) se queda en la revisión con
  «Destino: descartado — <motivo>».
- **P** → una fila de `.ai/PROTOCOL.md` (`De: revisión de la épica <NN>`), con el archivo, la sección y el cambio
  propuestos (`.ai/PROTOCOL.md`, cabecera). Si sirve a todo proyecto con el kit, su alcance es `núcleo`.
- Una fila sin consumidor hoy se escribe `diferido — <condición observable>`, no `abierto`.

**Después, pregunta** si quieren una **épica de corrección** y no sigas hasta que respondan. Presenta:

1. Los hallazgos A y M ordenados, con tu recomendación de cuáles entran: **todos los A** (son el Objetivo sin
   cumplir) y los M que comparten área o archivos con ellos. Un M sin relación con los A puede esperar a la
   siguiente épica de producto.
2. Las filas abiertas sin `Destino` del backlog tras escribir las tuyas, y si pasan de **25**
   (`.claude/skills/plan-epic/SKILL.md §Épica`, triaje): entonces la siguiente épica es de corrección sin que nadie lo
   decida, y la pregunta es sólo qué entra.
3. Las opciones: **a)** épica de corrección ahora (en una sesión nueva: `/fix-epic <NN-slug>` para planificarla y
   ejecutarla en un solo PR, o `/plan-epic` si quieres revisar primero el PR de planificación);
   **b)** que los hallazgos esperen a la siguiente épica, cada uno con su `Destino` cuando se planifique; **c)**
   descartar alguno, con su motivo.

Anota la respuesta de la persona en una línea al final de la revisión (`Decisión (<fecha>): <opción y motivo>`).
Si elige la opción **a)**, anota además en `.ai/STATE.md §Bloqueo activo` que el siguiente paso es planificar la épica de
corrección de `<NN-slug>` (con los `#` de `.ai/BACKLOG.md` creados), **conservando `**Ninguno.**` delante** si no hay
decisiones bloqueantes y **sin citar ids `D<n>`** (`bin/check-docs.sh` lo comprueba; `close-phase.sh` lo regenera en el
siguiente cierre).
Si el veredicto es `NO CUMPLIDA`, la opción **b)** sólo vale si la persona acepta expresamente el Objetivo sin cumplir.

## 5. Cierre

Dices en cinco líneas: el veredicto, cuántos A, M y P, qué decidió la persona y el siguiente paso (con la opción **a)**,
el comando `/fix-epic <NN-slug>` sugerido para planificar y ejecutar la corrección en una sola sesión, o `/plan-epic` si prefiere PR de planificación separado; si no, nada). Antes
del commit, `sh bin/session-tokens.sh --out .ai/epics/<NN-slug>/evidence/review-epic-tokens.txt`
(suelta), que entra en él; lo que imprime es la línea de los tokens en el chat, sin releer el `.txt`. Después, sin
preguntar, la **entrega** de `.claude/skills/plan-epic/SKILL.md §Antes de dar la épica por lista`
(paso 7): rama desde `main`, el commit `chore(planning): review epic <NN>` con la revisión, el backlog, el protocolo y,
si se eligió la opción **a)**, `.ai/STATE.md`
(`epic-<NN>` no es un ámbito registrado y el gate «protocolo» lo rechaza), push, `gh pr create` y `sh bin/signoff.sh`
suelta, sin mergear; el título del PR sí puede ser `docs(epic-<NN>): review`. Si el proyecto declara «Planificación:
revisar antes de commitear», o `signoff.sh` se deniega, rige lo que dice ese paso.

**Prohibido** modificar el «Criterio de cierre», marcar o desmarcar sus casillas, cambiar el `Estado` de la épica o
tocar una fase: una épica `CERRADA` se corrige con una fase nueva, no reabriéndola.
