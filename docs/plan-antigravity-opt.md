# Plan antigravity-opt — correcciones de seguridad, telemetría y optimización de tokens en Google Antigravity

> **Origen:** Auditoría del primer uso real de `core 3.1.0` en Google Antigravity (17 dic 2026) sobre `base-api` (épicas `38-platform-brands`, `39-api-corrections-14`, `40-api-corrections-15`) y `base-web` (épica `41-legal-consents` fases `04`–`05` + conversión `run-epic`).
> **Base:** `core 3.1.0`, `laravel 4.1.0`, `nextjs 6.1.0`, `expo 2.1.0` (commit `02fe51c`).
> **Objetivo del release:** `core 3.2.0` (y opcionalmente `laravel 4.1.1` si el Tech Lead decide incluir el issue `#365` en el mismo lote; ver §6).
> **Cómo ejecutar en otra sesión:** Abrir una sesión nueva en `ai-protocol`, crear una rama desde `origin/main` (p. ej. `feat/antigravity-opt`) y seguir los pasos `P1`–`P9` en orden, verificando al final con los comandos de §4.

---

## 1. Contexto empírico (hallazgos medidos)

### Métricas de la sesión auditada (17 dic 2026, Google AI Pro)

| # | Tarea / Repo | Modelos reales | Reloj | Subagentes | Turnos | Total tokens | Input no caché | Output | Caché | Pico ctx |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1a | `base-api` Epic 38 prep/convert | `gemini-4-neon-medium` | 19m19s | 0 | 58 | 3,656,416 | 177 k | 18 k | 95.1 % | 85 k |
| 1b | `base-api` Epic 38 `/run-epic` (02–08) | `neon-medium` (12) + `hydrogen-tiered-high` (6 rev.) | ~79m activo | 17 | 513 | 40,537,613 | 2.85 M | 335 k | 92.9 % | 143 k / 220 k |
| 2 | `base-api` Epic 38 `/review-epic` | `neon-medium` + `gemini-3.5-flash-lite` (1 expl.) | 7m31s | 1 | 35 | 4,495,298 | 223 k | 24 k | 95.0 % | 181 k |
| 3 | `base-api` Epic 40 `/plan-epic` | `gemini-4-neon-medium` | 18m32s | 0 | 43 | 6,313,745 | 243 k | 39 k | 96.1 % | 195 k |
| 4 | `base-api` Epic 40 `/run-epic` (2 fases) | `hydrogen-medium` (6) + `hydrogen-tiered-high` (2 rev.) | 22m32s | 7 | 216 | 11,959,441 | 1.14 M | 120 k | 90.4 % | 90 k / 213 k |
| 5 | `base-api` Epic 39 `/run-epic` (3 fases) | `claude-sonnet-5-5-medium` (4) + `hydrogen-tiered-high` (1 rev.) | 21m49s *(corte)* | 4 | 174 | 11,653,939 (7.59 M Cl. + 4.07 M Gem.) | 493 k / 267 k | 64 k / 19 k | 93.5 % | 89 k / 260 k |
| 6a | `base-web` Epic 41 Ph04 `/phase` | `hydrogen-medium` + `hydrogen-tiered-high` (1 rev.) | 14m13s | 1 | 90 | 12,351,081 | 456 k | 59 k | 96.3 % | 210 k / 161 k |
| 6b | `base-web` Epic 41 Ph05 `/phase` | `hydrogen-medium` + `hydrogen-tiered-high` (1 rev.) | 20m22s | 1 | 69 | 5,763,520 | 319 k | 47 k | 94.4 % | 118 k / 126 k |
| 6c | `base-web` Epic 41 `/run-epic` prep | `gemini-4-hydrogen-medium` | 3m29s | 0 | 26 | 971,171 | 89 k | 9 k | 90.8 % | 47 k |
| **∑** | **Pool Gemini vs Pool Claude** | **Gemini** vs **Claude** | ~3.5 h vs **21m49s** | 31 | **1,073** vs **151** | **90.12 M** vs **7.59 M** | 5.76 M vs 493 k | 671 k vs 64 k | 93.6 % vs 93.5 % | — |

### Por qué se agotó Claude en ~22 min y qué fugas se detectaron

1. **Cuota de terceros (Claude) en Google AI Pro:** el pool nativo de Gemini absorbió **90.12 M tokens** (1,073 turnos) en la ventana de 5 h; el pool separado de Claude se agotó con **7.59 M tokens** (151 turnos) en 21m49s. Además, en `1e676221` (orquestador de Epic 39), cada `phase-runner` que superó los 5 min (Fase 01: `5m38s`, Fase 03: `5m46s`) venció el TTL del caché de Anthropic (`input=41,011, cache_read=0` y `input=44,063, cache_read=0`), quemando 85 k de input sin caché al despertar, mientras `model: inherit` en `phase-runner` mantuvo en Claude tanto al orquestador como a los 3 ejecutores.
2. **Escape `\u00XX` de Go `protojson`:** Antigravity codifica `&`, `<` y `>` como `\u0026`, `\u003c`, `\u003e` en `CommandLine`; `json_str()` en `core/bin/hooks/lib.sh` no los decodifica, rompiendo la detección de redirecciones (`>`/`>>`), heredocs (`<<`), separadores tras `git commit` y limpieza de comandos en `perf_t0()`.
3. **Subagentes indistinguibles en hooks:** Antigravity no envía `agent_id` ni `agent_type`, dando un `conversationId` propio a cada subagente. Esto contaminó `budget-*`, `agy-last-transcript`, `perf-log.sh gate`, dejó vacía `## Agentes` en `epic-perf.txt` y desactivó §4 de `guard-bash.sh` (solo lectura de `reviewer`/`explorer`).
4. **Telemetría rota en `session-tokens.sh`:** (a) no acepta `transcript_full.jsonl` en `agy_brain_root()`/`sid_of()`, reportando **0 subagentes**; (b) en repos con sesiones previas de Claude Code (`~/.claude/projects/<repo>/*.jsonl`), prefiere esos archivos viejos sobre `agy-last-transcript`.
5. **Sobrecarga de UI en `PostToolUse` y `PreInvocation`:** `matcher: "*"` contó `update_focus` y `update_steps` (19 %–21 % de llamadas), disparando falsamente el tope `150/150` y corriendo hooks síncronos en cada actualización; `PreInvocation --emit` corría `awk` en cada llamada al modelo.
6. **Fuga masiva en `reviewer`:** consumió **1 M–4.07 M tokens por pasada** (24 %–35 % de cada épica, pico hasta `260 k` en `053f9c4c`, frente a ~150 k–220 k en Claude Code) por leer `.ai/project/` entero (~260 KB en `base-api`), el diff completo de `docs/contract/openapi.json` (134 KB) y 3 archivos de instrucciones redundantes, además de usar `EPIC_REVIEW_MAX_FILES=40` (dividiendo 1 tramo de Epic 38 en 3 revisores paralelos).

