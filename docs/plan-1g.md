# Plan 1g — Tokens consumidos al cerrar una fase

> **Origen:** el encargo del Tech Lead del 31 de octubre de 2026: al terminar una fase o una planificación, devolver
> el total de tokens consumidos, con detalle de qué consumió más, para buscar dónde optimizar.
> **Base:** núcleo 2.31.0. Es un cambio del núcleo: lleva versión nueva y se pregunta antes de empezar.

## Estado

| Fase | Objetivo | Depende de | Estado | PR |
|---|---|---|---|---|
| 1 | `bin/session-tokens.sh` y su línea en el reporte final | — | en revisión | rama `plan-1g/fase-1` |

## Cómo se ejecuta una fase

Igual que en `docs/plan-1a.md §Cómo se ejecuta una fase`, con la rama `plan-1g/fase-N`. Antes de añadir algo, busca
lo mínimo que cumple el objetivo.

## Decisiones que no se reabren

- **Sólo la sesión actual.** No se suman las sesiones de una fase (planificar y ejecutar son sesiones distintas:
  `feedback-one-phase-per-session`). Si más adelante se quiere el total por fase, sería otro plan.
- **Sin dependencias externas** (nada de `ccusage`): `sh` más un `python3 -I` embebido, de sólo lectura.
- **Dedupe por `message.id`.** El transcript repite cada mensaje del asistente (en una sesión real: 499 entradas, 224
  mensajes únicos); sin deduplicar el total sale inflado más del doble.

## Fase 1 — `bin/session-tokens.sh` y su línea en el reporte final

**Objetivo.** Al cerrar una fase, o al terminar `/plan-phase` y `/plan-epic`, el Tech Lead ve cuántos tokens gastó la
sesión y qué lo gastó.

**Qué hace el script.** Lee el transcript de la sesión actual, `~/.claude/projects/<proyecto>/<session-id>.jsonl`
(el más reciente del directorio del proyecto, o el que se pase por argumento), y los de sus subagentes
(`<session-id>/subagents/agent-*.jsonl`). Suma `message.usage` por mensaje único e imprime:

1. El total y su desglose en `input`, `output`, `cache_creation` y `cache_read`.
2. El desglose por modelo y por origen (sesión principal frente a cada subagente: `reviewer`, exploraciones).
3. Los 5 turnos más caros, con la herramienta (`tool_use`) que los provocó: es la pista de dónde optimizar (lecturas
   grandes, salida de `verify.sh`, arranque en frío).

El coste en dólares queda fuera salvo que sea trivial con una tabla de precios editable; no es el objetivo.

**Dónde se enlaza.**

- `core/.claude/skills/phase/cierre.md §Reporte final`: una línea nueva con el total; el detalle va a
  `.ai/epics/<NN-slug>/evidence/<FF>-tokens.txt`, como `verify`, y el chat sólo resume el total.
- Los finales de `core/.claude/skills/plan-phase/SKILL.md` y `plan-epic/SKILL.md`: la misma línea.

**Archivos probables** (confirmar al planificar): `core/bin/session-tokens.sh`, los tres `SKILL.md`/`cierre.md`
anteriores, `core/core.json` si lista los scripts, un fixture JSONL pequeño y su caso en `tests/` (con duplicados,
un subagente y un `tool_use`), `tests/context-baseline.txt` si cambia lo que lee una sesión, el `CHANGELOG` del
núcleo y la versión (más el bump de los stacks que el repo exija).

**Comprobar al ejecutar.**

- Que el modo auto no deniega la lectura de `~/.claude`; si lo hace, la orden exacta se la pide a la persona o se
  añade una regla de permiso (como con `signoff.sh`).
- Que la ruta del transcript se resuelve en la CI y en el VPS; si no existe, el script sale 0 y dice «sin
  transcript», sin romper el cierre.
- Que el test no pasa de 2 minutos (`feedback_scripts_max_2_minutes`).

**Fuera de alcance.** Sumar varias sesiones, el coste en dinero como requisito, `ccusage`, y cambiar qué lee cada
sesión para ahorrar tokens (eso saldrá de los datos, en otro plan).

## Registro

- (31 de octubre de 2026) Plan escrito a petición del Tech Lead; alcance: sólo la sesión actual; se ejecuta en
  sesión nueva (`/phase`).
- (31 de octubre de 2026) Fase 1 hecha: núcleo 2.32.0 (`bin/session-tokens.sh`, línea en `phase/cierre.md §Reporte
  final` y en los finales de `plan-phase` y `plan-epic`), stacks expo 1.2.0, laravel 3.6.0 y nextjs 4.8.0 (permiso
  `Bash(sh bin/session-tokens.sh*)` en el `allow`). Test en `tests/run.sh` con `tests/fixtures/session-tokens/`.
  `tests/run.sh` en verde, pero tarda 2 min 16 s en este VPS (`feedback_scripts_max_2_minutes`): no lo causa esta fase,
  el caso nuevo cuesta ~0,1 s por stack. Sin cambio en `tests/context-baseline.txt`: `cierre.md` no se lee al arrancar.
  Pendiente de comprobar en una fase real: que el modo auto no deniega la lectura de `~/.claude`.
