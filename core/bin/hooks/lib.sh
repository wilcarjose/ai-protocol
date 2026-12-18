# shellcheck shell=sh
# ─────────────────────────────────────────────────────────────────────────────
# bin/hooks/lib.sh — lo común de los hooks del kit (Claude Code y Google Antigravity). Se carga con «. lib.sh»; no se ejecuta.
#
# Los hooks son barreras contra los errores de un agente que coopera, no contención de un adversario. Todos fallan
# abiertos (exit 0) ante un error de entorno: sin git, sin lock, sin archivo de fase, JSON roto. En Claude Code salen
# con 2 al bloquear; en Antigravity salen con 0 e imprimen {"decision":"deny","reason":"..."} en stdout. Sólo usan sh,
# awk, sed, git, grep, find y tail (sin jq ni python: el kit corre en Alpine).
# ─────────────────────────────────────────────────────────────────────────────
NL=$(printf '\n_'); NL=${NL%_}
HOOK_IN=$(cat 2> /dev/null || true)
HOOK_HARNESS=claude
case $HOOK_IN in *'"hookEventName"'*|*'"toolCall"'*) HOOK_HARNESS=agy ;; esac

# json_str CLAVE: el primer valor de cadena de esa clave del payload, desescapado (\" \\ \n \t \/ y \u00XX ASCII). Lee todo el
# payload (una línea o varias) y deja de buscar al llegar a "tool_response", para que la salida de una orden no falsee
# agent_id, cwd ni session_id. Una comilla escapada (\") no abre ni cierra nada. \uXXXX no-ASCII se deja tal cual.
json_str() {
    case $HOOK_IN in *"\"$1\""*) ;; *) return 0 ;; esac
    printf '%s' "$HOOK_IN" | awk -v key="$1" '
        function hex2(h,   a, b) {
            a = index("0123456789abcdef", tolower(substr(h, 1, 1))) - 1
            b = index("0123456789abcdef", tolower(substr(h, 2, 1))) - 1
            return (a >= 0 && b >= 0) ? (a * 16 + b) : -1
        }
        function find(s, pat, from,   p) {
            while ((p = index(substr(s, from), pat)) > 0) {
                p += from - 1
                if (p == 1 || substr(s, p - 1, 1) != "\\") return p
                from = p + 1
            }
            return 0
        }
        { s = s $0 " " }
        END {
            t = find(s, "\"tool_response\"", 1)
            if (t > 0) s = substr(s, 1, t - 1)
            pat = "\"" key "\""; from = 1; n = length(s)
            while ((p = find(s, pat, from)) > 0) {
                i = p + length(pat)
                while (substr(s, i, 1) ~ /[ \t]/) i++
                if (substr(s, i, 1) != ":") { from = p + 1; continue }
                i++
                while (substr(s, i, 1) ~ /[ \t]/) i++
                if (substr(s, i, 1) != "\"") { from = p + 1; continue }
                i++; out = ""
                while (i <= n) {
                    c = substr(s, i, 1)
                    if (c == "\"") break
                    if (c == "\\") {
                        i++; c = substr(s, i, 1)
                        if (c == "n") c = "\n"
                        else if (c == "t") c = "\t"
                        else if (c == "r") c = ""
                        else if (c == "u") {
                            if (i + 4 <= n && substr(s, i + 1, 4) ~ /^00[0-9a-fA-F][0-9a-fA-F]$/) {
                                code = hex2(substr(s, i + 3, 2))
                                if (code == 9) { c = "\t"; i += 4 }
                                else if (code == 10) { c = "\n"; i += 4 }
                                else if (code == 13) { c = ""; i += 4 }
                                else if (code >= 32 && code <= 126) { c = sprintf("%c", code); i += 4 }
                                else out = out "\\"
                            } else {
                                out = out "\\"
                            }
                        }
                    }
                    out = out c; i++
                }
                printf "%s", out
                exit
            }
        }'
}