### Reglas de ejecución para el modelo ejecutor

- **Compatibilidad estricta POSIX `sh` / busybox / Alpine:** todos los scripts en `core/bin/` y `core/bin/hooks/` (salvo el bloque `python3` de `session-tokens.sh` y el helper opcional en `perf-log.sh`) deben funcionar con `dash` / busybox `sh` y `awk` POSIX. Prohibido `bash`-ismos (`[[`, arrays, `strtonum()` de gawk, `jq`).
- **Compatibilidad 100 % con Claude Code:** no romper ni alterar contratos de Claude Code (`test_hooks`, `test_hooks_epic`, `test_perf_log`, `test_structure`, `run_kit`).
- **Preservar wrapper de `hooks.json`:** toda entrada `"command":` de `core/.agents/hooks.json` debe conservar `[ ! -f "$f" ] ||` (`tests/structure.sh` línea 450).
- **Control de contexto:** cualquier cambio en archivos medidos por `core/bin/measure-context.sh` debe validarse contra `tests/context-baseline.txt` (±3 %).
- **Alcance:** puedes ejecutar todo en un solo PR atómico (`core 3.2.0`) si el modelo ejecutor es capaz, o partir en dos PRs (PR A: Bloque A + Bloque B + sus tests; PR B: Bloque C + Bloque D + release). Se recomienda **1 solo PR atómico** (`feat/antigravity-opt`).

---

## 2. Estado

| Paso | Bloque | Qué cambia | Estado |
|---|---|---|---|
| P1 | A — Seguridad | Decodificar `\u00XX` de Go `protojson` en `core/bin/hooks/lib.sh` (`json_str`) | hecho (`core 3.2.0`) |
| P2 | A — Hooks | Salida JSON `{}` en allow para Antigravity (`allow_exit` en `lib.sh`, `guard-write.sh`, `guard-bash.sh`) | hecho (`core 3.2.0`) |
| P3 | A — Subagentes | Aislar `main` vs `sub:*` en `lib.sh`, `budget-tracker.sh`, `phase-brief.sh`, `guard-bash.sh` | hecho (`core 3.2.0` + parche `3.2.1`) |
| P4 | A — Rendimiento | Excluir herramientas de UI en `core/.agents/hooks.json` y fast-path sin `awk` en `budget-tracker.sh --emit` | hecho (`core 3.2.0`) |
| P5 | B — Telemetría | Arreglar `transcript_full.jsonl`, precedencia de `mtime` y deduplicación `--epic` en `core/bin/session-tokens.sh` | hecho (`core 3.2.0`) |
| P6 | B — Reporte perf | Corregir `gate` (`agy-last-main-sid`) y sintetizar `## Agentes` / `ejecutor` en `core/bin/perf-log.sh` | hecho (`core 3.2.0`) |
| P7 | C — Contexto | Lectura selectiva en `reviewer.md` (`.agents` y `.claude`), excluir `openapi.json` del diff completo y hacer autocontenido `.agents/agents/reviewer.md` | hecho (`core 3.2.0`) |
| P8 | C — Skills y modelos | `AGY_EPIC_REVIEW_MAX_FILES=80`, `Model: "flash"` en fases ligeras de `/run-epic`, refuerzo de `explorer`, guía de modelos y `end-session.sh` silencioso en Antigravity | hecho (`core 3.2.0`) |
| P9 | D — Tests y release | Tests de regresión en `tests/run.sh` y `tests/structure.sh`, actualizar `core.json` (`3.2.0`), `core/CHANGELOG.md` y `tests/context-baseline.txt` si aplica | hecho (`core 3.2.0` + parche `3.2.1`) |

---

## 3. Especificación detallada paso a paso

### P1. Decodificar escapes `\u00XX` de Go `protojson` en `core/bin/hooks/lib.sh`

- **Archivo:** `core/bin/hooks/lib.sh`, función `json_str()` (líneas 18–58).
- **Qué ocurre hoy:** líneas 45–51 sólo decodifican `\n`, `\t`, `\r` y cuando `c == "u"` hacen `out = out "\\"` (dejando `\u003e` como `\u003e`, etc.).
- **Qué hacer:**
  1. En el `BEGIN` (o en una función auxiliar dentro del mismo `awk` de `json_str()`), definir una función `hexval(h)` compatible con busybox/mawk/gawk sin `strtonum`:
     ```awk
     function hex2(s,   a, b) {
         a = index("0123456789abcdef", tolower(substr(s, 1, 1))) - 1
         b = index("0123456789abcdef", tolower(substr(s, 2, 1))) - 1
         return (a >= 0 && b >= 0) ? (a * 16 + b) : -1
     }
     ```
  2. Cuando `c == "u"`: comprobar si `i + 4 <= n` y si los 4 caracteres siguientes `u4 = substr(s, i + 1, 4)` cumplen `u4 ~ /^00[0-9a-fA-F][0-9a-fA-F]$/`:
     - Calcular `code = hex2(substr(u4, 3, 2))`.
     - Si `code == 9`: `out = out "\t"; i += 4; continue`
     - Si `code == 10`: `out = out "\n"; i += 4; continue`
     - Si `code == 13`: `i += 4; continue`
     - Si `code >= 32 && code <= 126`: `out = out sprintf("%c", code); i += 4; continue`
     - En cualquier otro caso (por ejemplo `\u00e1` o `\u25c6`), conservar el comportamiento existente: `out = out "\\" c`.
  3. **Cuidado crítico:** `substr(s, i + 1, 4)` debe ejecutarse con `i` apuntando al carácter `'u'`. Tras `i += 4`, la línea final del bucle `i++` avanzará al carácter posterior al cuarto dígito hex (es decir, `out = out ...; i += 5; continue`, o bien asignar `c = sprintf("%c", code); i += 4` y dejar que caiga a `out = out c; i++`). Verificar con traza exacta:
     - Entrada: `a\u0026b`. En `'\\'`, `i++` deja `i` en `'u'`, `c = "u"`. `substr(s, i+1, 4)` es `"0026"`. Si haces `c = sprintf("%c", 38); i += 4` y dejas caer a `out = out c; i++`, entonces `i` pasa al índice de `'b'`. Verifica con `\u0026\u0026` consecutivos y con `\u003e` al final de la cadena (`echo x\u003e`).
