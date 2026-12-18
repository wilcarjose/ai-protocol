#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# guard-bash.sh — hook PreToolUse de Bash (.claude/settings.json).
#
# Cierra lo que el «deny» de settings.json no ve porque la orden va envuelta o escribe sin Edit/Write:
#   1. secretos: una orden que LEE o COPIA .env, .env.*, llaves, ~/.ssh… (en cualquier repo, con ruta absoluta);
#   2. el «deny» crítico (push -f, reset --hard, rm -rf, gh pr merge, eas build…) dentro de bash -c, node -e, eval…;
#   3. en una rama phase/<épica>/<fase> o epic/<slug> de /run-epic, escribir (fs, >, >>, tee, sed -i) un archivo «kit» o de «No tocar»;
#   4. el subagente reviewer o explorer (agent_type), que sólo lee: nada que escriba ni cambie el repo.
# git commit y gh pr create|edit sin encadenar otra orden son prosa (mensajes, cuerpos de PR): se saltan 1-3. Los cuerpos
# de heredoc también. Ver lib.sh: sólo sh, awk, grep y, en una fase con marca de escritura, un git.
# ─────────────────────────────────────────────────────────────────────────────
# shellcheck disable=SC2034  # LOCKF, PHF y TARGET los lee prot_awk (lib.sh)
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

CMD=$(hook_cmd)
[ -n "$CMD" ] || allow_exit
AT=$(json_str agent_type)

