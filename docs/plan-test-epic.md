# Plan test-epic — la prueba manual de una épica, guiada por la IA

> **Origen:** #350 (la épica cuyo último paso es probar a mano se planifica como fase `[humano]` y cierra en
> `ESPERA_EVIDENCIA`) y #341 (la validación en Android de `base-app` 08/10 se hizo con la IA, bloque a bloque). Se agrupan:
> el contrato de las fases `[humano]` y la skill nueva se diseñan juntos. Los dos siguen abiertos.
> **Base:** núcleo 2.61.1. **Sesión de diseño:** una, sin código; el resultado va a este documento antes de implementar.

## Estado

| Paso | Contenido | Estado |
|---|---|---|
| 0 | Diseño: contrato de las fases `[humano]` y forma de `/test-epic` (decisiones de abajo) | pendiente |
| 1 | Implementación en `core/` (skill, `phase/cierre.md`, plantilla del runbook, `tests/`) y permisos en los tres stacks | pendiente |

## Lo que piden los issues

- **#350:** no planificar la validación propia como fase de la épica (cierra con sus criterios automáticos); skill opcional
  `/test-epic <NN-slug>` que guía por los pasos (Objetivo del epic-plan, criterios y RESULTADOS de las fases, runbook si hay),
  pregunta el resultado de cada paso con `AskUserQuestion` y escribe `.ai/epics/<slug>/evidence/test-session-<fecha>.md`
  (quién, cuándo, entorno, commit/build, una línea por paso). Lo que falla va a `.ai/BACKLOG.md` o a una fase de corrección.
  No bloquea el cierre. Sirve a API, web y app.
- **#341:** formalizar la validación guiada de las fases `[humano]`/`ESPERA_EVIDENCIA` en `phase/SKILL.md`, `cierre.md` §Evidencia
  humana y la plantilla del runbook: lista numerada por casilla con su criterio observable, contador n/total, respuestas
  `1 Ok, 2 Ok, 3 Falla: motivo`, confirmar si se reutiliza el entorno anterior, y el hueco para el error de cada fallo.

## Decisiones por tomar

1. ¿Qué pasa con las fases `[humano]` que ya existen? ¿Se mantienen para terceros (revisión legal, proveedor) y la prueba
   funcional propia sale del contrato, o conviven las dos vías?
2. ¿Quién marca la casilla de una prueba hecha con `/test-epic`: la skill al escribir la evidencia, o la persona?
3. Una épica ya cerrada sin pruebas: ¿`/test-epic` avisa en `STATE.md` o sólo corre si la persona la invoca?
4. App en local: el agente no lanza el emulador ni `eas build` (`.ai/rules/plataforma.md`); ¿la skill sólo guía a la persona a
   levantarlo, o se limita a staging desde el dispositivo?
5. ¿Una o dos skills? (`/test-epic` para la épica cerrada y el guion de la fase `[humano]` dentro de `/phase`, o sólo una.)
6. Presupuesto de contexto: una skill nueva sube `tests/context-baseline.txt`; medirlo antes de cerrar el diseño.

## Registro

- (6 de diciembre de 2026) Plan abierto desde `/kit-feedback`; sin diseño todavía. Una fase por sesión: el diseño va en otra.