- **Casos límite que debe cubrir:** `2\u003e\u00261`, `echo x \u003e .ai/protocol.lock`, `git commit -m "ok" \u0026\u0026 rm -rf /tmp/x`, `cat \u003c\u003c'EOF'\nrm -rf /\nEOF`, y caracteres no-ASCII `\u00e1` intactos.

---

### P2. Salida JSON `{}` consistente en `PreToolUse` allow para Antigravity

> **Nota (`core 3.2.2`):** En Antigravity `PreToolUse`, emitir `{}` sin campo `"decision"` hace que protojson interprete `allowTool: false` y deniegue toda herramienta con motivo vacío; en `core 3.2.2`, `allow_exit()` vuelve a emitir stdout vacío en `PreToolUse` (mientras `PostToolUse`, `PreInvocation` y `SessionStart` mantienen `{}`).

- **Archivos:** `core/bin/hooks/lib.sh`, `core/bin/hooks/guard-write.sh`, `core/bin/hooks/guard-bash.sh`.
- **Qué hacer:**
  1. En `core/bin/hooks/lib.sh`, justo debajo de `deny_msg()`, añadir:
     ```sh
     # allow_exit: salida vacía en Claude Code; «{}» en Antigravity (protojson estricto en stdout).
     allow_exit() {
         [ "$HOOK_HARNESS" != agy ] || printf '{}\n'
         exit 0
     }
     ```
  2. En `core/bin/hooks/guard-write.sh`:
     - Sustituir todos los `exit 0` tempranos tras `HERE=...` y `. "$HERE/lib.sh"` (líneas `22`, `30`, `38`, `40`, `44`, `46`, `63`, `66`, `69`, `71`) por `allow_exit` (mantener `|| exit 0` en las dos primeras líneas `HERE=` y `. "$HERE/lib.sh"`, donde aún no se ha cargado `allow_exit`, o usar `exit 0` ahí porque `fail-open`).
  3. En `core/bin/hooks/guard-bash.sh`:
     - Sustituir `exit 0` tras cargar `lib.sh` (líneas `19` y `233`) por `allow_exit`.
  4. En `tests/run.sh` (`test_antigravity`, líneas ~2971 y ~2997): actualizar las comprobaciones `[ -z "$out" ]` de `guard-write --read` (`.env.example`) y `guard-bash` (`git status`) a `[ "$out" = '{}' ]`.

---

### P3. Aislar subagentes vs sesión principal en hooks de Antigravity

