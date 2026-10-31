# Plan 1f — Ver el cambio en staging

> **Origen:** el encargo del Tech Lead del 31 de octubre de 2026: al terminar una fase, cuando el cambio se pueda ver,
> dar los enlaces de staging (web, API y, si se puede, la app) para que una persona lo pruebe y dé feedback sin
> buscar nada.
> **Base:** núcleo 2.30.0. Es un cambio del núcleo: lleva versión nueva y se pregunta antes de empezar.

## Estado

| Fase | Objetivo | Depende de | Estado | PR |
|---|---|---|---|---|
| 1 | El bloque «Ver en staging» en el cierre de fase | — | hecha | rama `plan-1f/fase-1` |

## Cómo se ejecuta una fase

Igual que en `docs/plan-1a.md §Cómo se ejecuta una fase`, con la rama `plan-1f/fase-N`. Antes de añadir algo, busca
lo mínimo que cumple el objetivo.

## Decisiones que no se reabren

- **Los agentes no tocan staging** (`docs/vps-staging.md`, «Quién despliega: la CI, no los agentes») ni lo siembran:
  staging sigue **sin semilla**. Los datos de prueba se describen como pasos manuales desde la UI.
- **Las URLs valen después del merge**: staging se despliega al fusionar en `main`. El bloque lo dice, y no afirma
  que el despliegue haya salido.

## Fase 1 — El bloque «Ver en staging» en el cierre de fase

**Objetivo.** Toda fase cuyo cambio sea visible declara, en su RESULTADO y en el cuerpo del PR, cómo verlo en staging.

**Contenido del bloque** (se queda en «—» si el cambio no se ve):

1. Las URLs exactas de las pantallas o los endpoints cambiados, sobre los dominios de `.ai/project/README.md`.
2. Los pasos para llegar al cambio.
3. Los datos que hacen falta, como pasos manuales («regístrate, crea un anuncio con foto»).
4. Para la app móvil, cómo abrirla (build de preview, Expo Go o export web), según cómo se distribuya; si no hay
   forma, lo dice.

**Archivos probables** (confirmar al planificar): `core/.claude/skills/phase/cierre.md` (§Cierre de fase, el paso del
PR y §Reporte final), `core/.github/pull_request_template.md`, el RESULTADO de la plantilla de fase,
`core/bin/check-docs.sh` (el bloque existe y no queda vacío), su test en `tests/`, el `CHANGELOG` del núcleo y la
versión.

**Fuera de alcance.** Sembrar datos en staging, dar a los agentes acceso a él y cualquier cambio en `base-api`.
Si una fase necesita datos que la UI no puede crear, se reabre la decisión de arriba con la persona.

## Registro

- (31 de octubre de 2026) Plan escrito a petición del Tech Lead; datos de staging: pasos manuales; se ejecuta en
  sesión nueva (`/phase`).
- (31 de octubre de 2026) Fase 1 hecha: núcleo 2.31.0, expo 1.1.0, laravel 3.5.0, nextjs 4.7.0. El bloque vive en
  la plantilla de fase (3 stacks), la del PR y `cierre.md`; `check-docs.sh` (15) rechaza uno vacío en una `HECHA`
  (caso 15s). `sh tests/run.sh expo` en verde, 1 min 35 s.