# tool_use_id: TID = el id de la llamada (Claude: tool_use_id; Antigravity: toolCall.id) o vacío.
# Sin awk: sólo expansiones de parámetros. Sirve para casar el t0 de PreToolUse con el evento de PostToolUse.
# shellcheck disable=SC2034  # TID lo leen los hooks que hacen «source» de este archivo
tool_use_id() {
    TID=''
    case $HOOK_IN in
        *'"tool_use_id"'*) _t=${HOOK_IN##*\"tool_use_id\"}; _t=${_t#*:}; _t=${_t#*\"}; _t=${_t%%\"*} ;;
        *'"toolCall"'*'"id"'*) _t=${HOOK_IN#*\"toolCall\"}; _t=${_t#*\"id\"}; _t=${_t#*:}; _t=${_t#*\"}; _t=${_t%%\"*} ;;
        *) return 0 ;;
    esac
    case $_t in ''|*[!A-Za-z0-9_-]*) ;; *) TID=$_t ;; esac
}

# Helpers de payload dual-harness (Claude snake_case vs Antigravity camelCase/protojson).
hook_cwd() { json_str cwd; }
hook_cmd() { if [ "$HOOK_HARNESS" = agy ]; then json_str CommandLine; else json_str command; fi; }
hook_path() {
    if [ "$HOOK_HARNESS" = agy ]; then json_str Path
    else _hp=$(json_str file_path); [ -n "$_hp" ] || _hp=$(json_str notebook_path); printf '%s' "$_hp"; fi
}
hook_sid() {
    if [ "$HOOK_HARNESS" = agy ]; then json_str conversationId
    else _hs=$(json_str session_id); [ -n "$_hs" ] || _hs=${CLAUDE_CODE_SESSION_ID:-}; printf '%s' "$_hs"; fi
}
hook_tp() { if [ "$HOOK_HARNESS" = agy ]; then json_str transcriptPath; else json_str transcript_path; fi; }
hook_tool() {
    if [ "$HOOK_HARNESS" = agy ]; then
        case $HOOK_IN in *'"toolCall"'*'"name"'*)
            _ht=${HOOK_IN#*\"toolCall\"}; _ht=${_ht#*\"name\"}; _ht=${_ht#*:}; _ht=${_ht#*\"}; printf '%s' "${_ht%%\"*}" ;; esac
    else json_str tool_name; fi
}

# json_escape TEXTO: escapa para valor de cadena JSON (POSIX/busybox awk).
json_escape() {
    printf '%s' "$1" | awk '
        { s = (NR == 1 ? $0 : s "\n" $0) }
        END {
            gsub(/\\/, "\\\\", s)
            gsub(/"/, "\\\"", s)
            gsub(/\r/, "", s)
            gsub(/\t/, "\\t", s)
            gsub(/\n/, "\\n", s)
            printf "%s", s
        }'
}

# deny_msg MENSAJE: bloquea la herramienta según el contrato del harness activo.
deny_msg() {
    if [ "$HOOK_HARNESS" = agy ]; then
        printf '{"decision":"deny","reason":"[ai-protocol] %s"}\n' "$(json_escape "$1")"
        exit 0
    fi
    printf '[ai-protocol] %s\n' "$1" >&2
    exit 2
}

# allow_exit: salida vacía en ambos harnesses (en Antigravity PreToolUse, «{}» sin «decision» deniega con motivo vacío;
# stdout vacío permite continuar sin saltarse los permisos del harness).
allow_exit() {
    exit 0
}

# inject_msg MENSAJE: inyecta contexto del sistema (SessionStart / PreInvocation en Antigravity).
inject_msg() {
    if [ "$HOOK_HARNESS" = agy ]; then
        printf '{"injectSteps":[{"systemMessage":{"systemMessage":"%s"}}]}\n' "$(json_escape "$1")"
        exit 0
    fi
    printf '%s\n' "$1"
    exit 0
}