- **Archivos:** `core/bin/hooks/lib.sh`, `core/bin/hooks/budget-tracker.sh`, `core/bin/hooks/phase-brief.sh`, `core/bin/hooks/guard-bash.sh`.
- **Problema:** Antigravity no incluye `agent_id` ni `agent_type` en stdin; cada subagente tiene su propio `conversationId` y su propio `transcriptPath`.
- **Diseño exacto:**
  1. **`core/bin/hooks/lib.sh` — añadir `agy_session_role TP SID`:**
     - Debe fijar la variable global `AGY_ROLE` con uno de: `main`, `sub:phase-runner`, `sub:reviewer`, `sub:explorer`, `sub:medidor`, `sub:other`, o `unknown` (si `TP` aún no existe o está vacío).
     - Cache en `$R_RT/agy-role-$SID`:
       - Si `[ -n "${R_RT:-}" ] && [ -f "$R_RT/agy-role-$2" ]`, leer con `read -r AGY_ROLE < "$R_RT/agy-role-$2" 2> /dev/null || AGY_ROLE=''`; si `AGY_ROLE` no es vacío ni `unknown`, `return 0`.
     - Si `[ -n "${1:-}" ] && [ -s "$1" ]` (el archivo existe y tiene >0 bytes):
       - Leer sólo las primeras líneas (`_ar_head=$(head -n 3 "$1" 2> /dev/null || true)`).
       - Comprobar si es sesión principal o subagente:
         - Un subagente en Antigravity arranca con `step_index: 0`, `"source":"SYSTEM_SDK"`, `"type":"SYSTEM_MESSAGE"` y NO tiene `"type":"USER_INPUT"` en las primeras líneas, mientras que una sesión principal arranca con `"type":"USER_INPUT"` (`"source":"USER_EXPLICIT"`).
         - Usar `case $_ar_head in`:
           - Si contiene `'"type":"USER_INPUT"'` o `'"type": "USER_INPUT"'` o `'"source":"USER_EXPLICIT"'` o `'"source": "USER_EXPLICIT"'` → `AGY_ROLE=main`.
           - Si contiene `'"source":"SYSTEM_SDK"'` o `'"source": "SYSTEM_SDK"'` (o `'"type":"SYSTEM_MESSAGE"'` sin `USER_INPUT`):
             - Comprobar qué agente es por su system prompt / prompt inicial en `$_ar_head`:
               - `*'# Revisor de una fase'*|*'.claude/agents/reviewer.md'*|*'Revisor de solo lectura'*` → `AGY_ROLE=sub:reviewer`
               - `*'# Explorador'*|*'Explorador económico'*` → `AGY_ROLE=sub:explorer`
               - `*'# Ejecutor de una fase'*|*'run-epic/fase.md'*` → `AGY_ROLE=sub:phase-runner`
               - `*'# Medidor'*|*'Medidor en flash'*` → `AGY_ROLE=sub:medidor`
               - `*` → `AGY_ROLE=sub:other`
           - Si no coincide con ninguno (p. ej. transcript sintético que empieza directo en `PLANNER_RESPONSE`, como el fixture actual de `tests/run.sh` línea 3006): tratar como `AGY_ROLE=main` para retrocompatibilidad con fixtures sintéticos.
       - Si `$AGY_ROLE != unknown` y `[ -n "${R_RT:-}" ]`: `mkdir -p "$R_RT" 2> /dev/null; printf '%s\n' "$AGY_ROLE" > "$R_RT/agy-role-$2" 2> /dev/null || true`.
     - Si `TP` no existe o está vacío (ej. `SessionStart` antes de escribir el archivo): fijar `AGY_ROLE=unknown` y **no escribir caché** (así el siguiente hook `PostToolUse`, cuando `TP` ya tenga contenido, lo clasificará correctamente).
  2. **`core/bin/hooks/lib.sh` — actualizar `agy_save_transcript TP SID`:**
     - Guardar `$R_RT/agy-transcript-$2` como hoy (para todas las sesiones y subagentes, útil para `find_transcript`).
     - Actualizar `$R_RT/agy-last-transcript` y `$R_RT/agy-last-main-sid` (escribiendo `$2` en este último) **únicamente cuando** `[ "${AGY_ROLE:-}" = main ]` (o cuando `[ ! -f "$R_RT/agy-last-transcript" ]` y `AGY_ROLE` no empiece por `sub:`). De este modo ningún subagente sobrescribe nunca `agy-last-transcript` ni `agy-last-main-sid`.
  3. **`core/bin/hooks/budget-tracker.sh`:**
     - En la comprobación inicial de subagente (líneas 33–43), si `HOOK_HARNESS=agy`:
       - Resolver `CWD`, `fast_repo_info` / `repo_info`, `SID`, `TP=$(hook_tp)`.
       - Llamar `agy_session_role "$TP" "$SID"`.
       - Llamar `agy_save_transcript "$TP" "$SID"`.
       - Evaluar `case $AGY_ROLE in`:
         - `sub:phase-runner`: `RUNNER=1` (entra al bloque `if [ "$RUNNER" = 1 ]` que sólo cierra `perf_close_t0` y sale `{}` sin contar `budget-$SID` ni emitir `ctx`).
         - `sub:*`: `printf '{}\n'; exit 0` (los demás subagentes nunca cuentan en `budget-*` ni emiten `ctx`).
     - En el `find "$R_RT"` de limpieza (línea 88), añadir `-o -name 'agy-role-*' -mtime +7`.
  4. **`core/bin/hooks/phase-brief.sh`:**
     - Antes de llamar `agy_save_transcript`, llamar `agy_session_role "$(hook_tp)" "$SID"`.
     - Si `case $AGY_ROLE in sub:*) true ;; *) false ;; esac`, en Antigravity responder `printf '{}\n'; exit 0` sin inyectar `phase-brief` al subagente. (Si en `SessionStart` todavía es `unknown`, comprobar además si `lastUserInput` está vacío o si el primer mensaje del `TP` es `SYSTEM_SDK`; si `TP` tiene 0 bytes, tener cuidado: en `SessionStart` de Antigravity, los subagentes suelen tener `lastUserInput` con la instrucción del `invoke_subagent` o `TP` recién creado; si `AGY_ROLE` es `sub:*`, no inyectar).
  5. **`core/bin/hooks/guard-bash.sh` (§4 solo lectura):**
     - En línea 225, si `[ -z "$AT" ] && [ "$HOOK_HARNESS" = agy ]`:
       - Obtener `WCWD=$(hook_cwd)`, `fast_repo_info "${WCWD:-}" || repo_info "${WCWD:-.}"` (si no se hizo ya), `SID=$(hook_sid)`, `TP=$(hook_tp)`, y llamar `agy_session_role "$TP" "$SID"`.
       - Si `AGY_ROLE=sub:reviewer`, fijar `AT=reviewer`; si `AGY_ROLE=sub:explorer`, fijar `AT=explorer`.
     - En línea 230, adaptar la ruta mostrada en el mensaje de denegación según el harness:
       `CFG_DIR=.claude; [ "$HOOK_HARNESS" != agy ] || CFG_DIR=.agents`
       y citar `($CFG_DIR/agents/$AGENT.md)`.

---

### P4. Excluir herramientas de UI de `PostToolUse` y acelerar fast-path de `PreInvocation`

- **Archivos:** `core/.agents/hooks.json`, `core/bin/hooks/budget-tracker.sh`.
- **Qué hacer:**
  1. En `core/.agents/hooks.json` (líneas 42–53), cambiar el matcher de `PostToolUse`:
     ```json
     "PostToolUse": [
       {
         "matcher": "read_file|edit_file|write_file|run_command|invoke_subagent|ask_question",
         "hooks": [
           {
             "type": "command",
             "timeout": 5,
             "command": "f=\"../bin/hooks/budget-tracker.sh\"; [ ! -f \"$f\" ] || sh \"$f\""
           }
         ]
       }
     ]
     ```
     Nota: mantener el wrapper `[ ! -f "$f" ] ||` intacto para pasar `tests/structure.sh`.
  2. En `core/bin/hooks/budget-tracker.sh`:
     - Al principio de la lógica principal (para `HOOK_HARNESS=agy`), ignorar por defensa herramientas de UI o gestión interna si llegaran:
       ```sh
       if [ "$HOOK_HARNESS" = agy ]; then
           case $(hook_tool) in update_focus|update_steps|manage_task|manage_subagents) printf '{}\n'; exit 0 ;; esac
       fi
       ```
     - En el bloque `--emit` (`PreInvocation`, líneas 17–29), evitar forks de `awk` en el caso común (99 % de las veces no hay `agy-msg-$SID` pendiente). Extraer `CWD` y `SID` primero mediante expansión de parámetros POSIX (igual que `tool_use_id()` en `lib.sh`), con fallback a `hook_cwd`/`hook_sid` sólo si falta o contiene escapes:
       ```sh
       # Fast extraction sin awk para PreInvocation (corre antes de cada llamada al modelo)
       _fast_str() {
           case $HOOK_IN in
               *"\"$1\""*)
                   _fs=${HOOK_IN#*\"$1\"}
                   _fs=${_fs#*:}
                   _fs=${_fs#*\"}
                   _fs=${_fs%%\"*}
                   case $_fs in *\\*) return 1 ;; esac
                   printf '%s' "$_fs"
                   return 0 ;;
           esac
           return 1
       }
       ```
       Con `_fast_str cwd` y `_fast_str conversationId`, cuando no existe `$R_RT/agy-msg-$SID`, `--emit` termina con **0 forks de `awk` y 0 forks de `git`**.

