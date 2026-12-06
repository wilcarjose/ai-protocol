# Plan run-epic 2 — que `/run-epic` corra de principio a fin, y que mida bien

> **Origen:** primer uso real de `/run-epic` en `base-app` (épica `09-notifications`, 6 fases, base-app#105): 3 sesiones
> (2 relevos de la propia skill por `EPIC_RELAY_CONTEXT`), ~4,4 M de tokens por fase frente a ~3,1 M de `/phase`, un
> `--fast` que dejó cerrar una fase con tests rotos y un `perf-log.sh report --final` que mezcla fases de otras épicas.
> **Base:** núcleo 2.59.1, Next.js 5.3.0, Laravel 3.25.0, Expo 1.18.0.
> **Plan técnico completo:** el del Tech Lead en `~/.claude/plans/` (prevalece); aquí sólo el estado y el registro.

## Estado

| PR | Contenido | Versión | Estado |
|---|---|---|---|
| A | Mediciones y tests relacionados: t0 de scripts sólo con órdenes reales (`guard-bash`), t0 del ejecutor (`budget-tracker`), `subagent-stop` sin filas «?» y con `ctx`, `perf-log report` sólo de la épica, `session-tokens --epic`, `verify.sh --related <rev>` | core 2.60.0, expo 1.19.0, laravel 3.26.0, nextjs 5.4.0 | en curso (rama `feat/run-epic-metrics`) |
| B | Orquestador y ejecutor por fase: agente `phase-runner`, `run-epic/fase.md`, skill reescrita, checkpoint en lugar del relevo | core 2.61.0, stacks minor si cambian | pendiente |

## Decisiones (resumen)

- La compactación es la red de seguridad, no el mecanismo: un orquestador con un subagente ejecutor (`phase-runner`) por
  fase; el `RELEVO` del gate pasa a ser un checkpoint que no para.
- Un subagente no puede usar `AskUserQuestion`: pregunta el orquestador (`STOP`).
- Se mide por ejecutor: la columna Δcontexto del reporte pasa a `ejecutor` (duración/salida/ctx máx).
- `verify.sh --related <rev>` implica `--fast` y no toca `MIN_TESTS`; Laravel no tiene equivalente fiable.
- Una fase por sesión: PR A y PR B no se encadenan.

## Registro