# lock_stack: R_STACK = nombre del stack instalado (laravel, nextjs, expo) según .ai/protocol.lock. Sin forks.
# shellcheck disable=SC2034  # R_STACK lo leen los hooks que cargan lib.sh
lock_stack() {
    R_STACK=''
    [ -f "${R_TOP:-}/.ai/protocol.lock" ] || return 0
    while read -r _lk _ln _lv; do
        case $_lk in '#'*|'') continue ;; esac
        [ "$_lk" = package ] || break
        [ "$_ln" = core ] && continue
        R_STACK=$_ln
        return 0
    done < "$R_TOP/.ai/protocol.lock" 2> /dev/null
}

# agy_session_role TP SID: clasifica una sesión de Antigravity en AGY_ROLE (main, sub:phase-runner, sub:reviewer,
# sub:explorer, sub:medidor, sub:other o unknown). Cachea en $R_RT/agy-role-$SID salvo si es unknown o sub:other.
# En transcripts reales de subagente las primeras líneas sólo traen «[Message] ... sender=<PARENT_UUID>» y el encargo:
# busca el TypeName del invoke_subagent en el transcript del padre ($R_RT/agy-transcript-$PARENT_UUID), con respaldo
# por firmas del prompt inicial y encabezados sintéticos.
# shellcheck disable=SC2034  # AGY_ROLE lo leen los hooks que cargan lib.sh
agy_session_role() {
    AGY_ROLE=unknown
    [ "$HOOK_HARNESS" = agy ] || { AGY_ROLE=main; return 0; }
    if [ -n "${R_RT:-}" ] && [ -n "${2:-}" ] && [ -f "$R_RT/agy-role-$2" ]; then
        read -r AGY_ROLE < "$R_RT/agy-role-$2" 2> /dev/null || AGY_ROLE=''
        case $AGY_ROLE in ''|unknown|sub:other) AGY_ROLE=unknown ;; *) return 0 ;; esac
    fi
    if [ -n "${1:-}" ] && [ -s "$1" ]; then
        _ar_head=$(head -n 3 "$1" 2> /dev/null || true)
        case $_ar_head in
            *'"type":"USER_INPUT"'*|*'"type": "USER_INPUT"'*|*'"source":"USER_EXPLICIT"'*|*'"source": "USER_EXPLICIT"'*)
                AGY_ROLE=main ;;
            *'"source":"SYSTEM_SDK"'*|*'"source": "SYSTEM_SDK"'*|*'"type":"SYSTEM_MESSAGE"'*|*'"type": "SYSTEM_MESSAGE"'*)
                _ar_tn=''
                _ar_psid=''
                case $_ar_head in
                    *sender=*)
                        _ar_tmp=${_ar_head#*sender=}
                        _ar_tmp=${_ar_tmp%%[!A-Za-z0-9_-]*}
                        case $_ar_tmp in [0-9a-fA-F]*-*-*-*-*) _ar_psid=$_ar_tmp ;; esac ;;
                esac
                if [ -z "$_ar_psid" ] && [ -n "${R_RT:-}" ] && [ -f "$R_RT/agy-last-main-sid" ]; then
                    read -r _ar_psid < "$R_RT/agy-last-main-sid" 2> /dev/null || _ar_psid=''
                fi
                _ar_ptp=''
                if [ -n "$_ar_psid" ] && [ -n "${R_RT:-}" ] && [ -f "$R_RT/agy-transcript-$_ar_psid" ]; then
                    read -r _ar_ptp < "$R_RT/agy-transcript-$_ar_psid" 2> /dev/null || _ar_ptp=''
                    case $_ar_ptp in
                        */transcript_full.jsonl)
                            [ ! -s "${_ar_ptp%/*}/transcript.jsonl" ] || _ar_ptp=${_ar_ptp%/*}/transcript.jsonl ;;
                    esac
                fi
                if [ -n "$_ar_ptp" ] && [ -s "$_ar_ptp" ] && [ -n "${2:-}" ]; then
                    _ar_tn=$(awk -v sid="$2" -v psid="$_ar_psid" '
                        BEGIN {
                            h = "[0-9a-fA-F]"; h4 = h h h h; h8 = h4 h4
                            ure = h8 "-" h4 "-" h4 "-" h4 "-" h8 h4
                            if (psid != "") seen[psid] = 1
                            qh = 0; qt = 0
                        }
                        index($0, "PLANNER_RESPONSE") > 0 && index($0, "\"tool_calls\"") > 0 && index($0, "\"invoke_subagent\"") > 0 {
                            s = substr($0, index($0, "\"tool_calls\""))
                            while ((k = index(s, "\"invoke_subagent\"")) > 0) {
                                s = substr(s, k + 17)
                                nxt = index(s, "\"invoke_subagent\"")
                                chunk = (nxt > 0) ? substr(s, 1, nxt - 1) : s
                                if (match(chunk, /"(TypeName|type_name)"[ \t]*:[ \t]*"(\\"|[^"])*"/)) {
                                    t = substr(chunk, RSTART, RLENGTH)
                                    sub(/^"[^"]*"[ \t]*:[ \t]*"/, "", t)
                                    sub(/"$/, "", t)
                                    gsub(/\\"/, "", t)
                                    sub(/^.*[:\/]/, "", t)
                                    q[++qt] = t
                                } else {
                                    q[++qt] = ""
                                }
                            }
                            next
                        }
                        index($0, "GENERIC") > 0 && (index($0, "conversationId") > 0 || index($0, "invoke_subagent") > 0) {
                            p = index($0, "conversationId")
                            s = (p > 0) ? substr($0, p) : $0
                            while (match(s, ure)) {
                                u = substr(s, RSTART, RLENGTH)
                                s = substr(s, RSTART + RLENGTH)
                                if (u in seen) continue
                                seen[u] = 1
                                tn = (qh < qt) ? q[++qh] : ""
                                if (u == sid) { print tn; exit }
                            }
                        }' "$_ar_ptp" 2> /dev/null || true)
                fi
                case $_ar_tn in
                    phase-runner|reviewer|explorer|medidor) AGY_ROLE=sub:$_ar_tn ;;
                    *)
                        case $_ar_head in
                            *'# Revisor de una fase'*|*'.claude/agents/reviewer.md'*|*'Revisor de solo lectura'*) AGY_ROLE=sub:reviewer ;;
                            *'# Explorador'*|*'Explorador económico'*) AGY_ROLE=sub:explorer ;;
                            *'# Ejecutor de una fase'*|*'run-epic/fase.md'*|*'modo: fase'*|*'modo: arreglo'*) AGY_ROLE=sub:phase-runner ;;
                            *'# Medidor'*|*'Medidor en flash'*) AGY_ROLE=sub:medidor ;;
                            *)
                                case $_ar_head in
                                    *'revisión:'*|*'revisi\u00f3n:'*)
                                        case $_ar_head in *'base:'*) AGY_ROLE=sub:reviewer ;; *) AGY_ROLE=sub:other ;; esac ;;
                                    *) AGY_ROLE=sub:other ;;
                                esac ;;
                        esac ;;
                esac ;;
            *)
                AGY_ROLE=main ;;
        esac
        case $AGY_ROLE in
            unknown|sub:other) ;;
            *)
                if [ -n "${R_RT:-}" ] && [ -n "${2:-}" ]; then
                    mkdir -p "$R_RT" 2> /dev/null || true
                    printf '%s\n' "$AGY_ROLE" > "$R_RT/agy-role-$2" 2> /dev/null || true
                fi ;;
        esac
    fi
}

# agy_save_transcript TP SID: guarda la ruta del transcript de Antigravity en $R_RT para session-tokens.sh.
agy_save_transcript() {
    [ "$HOOK_HARNESS" = agy ] || return 0
    [ -n "${1:-}" ] && [ -f "$1" ] && [ -n "${2:-}" ] && [ -n "${R_RT:-}" ] || return 0
    mkdir -p "$R_RT" 2> /dev/null || return 0
    [ -f "$R_RT/agy-transcript-$2" ] || printf '%s\n' "$1" > "$R_RT/agy-transcript-$2" 2> /dev/null || true
    case ${AGY_ROLE:-} in
        main)
            printf '%s\n' "$1" > "$R_RT/agy-last-transcript" 2> /dev/null || true
            printf '%s\n' "$2" > "$R_RT/agy-last-main-sid" 2> /dev/null || true ;;
        sub:*) ;;
        *)
            if [ ! -f "$R_RT/agy-last-transcript" ]; then
                printf '%s\n' "$1" > "$R_RT/agy-last-transcript" 2> /dev/null || true
                printf '%s\n' "$2" > "$R_RT/agy-last-main-sid" 2> /dev/null || true
            fi ;;
    esac
}

# repo_info DIR: R_TOP (raíz), R_BR (rama) y R_RT (.git/phase-runtime de este worktree, absoluta) con un solo git.
# Falla (1) fuera de un repo o sin commits.
repo_info() {
    _ri=$(git -C "$1" rev-parse --show-toplevel --abbrev-ref HEAD --git-path phase-runtime 2> /dev/null) || return 1
    R_TOP=${_ri%%"$NL"*}; _ri=${_ri#*"$NL"}
    R_BR=${_ri%%"$NL"*}; R_RT=${_ri#*"$NL"}
    [ -n "$R_TOP" ] && [ -n "$R_BR" ] && [ -n "$R_RT" ] || return 1
    case $R_RT in /*) ;; *) R_RT=$1/$R_RT ;; esac
}

# fast_repo_info DIR: lo mismo que repo_info (R_TOP, R_BR, R_RT) leyendo .git y HEAD con el propio shell, sin lanzar git.
# Falla (1) si DIR no es absoluta, no hay repo, es un HEAD suelto o el .git es raro: quien lo llama usa repo_info.
fast_repo_info() {
    _d=$1; _g=''
    case $_d in /*) ;; *) return 1 ;; esac
    while [ -n "$_d" ]; do
        if [ -d "$_d/.git" ]; then _g=$_d/.git; break; fi
        if [ -f "$_d/.git" ]; then
            read -r _l < "$_d/.git" 2> /dev/null || return 1
            case $_l in 'gitdir: /'*) _g=${_l#gitdir: } ;; *) return 1 ;; esac
            break
        fi
        _d=${_d%/*}
    done
    [ -n "$_g" ] || return 1
    read -r _l < "$_g/HEAD" 2> /dev/null || return 1
    case $_l in 'ref: refs/heads/'?*) R_BR=${_l#ref: refs/heads/} ;; *) return 1 ;; esac
    R_TOP=$_d; R_RT=$_g/phase-runtime
}

# in_phase: ¿la rama es phase/<épica>/<fase>?
in_phase() { case $R_BR in phase/*/*) return 0 ;; esac; return 1; }

