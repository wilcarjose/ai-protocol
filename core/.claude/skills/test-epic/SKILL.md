---
name: test-epic
description: Guía a la persona por la prueba manual de una épica cerrada, bloque a bloque, y deja el resultado en evidence/ y lo que falla en el backlog. Lo lanza la persona cuando quiere probar; no bloquea ninguna fase ni el cierre.
argument-hint: "<NN-slug>"
disable-model-invocation: true
---

# /test-epic — probar a mano una épica cerrada, guiado por la IA

Argumentos: `$ARGUMENTS`. Una épica, como se llama su carpeta en `.ai/epics/` (`NN-slug`). Sin argumento, o si el número no
corresponde a ninguna carpeta, o a más de una, pregunta cuál.

La prueba funcional propia (API, web o app) **no es una fase**: la épica cierra con sus criterios automáticos y esta skill
es la prueba, cuando la persona quiera. **No bloquea nada**: ni una fase, ni el cierre de la épica. La IA pregunta y anota;
**la persona prueba y decide**. Sirve igual a una API (endpoints), a una web (pantallas) y a una app (dispositivo).

Sólo escribes en `.ai/epics/<NN-slug>/evidence/`, en `.ai/BACKLOG.md` y, con un sí expreso (§5), en una casilla del
«Criterio de cierre». Nada de código, ni del `Estado`, ni de las fases.

## 1. Qué lees

La épica tiene que estar `CERRADA`, o `EN_CURSO` con todas sus fases `HECHA`. Si no, dilo y para: lo que falta lo dicen sus
fases, no una prueba.

1. El epic-plan: el **Objetivo** y el «Criterio de cierre».
2. De cada fase: los criterios de aceptación y el RESULTADO (lo que dice que hizo). Los «No verificado aquí: <qué>» del
   RESULTADO son pasos de la sesión: lo que el servidor no pudo comprobar.
3. El runbook, si hay: `docs/runbooks/` (en una app, `release.md §Pasos por fase`). Su lista `n. <qué se hace> → <qué debe
   verse>` es el guion (plantilla: `docs/runbooks/test-epic.template.md`).
4. Con `Ejecución: run-epic`, también el PR único de la épica (`gh pr view`).
5. El commit de `main` (`git fetch` y `git rev-parse --short origin/main`) y, en una app, el perfil de build que se prueba.
6. `evidence/test-session-*.md`, si ya hay: la sesión anterior y sus fallos.
7. `.ai/rules/tests.md`, para las comprobaciones locales y particularidades del stack (red, colas, consola, dispositivo).

Las búsquedas ruidosas (qué cambió en una ruta, si algo existe) van al subagente `explorer`, con preguntas cerradas; lo que haya que ejecutar en una copia, a `medidor`, nunca a `general-purpose`.

## 2. El guion

Arma una lista **numerada** de pasos, cada uno con su criterio observable (`<qué se hace> → <qué debe verse>`), agrupada
en **bloques** (una pantalla, un flujo o un endpoint). Parte del runbook si existe; si no, de los criterios y del Objetivo.
Añade los pasos de «No verificado aquí». Un paso sin algo observable no es un paso: reescríbelo o déjalo fuera.

- **Conteo exacto:** cuenta explícitamente la lista numerada antes de anunciarla (nunca estimes de memoria) y enseña la lista
  entera a la persona antes de empezar, con el total exacto (`n` pasos en `b` bloques).
- **Pasos opcionales:** marca como `(opcional — Omitir)` desde el inicio los pasos que no son obligatorios para completar la
  sesión (p. ej. comprobaciones de accesibilidad con lector de pantalla), dejando claro que la persona puede responder
  `Omitir` sin bloquear el bloque.

## 3. Paso 0 — Entorno y preparación

1. **Detección previa (sólo lectura, antes de preguntar):** comprueba el estado local antes de preguntar a la persona
   (contenedores o servicios activos como `docker ps`, estado de migraciones, puertos en escucha y si existe `.env`, **sin
   leerlo**), aplicando también las comprobaciones previas que indique `.ai/rules/tests.md`.
2. **Nunca leas `.env` ni archivos con secretos:** si necesitas parámetros de conexión o de entorno para preparar la prueba
   (host, puerto, base de datos, usuario…), pide a la persona sólo las variables no sensibles o dale una orden ya filtrada
   que excluya contraseñas, claves y tokens.
3. **Entorno con opciones por defecto:** pregunta **una vez**, con `AskUserQuestion`: quién prueba, dónde (`staging`, `local`
   o dispositivo con su SO) y qué build o commit. Propón un valor por defecto inferido de la detección previa o de la última
   sesión en `evidence/` para que la persona pueda confirmarlo con un solo «Sí».
4. **Arranque local:** si la persona prueba en local y el entorno no está listo, dale un «Paso 0» conciso con las órdenes
   exactas para levantar base de datos/servicios, migraciones, servidor local, red y cliente (siguiendo `.ai/rules/tests.md`
   y el bloque `## Preparación` del runbook si existe). **App en local:** no lances emulador ni `eas build` (`eas *` está
   denegado y este servidor no tiene dispositivo); da las órdenes exactas de `docs/runbooks/release.md`, espera a que diga
   que la build está lista y sigue. Staging o una build de preview en el dispositivo es el caso normal.