---

### P5. Corregir resolución de transcript y deduplicación de subagentes en `core/bin/session-tokens.sh`

- **Archivo:** `core/bin/session-tokens.sh`.
- **Qué hacer:**
  1. **Precedencia por fecha (`mtime`) en modo sin `CLAUDE_CODE_SESSION_ID` (líneas 84–109):**
     - Hoy busca `$d/*.jsonl` (Claude Code) primero y sólo mira `agy-last-transcript` si `$t` sigue vacío. En un repo donde antes se usó Claude Code, `$d/*.jsonl` nunca está vacío y devuelve siempre el transcript viejo de Claude.
     - Nuevo comportamiento cuando `[ -z "$t" ] && [ -z "$sid" ]`:
       - `ct=$(ls -t "$d"/*.jsonl 2>/dev/null | head -n 1)` (candidato Claude Code, puede estar vacío).
       - Leer `at` de `$gd/agy-last-transcript` (si existe y `-f "$at"`).
       - Si ambos existen (`[ -n "$ct" ] && [ -n "$at" ]`):
         - Si `[ "$at" -nt "$ct" ]` → `t=$at`, si no → `t=$ct`. *(Nota: `-nt` es soportado por `dash`, `bash` y busybox `ash` en Alpine; si se desea máxima portabilidad POSIX sin `-nt`, se puede pasar ambos candidatos al script Python o usar `test "$at" -nt "$ct"` con fallback.)*
       - Si sólo existe uno, usar el que exista (`t=${at:-$ct}`).
       - Mantener intacto el comportamiento de `CLAUDE_CODE_SESSION_ID` explícito (si `sid` está definido, busca ese ID de Claude).
  2. **Soportar `transcript_full.jsonl` además de `transcript.jsonl`:**
     - En `agy_brain_root(path)` (líneas 170–176):
       `if len(parts) >= 4 and parts[-1] in ('transcript.jsonl', 'transcript_full.jsonl') and parts[-2] == 'logs' and parts[-3] == '.system_generated':`
     - En `sid_of(path)` (líneas 410–415):
       misma condición `parts[-1] in ('transcript.jsonl', 'transcript_full.jsonl')`.
     - En `agy_subagents(main)` (líneas 214–215):
       comprobar `transcript.jsonl` y, si no existe, `transcript_full.jsonl`:
       ```python
       tp = os.path.join(broot, cid, '.system_generated', 'logs', 'transcript.jsonl')
       if not os.path.isfile(tp):
           tp = os.path.join(broot, cid, '.system_generated', 'logs', 'transcript_full.jsonl')
       ```
     - En `find_transcript(sid)` (líneas 381–384):
       comprobar primero `transcript.jsonl` y luego `transcript_full.jsonl` bajo `~/.gemini/<app>/brain/<sid>/.system_generated/logs/`.
  3. **Deduplicación de subagentes en `--epic` (líneas 433–455):**
     - Si `perf-epic_<slug>.tsv` contiene UUIDs de subagentes (por logs viejos de 3.1.0 o por eventos `script`/`commit` de `phase-runner`), no deben contarse como sesiones independientes NI sumarse dos veces cuando `agy_subagents(parent)` los descubre desde el orquestador.
     - Tras resolver `paths` (`[(sid, tp), ...]`):
       - Para cada `(sid, tp)` donde `agy_brain_root(tp)` sea verdad, obtener los `cid` hijos con `[sid_of(sub_tp) for _, sub_tp, _ in agy_subagents(tp)]` y acumularlos en un conjunto `child_sids`.
       - Filtrar `paths = [(sid, tp) for sid, tp in paths if sid not in child_sids]`.
     - Así cada sesión padre (orquestador) incorpora exactamente una vez a todos sus subagentes, con su `kind` correcto (`phase-runner`, `reviewer`, `otros`) en `Por tipo de origen`.

---

### P6. Corregir `gate` y poblar `## Agentes` / columna `ejecutor` en `core/bin/perf-log.sh`