# in_epic_run: ¿la rama es epic/<slug> Y la épica se ejecuta con /run-epic? La elegibilidad sale sólo de
# .ai/epics/<slug>/epic-plan.md («> **Ejecución:** run-epic»), nunca de STATE.md. Una epic/<slug> sin esa marca es la
# rama base del flujo por fases: no se protege.
in_epic_run() {
    case $R_BR in epic/?*) ;; *) return 1 ;; esac
    _l=""; _ie=0
    [ -f "$R_TOP/.ai/epics/${R_BR#epic/}/epic-plan.md" ] || return 1
    while [ "$_ie" -lt 40 ] && IFS= read -r _l; do
        case $_l in '> **Ejecución:** run-epic'*) return 0 ;; esac
        _ie=$((_ie + 1))
    done < "$R_TOP/.ai/epics/${R_BR#epic/}/epic-plan.md" 2> /dev/null
    return 1
}

# in_work: ¿una rama de trabajo del kit (fase suelta o épica run-epic)? Lo que protegen los guards.
in_work() { in_phase || in_epic_run; }

# phase_file: R_PH = el archivo de la fase de la rama (.ai/epics/<épica>/phase-<FF>.md) o, si no existe, el «Archivo de
# la fase» de .ai/STATE.md. Vacío si no hay ninguno. En epic/<slug> (run-epic) no hay archivo por rama: la fase activa
# es la de STATE.md.
phase_file() {
    R_PH=''
    case $R_BR in
        epic/*) ;;
        *)
            _e=${R_BR#phase/}
            _f=$R_TOP/.ai/epics/${_e%%/*}/phase-${_e#*/}.md
            if [ -f "$_f" ]; then R_PH=$_f; return 0; fi ;;
    esac
    [ -f "$R_TOP/.ai/STATE.md" ] || return 0
    _f=$(sed -n 's/^- \*\*Archivo de la fase:\*\* *//p' "$R_TOP/.ai/STATE.md" | tr -d '`' | head -n 1)
    case $_f in ''|—) return 0 ;; esac
    [ -f "$R_TOP/$_f" ] && R_PH=$R_TOP/$_f
    return 0
}