# Log de desempeño (perf-log.sh): en una rama de trabajo, un script de bin/ o un git commit guarda su t0 en
# $R_RT/t0-<tool_use_id> («tipo nombre», su fecha de modificación es el t0); budget-tracker (PostToolUse) lo lee, cierra el evento y lo borra. Sólo
# pasa por aquí lo que lleva «bin/*.sh» o «git commit»: lo demás no paga ni un proceso. Sin procesos extra: lee .git/HEAD con el shell (fast_repo_info).
perf_t0() {
    tool_use_id; [ -n "$TID" ] || return 0
    # Un subagente no deja t0 (quedaría huérfano), salvo el ejecutor de run-epic (phase-runner, con o sin espacio de nombres).
    case $HOOK_IN in *'"agent_id"'*) [ -z "$(json_str agent_id)" ] || case $AT in phase-runner|*:phase-runner|*/phase-runner) ;; *) return 0 ;; esac ;; esac
    case $CMD in
        *'git commit'*)
            _k=commit; _n=${ORIG#*-m }
            _n=${_n#[\"\']}
            # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
            case $_n in '$('*) _n=${_n#*"$NL"} ;; esac
            _n=${_n%%:*}
            case $_n in ''|*[!a-z0-9\(\)!-]*) _n='?' ;; esac ;;
        *)
            # «sh|bash bin/<x>.sh» sólo cuenta en posición de orden: al inicio o tras ; & | ( $( salto de línea,
            # «timeout <n> » o «cd <dir> && ». CMD ya no lleva cuerpos de heredoc.
            _k=script; _rest=$CMD; _pre=''; _n=''
            while :; do
                case $_rest in *'sh bin/'*) ;; *) return 0 ;; esac
                _b=${_rest%%sh bin/*}; _rest=${_rest#*sh bin/}
                _pre=$_pre$_b
                _q=$_pre; case $_q in *ba) _q=${_q%ba} ;; esac
                _q=${_q%"${_q##*[!	 ]}"}
                _ok=0
                case $_q in
                    ''|*';'|*'&'|*'|'|*'('|*"$NL") _ok=1 ;;
                    *timeout*) _w=${_q##*[	 ]}; _q=${_q%"$_w"}; _q=${_q%"${_q##*[!	 ]}"}
                        case $_q in timeout|*[!A-Za-z0-9_]timeout) _ok=1 ;; esac ;;
                esac
                _pre=${_pre}sh\ bin/
                [ "$_ok" = 1 ] || continue
                _n=${_rest%%[!A-Za-z0-9._-]*}; _a=${_rest#"$_n"}
                break
            done
            case $_n in perf-log.sh|'') return 0 ;; esac
            _a=${_a%%[\`\"\'\;\&\|]*}; _a=${_a%%"$NL"*}; _a=${_a%%" 2>"*}; _a=${_a%%" >"*}
            _a=${_a%"${_a##*[!	 ]}"}
            case $_a in *[[:cntrl:]]*) _a='' ;; ????????????????????????????????????????*) _a=${_a%"${_a#????????????????????????????????????????}"} ;; esac
            _n="bin/$_n$_a" ;;
    esac
    _c=$(hook_cwd)
    fast_repo_info "$_c" || repo_info "${_c:-.}" || return 0
    in_work && perf_on || return 0
    [ -d "$R_RT" ] || mkdir -p "$R_RT" 2> /dev/null
    # El t0 es la fecha de modificación del archivo (budget-tracker la lee con stat): sin date en PreToolUse.
    printf '%s\t%s\n' "$_k" "$_n" > "$R_RT/t0-$TID" 2> /dev/null || true
}
ORIG=$CMD

# Los cuerpos de heredoc (<<'EOF' … EOF) son texto que se escribe en un archivo, no órdenes.
case $CMD in
    *'<<'*)
        CMD=$(printf '%s\n' "$CMD" | awk '
            BEGIN { Q = sprintf("%c", 39) }
            skip { t = $0; if (dash) sub(/^\t+/, "", t); if (t == tag) skip = 0; next }
            {
                print
                a = index($0, "<<")
                if (a == 0 || substr($0, a + 2, 1) == "<") next
                r = substr($0, a + 2); dash = (substr(r, 1, 1) == "-"); if (dash) r = substr(r, 2)
                if (match(r, "^[ \t]*[\"" Q "\\\\]?[A-Za-z_][A-Za-z0-9_]*")) {
                    w = substr(r, 1, RLENGTH); sub("^[ \t]*[\"" Q "\\\\]?", "", w)
                    tag = w; skip = 1
                }
            }') ;;
esac

case $CMD in *'git commit'*|*'sh bin/'*.sh*) perf_t0 ;; esac

# quoted MODO: awk sobre CMD con los literales entre comillas enmascarados (misma longitud).
#   sep → imprime 1 si hay un separador de shell fuera de comillas (; && || | $( ` salto de línea).
#   ro  → imprime el primer segmento o redirección que escribe (para reviewer y explorer).
quoted() {
    CMD=$CMD awk -v mode="$1" '
        function mask(c,   i, n, ch, q, m) {
            n = length(c); q = ""; m = ""
            for (i = 1; i <= n; i++) {
                ch = substr(c, i, 1)
                if (q == "") {
                    if (ch == "\\") { m = m "_"; i++; if (i <= n) m = m "_"; continue }
                    if (ch == "\"" || ch == Q) q = ch
                    m = m ch
                } else if (ch == q) { q = ""; m = m ch }
                else if (ch == "\\" && q == "\"") { m = m "_"; i++; if (i <= n) m = m "_" }
                else m = m "_"
            }
            return m
        }
        function bad_redir(c, m,   p, t, s) {
            s = 1
            while ((p = index(substr(m, s), ">")) > 0) {
                p += s - 1; s = p + 1
                if (substr(m, p + 1, 1) == ">") { p++; s = p + 1 }
                if (substr(m, p + 1, 1) == "&") continue
                t = substr(c, p + 1); sub(/^[ \t]+/, "", t); sub(/[ \t;|&)].*$/, "", t)
                gsub("^[\"" Q "]|[\"" Q "]$", "", t)
                if (t == "/dev/null" || index(t, "/tmp/") == 1 || index(t, "$TMPDIR") == 1 || index(t, "${TMPDIR") == 1) continue
                return 1
            }
            return 0
        }
        function bad_seg(g) {
            sub(/^[ \t]+/, "", g)
            while (g ~ /^[A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]/) sub(/^[A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]+/, "", g)
            if (g ~ /^(rm|mv|cp|mkdir|touch|chmod|ln|tee|truncate|dd)([ \t]|$)/) return 1
            if (g ~ /^sed[ \t]+(-[A-Za-z]*i|--in-place)/) return 1
            if (g ~ /^git[ \t]+(add|commit|push|reset|checkout|switch|restore|rebase|merge|cherry-pick|revert|tag|clean|apply|am|pull|fetch|config|update-ref)([ \t]|$)/) return 1
            if (g ~ /^git[ \t]+(stash[ \t]+(push|pop|drop|apply)|worktree[ \t]+(add|remove)|branch[ \t]+-[dDmM])/) return 1
            if (g ~ /^(npm|pnpm|yarn|composer)[ \t]+(install|i|ci|add|update|remove|require)([ \t]|$)/) return 1
            if (g ~ /^npx([ \t]|$)/) return 1
            if (g ~ /^(ba)?sh[ \t]+bin\/verify\.sh/) return 1
            return 0
        }
        BEGIN { Q = sprintf("%c", 39); c = ENVIRON["CMD"]; m = mask(c) }
        END {
            if (mode == "sep") { if (m ~ /[;|`\n]|&&|\$\(/) print 1; exit }
            if (bad_redir(c, m)) { print "una redirección fuera de /tmp"; exit }
            g = m
            gsub(/&&|\|\||\$\(/, "\001", g); gsub(/[;|`\n&]/, "\001", g)
            n = split(g, seg, "\001")
            for (i = 1; i <= n; i++) if (bad_seg(seg[i])) { t = seg[i]; sub(/^[ \t]+/, "", t); print t; exit }
        }' < /dev/null
}

# 1-3 se saltan en un git commit o gh pr create|edit sin otra orden encadenada.
SKIP=0
case $CMD in
    'git commit'*|'gh pr create'*|'gh pr edit'*)
        [ -n "$(quoted sep)" ] || SKIP=1 ;;
esac

if [ "$SKIP" = 0 ]; then
    # 1. Secretos: un token de secreto Y una palabra que lee o copia contenido.
    #    «.env» con frontera a ambos lados (así .envrc, process.env e import.meta.env no casan); .env.* salvo
    #    .example y .testing; .key y .pem sólo como nombre de archivo (en un script en línea, sólo tras / o comilla).
    HIT=$(CMD=$CMD awk '
        BEGIN {
            Q = sprintf("%c", 39); c = ENVIRON["CMD"]
            inl = (c ~ /(^|[ \t;|&(])(node[ \t]+-[ep]|python3?[ \t]+-c|php[ \t]+-r|perl[ \t]+-e|ruby[ \t]+-e)/)
            L = inl ? "[/\"" Q "]" : "[ \t/\"" Q "=]"
            B = "($|[ \t\"" Q "|;)>])"
            tok = 0
            if (c ~ ("(^|" "[ \t/\"" Q "=]" ")\\.env" B)) tok = 1
            s = c
            while (!tok && match(s, "(^|[ \t/\"" Q "=])\\.env\\.[A-Za-z0-9_.-]+")) {
                t = substr(s, RSTART, RLENGTH); sub(/^[^.]*/, "", t)
                if (t != ".env.example" && t != ".env.test" "ing") tok = 1
                s = substr(s, RSTART + RLENGTH)
            }
            if (!tok && (index(c, "id_rsa") || index(c, "id_ed25519") || index(c, "credentials.json") || index(c, "~/.ssh/") || index(c, "~/.aws/") || index(c, ".config/gh/hosts.yml"))) tok = 1
            if (!tok && c ~ (L "[A-Za-z0-9_-]+\\.(key|pem)" "($|[ \t\"" Q "|)>])")) tok = 1
            if (!tok) exit
            if (c ~ /(^|[^A-Za-z0-9_.-])(cat|head|tail|sed|awk|grep|egrep|rg|less|more|strings|xxd|od|base64|jq|cut|sort|diff|cmp|source|cp|mv|scp|rsync|curl|tee|node|python3?|php|perl|ruby|xargs)([ \t;|&)]|$)/) print "x"
        }' < /dev/null)
    [ -z "$HIT" ] || deny_msg "la orden lee o copia un secreto (.env, llaves, ~/.ssh…): no lo hagas; si hace falta una variable nueva, añádela a \`.env.example\` y dilo en el RESULTADO"

    # 2. El «deny» crítico: en Claude dentro de envoltorios (fuera ya decide el deny nativo); en Antigravity siempre.
    CRIT_RE='git[[:space:]]+push[^;|&]*([[:space:]]-f|[[:space:]]--force|[[:space:]]\+|:|[[:space:]/]main([^A-Za-z0-9_-]|$)|[[:space:]]-d([[:space:]]|$)|--delete|--mirror|--all|--tags)|git[[:space:]]+reset[[:space:]]+--hard|rm[[:space:]]+-[a-z]*(rf|fr)|rm[[:space:]]+-r[[:space:]]+-f|gh[[:space:]]+pr[[:space:]]+merge|gh[[:space:]]+api[^;|&]*(statuses|check-runs)|git[[:space:]]+remote|php[[:space:]]+artisan[[:space:]]+(migrate:fresh|db:wipe)|(^|[^A-Za-z0-9_-])eas(-cli)?[[:space:]]+(build|update|submit)'
    if [ "$HOOK_HARNESS" = agy ]; then
        if printf '%s' "$CMD" | grep -Eq "$CRIT_RE|(^|[[:space:];|&(])(wget|ssh)([[:space:]]|$)"; then
            deny_msg "orden denegada por el protocolo (push forzado o a main, reset --hard, rm -rf, gh pr merge, status a mano, git remote, migrate:fresh, eas build, wget/ssh…): STOP & ASK"
        fi
        WCWD=$(hook_cwd)
        if fast_repo_info "${WCWD:-}" || repo_info "${WCWD:-.}"; then
            lock_stack
            case $R_STACK in
                laravel)
                    if printf '%s' "$CMD" | grep -Eq '(^|[[:space:];|&(])composer[[:space:]]+remove([[:space:]]|$)'; then
                        deny_msg "composer remove está denegado por el protocolo (stack laravel): STOP & ASK"
                    fi ;;
                nextjs)
                    if printf '%s' "$CMD" | grep -Eq '(^|[[:space:];|&(])(npm[[:space:]]+(audit[[:space:]]+fix|install|uninstall|update)|yarn[[:space:]]+add|pnpm[[:space:]]+add|npx[[:space:]]+prettier)([[:space:]]|$)'; then
                        deny_msg "la orden está denegada por el protocolo (stack nextjs: usa npm ci o npm i --save-exact): STOP & ASK"
                    fi ;;
                expo)
                    if printf '%s' "$CMD" | grep -Eq '(^|[[:space:];|&(])(npm[[:space:]]+(audit[[:space:]]+fix|install|uninstall|update)|yarn[[:space:]]+add|pnpm[[:space:]]+add|eas[[:space:]]|npx[[:space:]]+(--yes[[:space:]]+)?eas-cli|npx[[:space:]]+expo[[:space:]]+(login|prebuild|run))([[:space:]]|$)'; then
                        deny_msg "la orden está denegada por el protocolo (stack expo: usa npm ci / npm i --save-exact; eas/prebuild/run los lanza la persona): STOP & ASK"
                    fi ;;
            esac
        fi
    elif printf '%s' "$CMD" | grep -Eq '(^|[^A-Za-z0-9_-])(bash|sh)[[:space:]]+-c|node[[:space:]]+-[ep]|python3?[[:space:]]+-c|php[[:space:]]+-r|(^|[^A-Za-z0-9_-])(eval|xargs)([[:space:]]|$)'; then
        if printf '%s' "$CMD" | grep -Eq "$CRIT_RE"; then
            deny_msg "la orden esconde, dentro de bash -c, node -e o similar, algo que settings.json deniega (push forzado o a main, reset --hard, rm -rf, gh pr merge, status a mano, git remote, migrate:fresh, eas build…): STOP & ASK"
        fi
    fi

    # 3. En una fase, escribir un archivo del kit o de «No tocar» sin pasar por Edit/Write.
    case $CMD in
        *writeFileSync*|*appendFileSync*|*copyFileSync*|*renameSync*|*rmSync*|*unlinkSync*|*'sed -i'*|*tee*|*'>'*)
            WCWD=$(hook_cwd)
            if repo_info "${WCWD:-.}" && in_work && [ -f "$R_TOP/.ai/protocol.lock" ]; then
                LOCKF=$R_TOP/.ai/protocol.lock
                phase_file
                PHF=$R_PH
                HIT=$(prot_awk cmd < /dev/null) || HIT=''
                [ -z "$HIT" ] || prot_deny "$HIT"
            fi ;;
    esac