- **Archivo:** `core/bin/perf-log.sh`.
- **Qué hacer:**
  1. **En `cmd = gate` (líneas 45–65):**
     - Si existe `[ -f "$R_RT/agy-last-main-sid" ]`: leer `MSID`, verificar `[ -f "$R_RT/budget-$MSID" ]` y usar `BF="$R_RT/budget-$MSID"`. Si no existe, mantener el fallback `BF=$(ls -t "$R_RT"/budget-* 2>/dev/null | head -n 1)`.
     - Además, comprobar si `AGY_EPIC_RELAY_CONTEXT` aplica tanto comprobando `[ -f "$R_RT/agy-transcript-$BSID" ]` como `[ -f "$R_RT/agy-last-main-sid" ]`.
  2. **En `cmd = report` (líneas 67–142):**
     - Cuando el `TSV` existe pero no contiene filas `\tagent\t` (como ocurre en Antigravity, que no tiene evento `SubagentStop`), y existe `python3` más al menos un `$R_RT/agy-transcript-*`:
       - Invocar un bloque compacto `python3 -I` (sólo lectura, igual estilo que `session-tokens.sh`, con fallback silencioso si falta `python3`) que reciba `$R_RT` y las líneas del `$TSV` por stdin o argumento:
         - Extraer los `sid` únicos de `$TSV`.
         - Para cada `sid` que tenga `$R_RT/agy-transcript-<sid>`, localizar su transcript (`transcript.jsonl` preferido sobre `transcript_full.jsonl` para rapidez, usando el mismo directorio) y localizar sus hijos vía `invoke_subagent` + `GENERIC` (`conversationId`).
         - Para cada subagente hijo: calcular `epoch_fin` (del último `created_at` / `timestamp`), `agent_type` (`TypeName` del `invoke_subagent` padre), `model` (del primer `PLANNER_RESPONSE` del hijo), `dur` (`int(t_end - t_start)` en segundos), `out` (suma de `output_tokens`), `cmax` (máximo de `input_tokens + cache_read_tokens`).
         - Emitir líneas sintéticas con el formato exacto de `perf_emit`: `E\t<epoch_fin>\tagent\t<parent_sid>\t<agent_type>\t<model>\t<dur>/<out>/<cmax>`.
       - Alimentar esas líneas al `awk` existente de `perf-log.sh` junto con `GL` y `TSV`. De ese modo `## Fases` (columna `ejecutor`) y `## Agentes` funcionan automáticamente en Antigravity sin alterar el parser `awk` ni la compatibilidad con Claude Code.

---

### P7. Adelgazar el contexto del `reviewer`

- **Archivos:** `core/.agents/agents/reviewer.md`, `core/.claude/agents/reviewer.md`.
- **Qué hacer:**
  1. **En ambos (`core/.agents/agents/reviewer.md` y `core/.claude/agents/reviewer.md`):**
     - Sustituir la instrucción de leer entero `.ai/project/` (`ARCHITECTURE.md`, `CONTRACT.md`, `SENSITIVE-ZONES.md`, `DECISIONS.md`, `GLOSSARY.md`) por **lectura selectiva por defecto** en toda revisión:
       - Leer enteros únicamente `.ai/project/SENSITIVE-ZONES.md` y `.ai/project/ARCHITECTURE.md`.
       - De `CONTRACT.md`, `DECISIONS.md`, `GLOSSARY.md`, `CROSS-CUTTING.md` y `FEATURES.md`, **no leerlos enteros**: consultar con `grep`/`rg` sólo las rutas, símbolos, paquetes o términos que aparecen en el diff y leer sólo los fragmentos que correspondan (por rango de líneas).
     - Excluir artefactos generados de OpenAPI del diff completo junto con los lockfiles: añadir `':(exclude)docs/contract/openapi.json'` y `':(exclude)docs/contract/openapi.yaml'` a la orden `git diff` recomendada. Si `git diff --stat` muestra que cambió, comprobarlo con `git diff --unified=2 -- docs/contract/openapi.json` o `grep` de las rutas nuevas/modificadas cuando el contrato lo exija.
  2. **En `core/.agents/agents/reviewer.md` específicamente:**
     - Eliminar la referencia a `.claude/agents/reviewer.md` («El detalle de seguimiento y segunda pasada sigue `.claude/agents/reviewer.md`» en línea 17), para que el revisor de Antigravity no cargue dos veces sus instrucciones ni abra `review/SKILL.md` o `CLAUDE.md`.
     - Incorporar en 4 líneas autocontenidas las reglas mínimas que faltaban allí:
       - **Seguimiento (`desde`):** diff `desde..HEAD`; comprobar cada bloqueante marcado «resuelto en `<hash>`» con `git show <hash>`; no repetir bloqueantes abiertos sin marcar.
       - **Segunda pasada (`rutas`):** corre en `pro` contra la misma `base` (no `desde`) auditando a fondo esas rutas sensibles.
       - **Rango de cabecera:** usar exactamente el `base` recibido sin recalcularlo; añadir `· seguimiento` y/o `· reducida` si aplican; incluir siempre `Comprobado:` también con 0 hallazgos.
  3. Medir después con `sh core/bin/measure-context.sh` (ver §4) y actualizar `tests/context-baseline.txt` (`laravel revisor`) si cambia más de un 3 % respecto a `41186`, explicando el recorte.

---

### P8. Optimizar `/run-epic`, `/plan-epic`, `/review-epic` y `end-session.sh` para Antigravity

- **Archivos:**
  - `core/.claude/skills/review/SKILL.md`
  - `core/.claude/skills/run-epic/SKILL.md`
  - `core/.claude/skills/plan-epic/SKILL.md`
  - `core/.claude/skills/review-epic/SKILL.md`
  - `core/bin/end-session.sh`
  - `docs/modos.md` (opcional, si conviene documentar la guía de modelos allí en vez de engordar las skills medidas)
