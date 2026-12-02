# Plan run-epic — `/run-epic`: una épica, una rama, un PR

> **Origen:** el encargo del Tech Lead (diciembre de 2026): el coste fijo por fase (`*-pr.md`, `*-verify.txt`,
> `*-tokens.txt`, `signoff.sh`, `/review`, verify completo) domina en épicas de 2–8 fases densas. `/run-epic` ejecuta la
> épica en **una rama `epic/<NN-slug>` y un PR**, con relevo de sesión por umbral y un log de desempeño automático.
> `/phase` no cambia.
> **Base:** núcleo 2.56.0, Next.js 5.1.0, Laravel 3.22.0, Expo 1.15.0.
> **Plan técnico completo:** el del Tech Lead en `~/.claude/plans/` (D1–D8 y ajustes 1–5 prevalecen); aquí sólo el
> estado y el registro.

## Estado

| PR | Contenido | Versión | Estado |
|---|---|---|---|
| 1 | Runtime: `in_epic_run` en los guards, `budget-tracker` y `phase-brief`; `bin/perf-log.sh` (`gate`, `report`), log TSV, `SubagentStop`, `settings.json` ×3; semillas de `verify.conf` | core 2.57.0, stacks minor | mergeado (#346) |
| 2 | Contrato y skill: `check-plan` (P10), `check-docs`, `check-protocol`, `close-phase --epic-run`, skills `run-epic`/`review`/`plan-*`, `RULES.md §Ámbitos de commit` (`epic-NN`), piloto sintético, `/review` por tramo | core 2.58.0, stacks minor | en revisión (rama `feat/run-epic-contract`) |

## Decisiones (resumen)

- D1: una épica `run-epic` no declara rama base (`check-plan` error); la rama es `epic/<NN-slug>`. D2: latencia `+≤3 ms`
  medido. D3: `EPIC_MAX_PHASES=8`, `EPIC_RELAY_CONTEXT=140000`, `EPIC_RELAY_TOOLS=120`, `EPIC_REVIEW_MAX_FILES=40`,
  `EPIC_MAX_CODE_FILES=0`, `PERF_LOG=1`. D4: `ESPERA_EVIDENCIA` + PR draft. D5: `perf-log` también en `phase/*/*`.
  D6: variables en la semilla de `verify.conf`. D7: `Último revisado`/`Relevo`/revisiones de tramo en
  `.ai/epics/<slug>/epic-plan.md`; `STATE.md` y `check-docs §1` no cambian. D8: minor.
- Delimitadores de fase para `perf-log report`: `chore(epic-NN): start|resume` y `chore(phase-NN-FF): close`.

## Registro

- (2 de diciembre de 2026) **PR 1 (runtime), núcleo 2.57.0** — rama `feat/run-epic-runtime`. Hecho:
  - **lib.sh:** `in_epic_run` lee sólo `epic-plan.md` (con `read`, sin proceso). `in_phase` intacto. `phase_file` en
    `epic/*` salta la búsqueda por rama y usa el «Archivo de la fase» de `STATE.md` (o vacío). `in_work` = ambas.
    `guard-write`, `guard-bash`, `budget-tracker`, `phase-brief` usan `in_work`; secretos y deny críticos no cambian.
    En `epic/*` sin run-epic no se protege nada ni se cuenta (tests).
  - **perf-log:** `bin/perf-log.sh` (`gate`, `report [--tramo|--final]`), `bin/hooks/subagent-stop.sh`, eventos
    `script/commit/ctx/compact/ask/budget/relay/agent` en `$R_RT/perf-<rama>.tsv`, t0 en `t0-<tool_use_id>`.
  - **Pendientes y decisiones para el PR 2:**
    - `gate` imprime `RELEVO …`/`SEGUIR …` y sale siempre 0 (un exit ≠ 0 en Bash se vería como fallo de herramienta);
      la skill debe leer la primera palabra.
    - `gate` toma la sesión del `budget-*` más reciente de la rama; el último contexto medido (`LTOK`) se refresca cada
      5 llamadas, no en cada una.
    - El evento `ask` se emite desde PostToolUse (budget-tracker), no desde PreToolUse: no había hook de PreToolUse
      para `AskUserQuestion` y la regla era no añadir hooks.
    - `subagent-stop`: la duración sale de los timestamps del transcript del subagente (no hay `SubagentStart`);
      los tokens son la suma de `output_tokens` de los últimos 1 MB (aproximado en subagentes largos).
    - El evento `commit` no lleva sha (sin git en el hook); el reporte cuenta commits con `git log`.
    - `report` identifica las fases por el ámbito de `chore(phase-NN-FF): close` y muestra «NN-FF».
    - `check-protocol` (PR 2) debe aceptar `chore(epic-NN)` y usar `origin/main` como BASE en `epic/*` run-epic
      (aquí sólo lo hizo `phase-brief`).
- (2 de diciembre de 2026) **Divergencias plan ↔ código (PR 1):**
  - Se añadió `PostToolUseFailure → budget-tracker` en los 3 `settings.json` (no estaba en el plan): sin él, un script
    que falla no pasa por PostToolUse y el evento `script` perdería `rc≠0`. No se pudo comprobar en esta sesión que la
    versión instalada de Claude Code lo emita; si no existe, el bloque se ignora y `rc` queda siempre 0. A confirmar
    con el piloto en vivo del Tech Lead.
  - El t0 es la fecha de modificación de `t0-<tool_use_id>` (lo lee `stat -c %Y`): PreToolUse no lanza `date` ni `git`
    (`fast_repo_info` lee `.git/HEAD`); resolución de 1 s. El contenido del archivo es «tipo<TAB>nombre».
  - `git push origin epic/04-main` **no** casa con ningún `deny` (los de main piden espacio o `/` antes de «main» y «:»
    ya cubre `epic/x:main`); es un push legítimo a una rama distinta. El test negativo cubre `main`, `HEAD:main`,
    `epic/x:main`, forzados, `+` y borrados.
  - **Latencia medida** (VPS con ±15 ms de ruido por llamada; 450 llamadas por variante, mínimo / mediana, ms):
    `budget-tracker` (Read) antes 32,7 / 76,2, ahora con log 25,1 / 71,0 y sin log 28,1 / 64,9 → delta ≤ 3 ms (el
    cambio de `mkdir -p` por `[ -d ] ||` compensa lo que suma); `guard-bash` con un script de `bin/` antes 24,4 / 61,2,
    ahora 34,2 / 79,9 con log y 31,1 / 84,2 sin él: **+7–10 ms en esa única orden** (el awk de `json_str cwd` que
    `perf_t0` necesita; scripts y commits, unas pocas llamadas por fase), el resto de órdenes Bash no cambia. El
    objetivo «≤ 3 ms» se cumple en el camino frecuente y no en ése; se deja así y se anota para el PR 2 (se podría
    leer `cwd` con expansiones de parámetros).
  - El test de latencia mide el coste del log con él encendido frente a `PERF_LOG=0`, alternando llamada a llamada
    (la máquina tiene un ruido de ±15 ms por llamada); y, si el ruido OFF-contra-OFF pasa de 1,5 ms, no afirma nada (en esta máquina casi siempre): la cifra en serio es la de arriba. Bajo la carga de `tests/run.sh` completo en este VPS el grupo tardó 130 s con la versión anterior del test (40 pares × 2 rondas); ahora son 20 pares y ~30 s. `tests/run.sh` entero tarda ~4 min aquí con la máquina cargada (`run_kit` 239 s, sin relación con este PR).
- (2 de diciembre de 2026) **Revisión de la rama** (revisor en Sonnet, completa, base `f6b7f0b`; `review-route.sh` sin
  rutas sensibles → sin segunda pasada): 0 bloqueantes, 11 observaciones. Arregladas en `fix(kit)`: el evento `budget`
  del 75 % salía como «tope» (`EVB` se borraba), `set -f` ante el glob de `?` en `subagent-stop`, `perf_t0` ignora a los
  subagentes (sus t0 quedaban huérfanos) y sólo dispara con `sh|bash bin/*.sh` (no con `cat bin/x.sh`), `in_epic_run`
  exige `> **Ejecución:** run-epic` al inicio, y el máximo del reporte ignora duraciones «?». Quedan sin tocar: el
  barrido de huérfanos sólo corre al empezar sesión/rama; un transcript de subagente que repita `usage` sobrecuenta
  `output_tokens`; con un transcript < 1 MB la primera línea se lee dos veces (inocuo salvo que su timestamp cuente
  dos veces: no cambia primero/último).
- (2 de diciembre de 2026) **PR 2 (contrato y skill), núcleo 2.58.0, laravel 3.24.0, nextjs 5.3.0, expo 1.17.0** — rama
  `feat/run-epic-contract` desde `origin/main` (con #346 dentro). Hecho, en tres commits:
  - **Contrato:** `check-plan` P10 (sin `Rama base`, `EPIC_MAX_PHASES`, `--fast` + test focalizado en las intermedias,
    verify completo en el Criterio de cierre, cola `[humano]`/`[entorno]`/operación sólo al final); `check-docs` (fases
    de run-epic sin `<FF>-verify.txt` ni «Revisión»; épica `CERRADA` con `epic-verify.txt` enlazado, Criterio completo y
    `## Revisiones de tramo` con ≥1 revisión y 0 bloqueantes); `check-protocol` (`epic-<NN>`, y en `epic/<slug>` run-epic
    vigila el kit como en una fase y compara contra `main`); `close-phase --epic-run` (sin `<FF>-pr.md`; `epic-pr.md`
    al cerrar la última fase pendiente de la épica, con un resumen por fase); `RULES.md §Ámbitos de commit` ×3.
  - **Skill:** `run-epic/SKILL.md` (Paso A único, bucle, válvula `perf-log.sh gate`, relevo, cierre único, cola
    `ESPERA_EVIDENCIA` + PR draft, reanudación); `/review §Tramo` y párrafo del `reviewer` (`tramo`, `hasta`);
    líneas condicionales en `plan-epic`/`plan-phase`; nota en `WORKFLOW.md` (§2 intacto); fila en `CLAUDE.md`; campo
    opcional `Ejecución` en la plantilla de epic-plan ×3.
  - **Tests:** `test_run_epic_contract` (P10, check-docs, check-protocol, close-phase) y `test_run_epic_pilot` (3 fases en
    un repo temporal con payloads JSON de los hooks: una rama, `git status` limpio, relevo y reanudación, `epic-perf.txt`,
    sin `<FF>-pr.md`, `check-docs --strict --all` y `check-protocol` en verde); `structure.sh` vigila las citas de la skill.
  - **Baseline:** `cualquiera` +134 (+2,8 %), ejecutor +~620 (+1,2 %), plan-fase +~630 (+0,9 %), revisor +~490 (+1,2 %). La
    skill no entra en ninguna sesión que mide `measure-context.sh` (se carga al lanzar `/run-epic`): sin línea nueva.
  - **Decisiones del PR 2:** el `reviewer` de tramo se parte por fase cuando el tramo pasa de `EPIC_REVIEW_MAX_FILES`;
    el último verify completo se corre **antes** de cerrar la última fase (check-docs exige sus casillas marcadas), por
    eso `epic-verify.txt` es del cierre de esa fase y la épica `CERRADA` sólo lo enlaza; en cada relevo se guarda
    `epic-tokens-<FF>.txt` y al cierre `epic-tokens.txt`; `epic-perf.txt` lo escribe la IA con `Write` desde
    `perf-log report --final` (el script no tiene `--out`).
  - **Pendiente para el Tech Lead:** `sh bin/signoff.sh`; la prueba en vivo de `/run-epic` (el piloto sintético no
    ejecuta la skill), y comprobar `PostToolUseFailure` (PR 1).
  - **Revisión de la rama** (revisor en Sonnet, completa, base `origin/main`; `review-route.sh` sin rutas sensibles → sin
    segunda pasada): 0 bloqueantes, 8 observaciones. Arregladas en `fix(kit)`: clase POSIX en vez de `\t` en un `grep -E`
    de P10, la «Evidencia pendiente» de `epic-pr.md` agrega las casillas abiertas de todas las fases, el chequeo de
    `structure.sh` lee el permiso de `perf-log` en los `settings.json`, y la skill avisa de que en la última fase el
    `/review` y el verify van antes del cierre. Quedan sin tocar: `epic-pr.md` depende del puntero global del mapa (si otra
    épica anterior tiene una fase sin terminar, se genera una fase antes), el piloto no comprueba los veredictos de los
    guards ni ejerce el `git switch -c … origin/main` (no hay `origin`), y el modo tramo sólo se prueba por `check-docs`.
  - **Tests:** `sh tests/run.sh` y `sh tests/structure.sh` en verde. Dos hallazgos ajenos: con `bash tests/run.sh`, el
    grupo de `test_structure` muere con `DETECTED: unbound variable` (`tests/lib.sh:350`, `set -u` + aritmética de bash;
    pasa igual en `origin/main`: es de antes, con `sh` no ocurre); y los tres stacks compartían `$WORK/p03.bak` en
    `test_check_plan` (carrera: un P9 salió 0 una vez), ahora por stack. No hay `bin/verify.sh` en el repo del kit: el
    equivalente es `tests/run.sh` + `tests/structure.sh`.
- (2 de diciembre de 2026) **Épicas a medias, núcleo 2.58.1** — rama `fix/run-epic-mixed-epics`. Pregunta del Tech Lead: una
  épica de 10 fases con 2 cerradas con `/phase`, ¿la toma `/run-epic` desde la 3? Sí, pero P10 la rechazaba (tope sobre
  todas las filas y `--fast` exigido a las ya hechas). Decisiones: el tope y las comprobaciones cuentan sólo las fases
  pendientes (ni `HECHA` ni `ESPERA_EVIDENCIA`); la exención de `check-docs` es sólo de fases sin `<FF>-pr.md` (las de
  `/phase` lo dejan, las de `/run-epic` no); la skill para ante `POSPUESTA`, `SIN_PLANIFICAR` o una fase `EN_CURSO` empezada
  con `/phase`. Probado en `test_run_epic_contract` (fixture 02-paquete: 01 HECHA + 02 ESPERA_EVIDENCIA + 03 pendiente).
  Sin cubrir en test: la ruta de la skill (es prosa) y la épica que usaba `Rama base`.