# cfg_num VAR DEFECTO: el valor numérico (>0) de VAR en el entorno (gana) o en .ai/project/verify.conf («VAR=n» o
# «VAR=${VAR:-n}»); si no, DEFECTO. Necesita R_TOP.
cfg_num() {
    _v=$(eval "printf '%s' \"\${$1:-}\"")
    case $_v in ''|*[!0-9]*)
        _v=''
        [ ! -f "$R_TOP/.ai/project/verify.conf" ] || _v=$(awk -v k="$1" '
            index($0, k "=") == 1 { v = substr($0, length(k) + 2); sub(/^\$\{[A-Za-z_]+:-/, "", v); sub(/[}# \t].*$/, "", v); if (v ~ /^[0-9]+$/) r = v }
            END { print r }' "$R_TOP/.ai/project/verify.conf" 2> /dev/null) ;;
    esac
    case $_v in ''|*[!0-9]*|0) _v=$2 ;; esac
    printf '%s' "$_v"
}

# perf_on: ¿está encendido el log de desempeño? PERF_LOG=0 en el entorno o en verify.conf lo apaga (por defecto, 1).
perf_on() {
    case ${PERF_LOG:-} in 0) return 1 ;; ?*) return 0 ;; esac
    [ -f "$R_TOP/.ai/project/verify.conf" ] || return 0
    while IFS= read -r _l; do
        # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
        case $_l in 'PERF_LOG=0'|'PERF_LOG=0 '*|'PERF_LOG=0#'*|'PERF_LOG=${PERF_LOG:-0}'*) return 1 ;; esac
    done < "$R_TOP/.ai/project/verify.conf" 2> /dev/null
    return 0
}