fi

# 4. Los subagentes de sólo lectura. agent_type puede traer un espacio de nombres (p. ej. «equipo:reviewer»).
if [ -z "$AT" ] && [ "$HOOK_HARNESS" = agy ]; then
    if [ -z "${R_RT:-}" ]; then
        WCWD=$(hook_cwd)
        fast_repo_info "${WCWD:-}" || repo_info "${WCWD:-.}" || true
    fi
    SID=$(hook_sid)
    [ -n "$SID" ] || SID=nosesion
    case $SID in *[!A-Za-z0-9_-]*) SID=$(printf '%s' "$SID" | tr -c 'A-Za-z0-9_-' _) ;; esac
    agy_session_role "$(hook_tp)" "$SID"
    case $AGY_ROLE in
        sub:reviewer) AT=reviewer ;;
        sub:explorer) AT=explorer ;;
    esac
fi
case $AT in
    reviewer|explorer|*:reviewer|*:explorer|*/reviewer|*/explorer)
        V=$(quoted ro)
        if [ -n "$V" ]; then
            AGENT=${AT##*[:/]}
            CFG_DIR=.claude; [ "$HOOK_HARNESS" != agy ] || CFG_DIR=.agents
            deny_msg "el agente \`$AGENT\` solo lee (\`$CFG_DIR/agents/$AGENT.md\`): «$V» escribe o cambia el repo"
        fi ;;
esac
allow_exit