5. **Datos de prueba en tiempo real:** cuando falten cuentas o datos previos, entrega recetas ejecutables en tiempo real
   (p. ej. `curl` o CLI del stack) en lugar de depender de seeders permanentes del repo que pueden haberse quedado obsoletos.
   Si el guion prueba estados vacíos o acceso restringido, incluye cómo crear o usar una cuenta sin permisos o sin rol
   asignado.

## 4. El bucle

Por bloque, y sin saltarte ninguno:

1. **Ponla al día y prepara el bloque.** Di qué cambió en ese bloque (de los RESULTADOS y del diff) y qué debería verse,
   antes de preguntar. Si el bloque necesita datos previos (cuentas con o sin permisos, registros suficientes para probar
   paginación, entidades relacionadas, tokens firmados…), entrega **en este mismo mensaje** la receta o comando exacto en
   tiempo real para crearlos, en lugar de esperar a que la persona se bloquee.
2. **Pregunta** con `AskUserQuestion`, con el contador `n/total` y los pasos del bloque en la pregunta. Mantén el formato
   compacto en una línea: `1 Ok, 2 Ok, 3 Falla: motivo` (y `4 Omitir` en pasos marcados como opcionales). Cada paso es `Ok`,
   `Falla: <motivo>`, `Observación: <texto>` u `Omitir`.
3. **En una falla**, pide el error (texto, o una captura que la persona pega) y el entorno si cambió.
4. **Guarda** lo respondido: reescribe el borrador `evidence/test-session-<fecha>.md` (§6) tras cada bloque. Se sobrescribe,
   así que nunca se pierde lo respondido si la sesión se corta.

Si la persona contesta algo que no encaja con un paso, pregunta; no lo interpretes como `Ok`.

## 5. Los fallos, la consola y la casilla

**Consola del servidor local.** Si se probó en local, antes de cerrar pide o revisa los avisos y errores aparecidos en la
consola del servidor de desarrollo durante la sesión (siguiendo lo que detalle `.ai/rules/tests.md` para el stack).
Clasifica cuáles corresponden a fallos reales o deuda técnica y propón añadirlos a `.ai/BACKLOG.md` en la misma sesión
(origen `/test-epic <NN-slug>, consola`).

**Fallos.** Para cada `Falla` (y cada `Observación` o aviso de consola que la persona quiera conservar), contrasta con el
código: lee el archivo o el diff que lo explica, o pídelo a `explorer`, y escribe la **causa probable** con su evidencia.
Propón un destino y la persona decide:

- **Fila de `.ai/BACKLOG.md`** (por defecto): la fila del formato que ya usa `/review-epic` (columnas y reglas en la cabecera
  del backlog), con origen `/test-epic <NN-slug>, paso <n>` (o `consola`), el error y la causa probable. `Destino` queda en
  `—`; el destino real lo pone `/plan-epic`.
- **Fase de corrección**, si la persona lo decide: la anotas en la sesión. **Nunca la creas**: planificar es `/plan-epic`.

**Casilla.** Si el «Criterio de cierre» tiene una casilla que esta sesión cubre y sus pasos obligatorios salieron `Ok`,
pregunta «¿marco la casilla?». Sólo con un **sí expreso** la marcas, anotando quién y cuándo. La IA no marca nada por su
cuenta. La casilla de un tercero (revisión legal, proveedor) la marca quien aporta su evidencia, no esta skill.

## 6. Qué escribes

`.ai/epics/<NN-slug>/evidence/test-session-<AAAA-MM-DD>.md`, de una vez al final (y como borrador tras cada bloque). Una línea
por paso; con varias sesiones el mismo día, sufijo `-2`:

```
# Prueba de la épica <NN-slug> — <fecha>
- Quién: <persona> · Cuándo: <fecha y hora> · Entorno: <staging|local|dispositivo+SO>
- Commit/build: <sha de main o perfil EAS + id de build>
- Resultado: <n ok / n fallos / n observaciones / n omitidos> de <total>
## Pasos
1. <paso> → Ok
2. <paso> → Falla: <motivo> · Error: <texto o captura> · Destino: BACKLOG B-<n> | fase de corrección
3. <paso> → Observación: <texto>
4. <paso opcional> → Omitido
```

## 7. Cierre y entrega

Dices en cuatro líneas: el resultado (`n ok / n fallos / n observaciones / n omitidos`), a dónde fue cada fallo (incluidos los
avisos de consola enviados al backlog, si hubo), si se marcó una casilla y el siguiente paso (`/plan-epic` si hay fallos que
corregir, o nada). Después, sin preguntar, la **entrega** de
`.claude/skills/plan-epic/SKILL.md §Antes de dar la épica por lista` (paso 7): `git fetch`, la rama
`phase/<NN-slug>/test-<fecha>` desde `main` (el prefijo `phase/` es el que `settings.json` permite), el commit
`chore(planning): test epic <NN>` con la sesión, el backlog y, si hubo, la casilla; push, `gh pr create` y `sh bin/signoff.sh`
suelta, **sin mergear**. Si `signoff.sh` se deniega, rige lo que dice ese paso. Termina con la URL completa del PR.

Una épica sin `evidence/test-session-*.md` es la que falta por probar: se deduce, no se anota en `STATE.md`.

**Prohibido** lanzar emulador o `eas`, marcar una casilla sin confirmación expresa, tocar código, cambiar el `Estado` de la
épica o de una fase, crear una fase, y mergear.