- **Qué hacer:**
  1. **Umbral de división de tramos por harness (`core/.claude/skills/review/SKILL.md` §Tramo y `core/.claude/skills/run-epic/SKILL.md`):**
     - Soportar `AGY_EPIC_REVIEW_MAX_FILES` (defecto `80` en Antigravity frente a `40` de `EPIC_REVIEW_MAX_FILES` en Claude Code) para evitar partir tramos normales en 3 revisores paralelos que triplican la carga base.
     - En `run-epic/SKILL.md`: añadir `AGY_EPIC_REVIEW_MAX_FILES` en el párrafo de topes (líneas 19–20) y citarlo en Bucle §2 (`HECHA`).
  2. **Delegación económica de `phase-runner` y guía de modelos en Antigravity (`core/.claude/skills/run-epic/SKILL.md`):**
     - En Bucle §1 (`invoke_subagent` de `phase-runner`): indicar que en Antigravity, si la fase lleva `> **Modo:** ligero` (o es documental/mecánica) y el orquestador corre en un modelo de mayor coste o cuota restringida (p. ej. `Neon` o `Claude`), se puede pasar `Model: "flash"` explícitamente en `invoke_subagent`; en el resto se deja `inherit` (o se elige `Gemini 4 Hydrogen (Medium)` para el `/run-epic` completo).
     - En `docs/modos.md` (para no inflar contexto en runtime): añadir una subsección breve **«Elección de modelo en Google Antigravity (Google AI Pro)»** con los datos medidos:
       - `/run-epic` de correcciones o fases bien acotadas → `Gemini 4 Hydrogen (Medium)`
       - `/run-epic` estructural/complejo → `Gemini 4 Neon (Medium)` (o `Orchestrator`)
       - `/plan-epic` y `/review-epic` → `Gemini 4 Neon (Medium)` o el pool separado de `Claude Sonnet 5.5` (sesión única de ~4–6 M tokens con ~96 % de caché, sin pausas >5 min por subagentes)
       - **Evitar `/run-epic` completo sobre Claude en Google AI Pro:** la cuota de terceros es pequeña (~7.5 M tokens por ventana de 5 h), `phase-runner` hereda el modelo y las esperas >5 min de cada fase vencen el caché de 5 min de Anthropic.
  3. **Reforzar `explorer` en `plan-epic/SKILL.md` y `review-epic/SKILL.md`:**
     - Asegurar que ambos recuerdan usar `explorer` (`flash_lite`) para barridos iniciales de `.ai/BACKLOG.md` (filas abiertas/diferidas), `FEATURES.md` o búsqueda transversal de símbolos antes de hacer `grep`/`read_file` masivos en el hilo principal.
     - **Nota:** `plan-epic/SKILL.md` y `review-epic/SKILL.md` no entran en `ejecutor` ni `plan-fase` de `measure-context.sh`, así que no afectan a `tests/context-baseline.txt`.
  4. **`core/bin/end-session.sh`:**
     - Antes de tocar `end-session.sh`, comprobar con `grep -rn 'end-session' tests/` si algún test aserta el texto exacto cuando faltan `CLAUDE_CODE_SESSION_ID` y `CLAUDE_PID`.
     - Si algún test aserta `sin CLAUDE_CODE_SESSION_ID`, mantenerlo en entornos sin pista de Antigravity, o detectar Antigravity (p. ej. si existe `.git/phase-runtime/agy-last-transcript` o variable de entorno `ANTIGRAVITY_*` / `AGY_*`) para salir silenciosamente (`exit 0`) sin el aviso de «fuera de Claude Code» cuando se invoca desde `/sync-main` en Antigravity.

---

### P9. Tests de regresión, estructura y empaquetado (`core 3.2.0`)

- **Archivos:** `tests/run.sh`, `tests/structure.sh`, `core/core.json`, `core/CHANGELOG.md`, `tests/context-baseline.txt` (si aplica).
- **Tests nuevos en `tests/run.sh` (`test_antigravity`):**
  1. Actualizar aserciones allow de `guard-write.sh` y `guard-bash.sh` a `[ "$out" = '{}' ]`.
  2. **Escapes Unicode `protojson`:**
     - `guard-bash.sh` bloquea `echo x \u003e .ai/protocol.lock` y `echo x \u003e config/app.php` (`No tocar`).
     - `guard-bash.sh` bloquea `git commit -m "ok" \u0026\u0026 rm -rf /tmp/x`.
     - `guard-bash.sh` permite heredoc con escapes `cat \u003c\u003c'EOF'\nrm -rf /\nEOF` (devuelve `{}`).
     - `guard-bash.sh` + `budget-tracker.sh` (`perf_t0` / `perf_close_t0`) registran `bin/verify.sh --fast` limpio cuando reciben `bash bin/verify.sh --fast 2\u003e\u00261` (`2\u003e\u00261`).
  3. **Aislamiento de subagentes:**
     - Crear transcripts sintéticos para un subagente `reviewer` (`{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"# Revisor de una fase..."}`) y un `phase-runner` (`{"type":"SYSTEM_MESSAGE","source":"SYSTEM_SDK","content":"# Ejecutor de una fase..."}`), además del `main` (`{"type":"USER_INPUT","source":"USER_EXPLICIT","content":"/run-epic"}`).
     - Verificar que `budget-tracker.sh` NO crea `budget-<rev_cid>` ni `budget-<pr_cid>`, NO sobrescribe `agy-last-transcript` ni `agy-last-main-sid`, y SÍ cierra `t0` para scripts de `phase-runner`.
     - Verificar que `guard-bash.sh` bloquea `rm -f foo` / `git commit -m x` / `echo x \u003e foo` para el `reviewer`, pero permite `git diff` y `git status`.
     - Verificar que `phase-brief.sh` no inyecta `Estado de la fase` al subagente `reviewer`, y sí al `main`.
     - Verificar que `perf-log.sh gate` lee el `budget-$MAIN_SID` del orquestador aunque exista otro `budget-*` más reciente.
  4. **Exclusión de UI en `budget-tracker.sh` y `PreInvocation --emit`:**
     - Enviar `PostToolUse` con `toolCall.name = "update_focus"` y verificar que no incrementa `budget-$MAIN_SID`.
     - Verificar fast-path de `--emit` con JSON normal y sin mensaje pendiente (`{}`).
  5. **`session-tokens.sh` con `transcript_full.jsonl` y coexistencia Claude:**
     - Crear un `.jsonl` falso de Claude Code en `$CLAUDE_CONFIG_DIR/projects/<proj>/old.jsonl` con `touch -d '2026-12-01 00:00:00'` (o `TZ=UTC touch -t ...`), y `agy-last-transcript` apuntando a un `transcript_full.jsonl` más reciente con un subagente hijo (`invoke_subagent` + `GENERIC` con `conversationId`).
     - Verificar que `CLAUDE_CODE_SESSION_ID='' sh bin/session-tokens.sh --out ...` elige el de Antigravity (NO `old.jsonl`), escribe `=== sesión <uuid> · ...` (NO `transcript_full`), reporta `orígenes: 2 (sesión + 1 subagentes)` y desglose por modelo.
     - Probar `--epic` con un `perf-epic_01-demo.tsv` que incluya tanto `MAIN_CID` como `SUB_CID`, verificando que NO duplica los tokens del subagente y que lo clasifica bajo `Por tipo de origen` (`reviewer` / `phase-runner`).
  6. **`perf-log.sh report` en Antigravity:**
     - Verificar que `perf-log.sh report --final 01-demo` puebla `## Agentes` con las filas del `phase-runner` y `reviewer` sintetizadas desde el transcript.