# perf_emit EVENTO SID [F1 [F2 [F3]]]: una línea TSV «epoch evento sid f1 f2 f3» (vacío = «-») en $R_RT/perf-<rama con / → _>.tsv. Un solo
# printf >> (atómico bajo PIPE_BUF). NOW (epoch) se pide a date una vez por ejecución del hook. Nunca falla.
perf_emit() {
    [ -n "${NOW:-}" ] || NOW=$(date +%s 2> /dev/null) || return 0
    _pe=$1; _ps=$2; shift 2
    _pb=$R_BR; _pf=''
    case $_pb in *[!A-Za-z0-9._/-]*) _pb=$(printf '%s' "$_pb" | tr -c 'A-Za-z0-9._/-' _) ;; esac
    while :; do
        case $_pb in */*) _pf=$_pf${_pb%%/*}_; _pb=${_pb#*/} ;; *) _pf=$_pf$_pb; break ;; esac
    done
    mkdir -p "$R_RT" 2> /dev/null
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$NOW" "$_pe" "$_ps" "${1:--}" "${2:--}" "${3:--}" >> "$R_RT/perf-$_pf.tsv" 2> /dev/null || true
    return 0
}

# is_secret RUTA: ¿es un secreto, en cualquier repo y con ruta absoluta? Sólo mira el nombre y unos directorios.
is_secret() {
    case $1 in
        */.ssh/*|*/.aws/*|*/.gnupg/*|*/.config/gh/*|*/.expo/*|*/.docker/config.json|*/.kube/config|*/.npmrc|*/.netrc|.ssh/*|.aws/*|.gnupg/*|.expo/*) return 0 ;;
    esac
    case ${1##*/} in
        .env.example|.env.test""ing) return 1 ;;
        .env|.env.*|*.pem|*.key|id_rsa*|id_ed25519*|credentials.json|*.p8|*.p12|*.jks|*.keystore|*.mobileprovision) return 0 ;;
    esac
    return 1
}