- **Checks nuevos en `tests/structure.sh` (§11):**
  - Verificar que `core/.agents/hooks.json` no usa `"matcher": "*"` en `PostToolUse` (para que no vuelvan a colarse herramientas de UI).
  - Verificar que `core/.agents/agents/reviewer.md` no cita `.claude/agents/reviewer.md`.
- **Versionado y changelog:**
  - Subir `version` en `core/core.json` de `3.1.0` a `3.2.0`.
  - Documentar todos los cambios en `core/CHANGELOG.md` bajo `## 3.2.0`.
  - Si `bin/measure-context.sh` reporta cambio > 3 % en `revisor` (por el adelgazamiento en `P7`), actualizar `laravel revisor` en `tests/context-baseline.txt` con su nota fechada.

---

## 4. Verificación y criterios de aceptación

Al terminar `P1`–`P9`, la sesión ejecutora debe correr y comprobar todo en verde:

1. **Sintaxis POSIX (`sh` / `dash`):**
   ```sh
   dash -n core/bin/hooks/*.sh core/bin/perf-log.sh core/bin/session-tokens.sh core/bin/end-session.sh
   ```
   *(y `shellcheck` si está disponible en el entorno)*
2. **Estructura y manifiestos:**
   ```sh
   sh tests/structure.sh
   ```
   Debe terminar con `✓ tests/structure.sh: el núcleo y los stacks cuadran con sus manifiestos`.
3. **Suite completa de tests (los 3 stacks):**
   ```sh
   sh tests/run.sh
   ```
   Debe pasar 0 fallos en `run_kit` (`laravel`, `nextjs`, `expo`), `test_structure`, `test_hooks`, `test_hooks_epic`, `test_antigravity` y `test_perf_log`. *(Si el entorno dispone de Docker/Alpine, opcionalmente validar `tests/run.sh` en busybox `ash` para asegurar el `awk` de `P1`.)*
4. **Presupuesto de contexto:**
   - Validado dentro de `tests/run.sh` (`test_context`), o manualmente instalando limpio en `/tmp` y corriendo `sh bin/measure-context.sh --detail`.
5. **Prueba de humo read-only sobre transcript real (si `../base-api` sigue presente en disco):**
   ```sh
   CLAUDE_CODE_SESSION_ID='' sh core/bin/session-tokens.sh ~/.gemini/antigravity/brain/7c7d0048-df01-47a1-b90c-c8127b710443/.system_generated/logs/transcript_full.jsonl
   ```
   Debe reportar `orígenes: 18 (sesión + 17 subagentes)` y desglosar `gemini-4-neon-medium` + `gemini-4-hydrogen-tiered-high` sin errores.

---

## 5. Riesgos y trampas conocidos (pitfalls)

1. **Busybox `awk` (Alpine):** no soporta `strtonum()`, `asort()`, ni `gensub()`. En `P1`, la conversión hexadecimal debe usar `index("0123456789abcdef", tolower(...))` y `sprintf("%c", ...)`.
2. **Portabilidad de `touch -d` y `[ "$a" -nt "$b" ]` en `tests/run.sh`:** en busybox/macOS, `touch -t 202612010000` es más portable que `touch -d`. Para comparar fechas en `session-tokens.sh`, si quieres evitar depender de `-nt` en algún `/bin/sh` estricto, puede pasarse `ct` junto a `at` al bloque Python y elegir ahí por `os.path.getmtime()`.
3. **Timing de `SessionStart` en Antigravity:** cuando dispara `SessionStart`, `transcript_full.jsonl` puede medir 0 bytes o no existir aún. Nunca cachear `AGY_ROLE=main` si el archivo no existe o está vacío; devolver `AGY_ROLE=unknown` y esperar al primer `PostToolUse` para fijar el rol.
4. **Strings JSON anidados en `args` de `transcript.jsonl`:** Antigravity guarda `args` de `tool_calls` con comillas JSON serializadas dentro del string (p. ej. `"TypeName": "\"reviewer\""`). Mantener `.strip('"')` en `session-tokens.sh` y `perf-log.sh`.
5. **`tests/structure.sh` línea 450 y `tests/context-baseline.txt`:**
   - Cualquier orden en `core/.agents/hooks.json` sin `[ ! -f "$f" ] ||` rompe `structure.sh`.
   - Cualquier edición en `phase/SKILL.md`, `plan-phase/SKILL.md`, `reviewer.md` o `CLAUDE.md` que cambie > 3 % el recuento de `measure-context.sh` rompe o avisa en `test_context`.
6. **`end-session.sh`:** revisar antes en `tests/run.sh` si hay un test que compruebe su salida por pantalla cuando no existen variables de Claude Code.

---

## 6. Nota sobre el issue abierto `#365` (separado de este plan)

En el repositorio sólo hay **1 issue abierto**: [`wilcarjose/ai-protocol#365`](https://github.com/wilcarjose/ai-protocol/issues/365) (origen: `base-api`, revisión de la épica 38, fila `#77` de `.ai/PROTOCOL.md`):

- **Problema:** en `38/01`, `38/05`, `38/06` y `38/07`, `/review` repitió tres veces el mismo no bloqueante (`#244(c)`, `#247(b)` y `#249(b)`): declarar funciones auxiliares globales sin espacio de nombres en archivos de Pest (`brandsInheritedForTest`, `brandLinksConfig`, etc.), con riesgo de colisión entre tests.
- **Propuesta:** prohibir funciones y constantes globales en archivos de test y usar closures locales o helpers en `tests/Support/`.
- **Dónde aplica realmente:** aunque el issue está etiquetado `[núcleo]`, Pest y `tests/Support/` corresponden a `stacks/laravel/.ai/rules/tests.md` (no al núcleo agnóstico de stack). Se recomienda procesarlo con `/kit-feedback` en su propio PR (`laravel 4.1.1`) o incluirlo en `stacks/laravel/` sólo si el Tech Lead lo pide expresamente al ejecutar este plan.