# prot_awk MODO: el awk que carga el lock (LOCKF) y el «### No tocar» de la fase (PHF) y decide sobre un destino.
# MODO path: TARGET es una ruta relativa al repo; imprime «kit RUTA» o «nt TOKEN» si casa, nada si no.
# MODO cmd:  CMD es una orden de shell; imprime lo mismo si ESCRIBE (marca de escritura) sobre una ruta protegida.
# Lee todo de ENVIRON (las barras invertidas del payload no pasan por -v).
prot_awk() {
    # shellcheck disable=SC2097,SC2098  # «X=$X awk …»: es para exportar X a ENVIRON; el «$LOCKF» final es un argumento, no una lectura del export
    LOCKF=$LOCKF PHF=${PHF:-} TOP=$R_TOP TARGET=${TARGET:-} CMD=${CMD:-} awk -v mode="$1" '
        function norm(p) { sub(/^\.\//, "", p); return p }
        function glob2re(g,   r, i, c) {
            r = "^"
            for (i = 1; i <= length(g); i++) {
                c = substr(g, i, 1)
                if (c == "*") { r = r ".*"; if (substr(g, i + 1, 1) == "*") i++ }
                else if (index(".+?()|{}^$[]\\", c) > 0) r = r "\\" c
                else r = r c
            }
            return r "$"
        }
        # ¿coincide la ruta p con una protegida? Deja en HIT «kit RUTA» o «nt TOKEN».
        function match_path(p,   i, t) {
            p = norm(p)
            if (p == "") return 0
            if (p == ".ai/protocol.lock") { HIT = "kit " p; return 1 }
            for (i = 1; i <= nk; i++) if (kit[i] == p) { HIT = "kit " p; return 1 }
            for (i = 1; i <= nn; i++) {
                t = nt[i]
                if (substr(t, length(t)) == "/") { if (index(p, t) == 1) { HIT = "nt " t; return 1 } }
                else if (index(t, "*") > 0) { if (p ~ glob2re(t)) { HIT = "nt " t; return 1 } }
                else if (p == t) { HIT = "nt " t; return 1 }
            }
            return 0
        }
        # ¿la ruta o literal x, que puede traer prefijo del repo, cae en lo protegido?
        function check(x) {
            gsub("^[\"" Q "]|[\"" Q ";)]+$", "", x)
            if (x == "" || x ~ /^[&\/]dev/ || x ~ /^&/) return 0
            if (TOP != "" && index(x, TOP "/") == 1) x = substr(x, length(TOP) + 2)
            return match_path(x)
        }
        # el primer literal entre comillas de s a partir de i; deja en RESTO lo que sigue
        function lit(s,   a, b, q, qq) {
            a = match(s, "[\"" Q "`]")
            if (a == 0) return ""
            q = substr(s, a, 1); s = substr(s, a + 1)
            b = index(s, q)
            if (b == 0) return ""
            RESTO = substr(s, b + 1)
            return substr(s, 1, b - 1)
        }
        BEGIN { Q = sprintf("%c", 39); TOP = ENVIRON["TOP"]; nk = 0; nn = 0; sec = 0; cm = 0 }
        FILENAME == ENVIRON["LOCKF"] {
            if ($1 == "file" && $2 == "kit" && $4 != "") kit[++nk] = $4
            next
        }
        FILENAME == ENVIRON["PHF"] {
            line = $0
            if (cm) { e = index(line, "-->"); if (e == 0) next; line = substr(line, e + 3); cm = 0 }
            while ((s = index(line, "<!--")) > 0) {
                rest = substr(line, s + 4); e = index(rest, "-->")
                if (e > 0) line = substr(line, 1, s - 1) substr(rest, e + 3)
                else { line = substr(line, 1, s - 1); cm = 1; break }
            }
            if (line ~ /^#/) { sec = (line ~ /^### No tocar/); next }
            if (!sec || line !~ /^[ \t]*[-*] /) next
            # Sólo cuenta la ruta líder de la viñeta (la que la abre entre comillas invertidas) y las encadenadas a ella
            # con «, », « y », « o » o « e »; una ruta a mitad de frase («Los 7 archivos de `app/` que…») es prosa.
            sub(/^[ \t]*[-*][ \t]+/, "", line)
            while (substr(line, 1, 1) == "`") {
                line = substr(line, 2); b = index(line, "`")
                if (b == 0) break
                tok = substr(line, 1, b - 1); line = substr(line, b + 1)
                if (tok !~ /[ \t]/ && tok ~ /[\/.]/) nt[++nn] = norm(tok)
                if (match(line, /^(,[ \t]+|[ \t]+[yoe][ \t]+)`/)) line = substr(line, RLENGTH)
                else break
            }
            next
        }
        END {
            HIT = ""
            if (mode == "path") { match_path(ENVIRON["TARGET"]); if (HIT != "") print HIT; exit }
            c = ENVIRON["CMD"]
            # marcas de escritura
            if (c !~ /writeFileSync|appendFileSync|copyFileSync|renameSync|rmSync|unlinkSync|sed -i|tee|>/) exit
            # redirecciones > y >> : el token que sigue, con o sin espacio
            s = c
            while ((a = index(s, ">")) > 0) {
                s = substr(s, a + 1)
                if (substr(s, 1, 1) == ">") s = substr(s, 2)
                if (substr(s, 1, 1) == "&") continue
                t = s; sub(/^[ \t]+/, "", t); sub(/[ \t;|&)].*$/, "", t)
                if (check(t)) { print HIT; exit }
            }
            # tee [-a] DEST
            s = c
            while ((a = match(s, /(^|[ \t;|&(])tee[ \t]/)) > 0) {
                s = substr(s, a + RLENGTH); t = s
                while (t ~ /^-[a-z]+[ \t]+/) sub(/^-[a-z]+[ \t]+/, "", t)
                sub(/[ \t;|&)].*$/, "", t)
                if (check(t)) { print HIT; exit }
            }
            # sed -i ... DEST (el último argumento de ese segmento)
            if (match(c, /sed -i[^;|&]*/)) {
                t = substr(c, RSTART, RLENGTH); sub(/[ \t]+$/, "", t); sub(/^.*[ \t]/, "", t)
                if (check(t)) { print HIT; exit }
            }
            # fs: el primer literal; copyFileSync sólo el destino (el segundo) y renameSync los dos
            n = split("writeFileSync appendFileSync rmSync unlinkSync copyFileSync renameSync", fn, " ")
            for (k = 1; k <= n; k++) {
                s = c
                while ((a = index(s, fn[k] "(")) > 0) {
                    s = substr(s, a + length(fn[k]) + 1)
                    RESTO = ""; l1 = lit(s); r = RESTO
                    if (fn[k] != "copyFileSync" && check(l1)) { print HIT; exit }
                    if (fn[k] == "copyFileSync" || fn[k] == "renameSync") {
                        RESTO = ""; l2 = lit(r)
                        if (check(l2)) { print HIT; exit }
                    }
                }
            }
        }' "$LOCKF" ${PHF:+"$PHF"}
}

# prot_deny HIT: el texto de bloqueo según «kit RUTA» o «nt TOKEN».
prot_deny() {
    case $1 in
        kit\ *) deny_msg "\`${1#kit }\` es del kit (\`.ai/protocol.lock\`): una fase no lo modifica — \`.ai/WORKFLOW.md §Archivos del protocolo\`; si hace falta, STOP & ASK" ;;
        nt\ *) deny_msg "\`${1#nt }\` está en «No tocar» de \`${R_PH#"$R_TOP"/}\`: una fase no lo modifica; si hace falta, STOP & ASK" ;;
    esac
}
