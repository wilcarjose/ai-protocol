# shellcheck shell=sh
# ─────────────────────────────────────────────────────────────────────────────
# bin/hooks/lib.sh — lo común de los hooks de Claude Code del kit. Se carga con «. lib.sh»; no se ejecuta.
#
# Los hooks son barreras contra los errores de un agente que coopera, no contención de un adversario. Todos fallan
# abiertos (exit 0) ante un error de entorno: sin git, sin lock, sin archivo de fase, JSON roto. Sólo salen con 2
# cuando una regla casa. Sólo usan sh, awk, sed, git, grep, find y tail (sin jq ni python: el kit corre en Alpine).
# ─────────────────────────────────────────────────────────────────────────────
NL=$(printf '\n_'); NL=${NL%_}
HOOK_IN=$(cat 2> /dev/null || true)

# json_str CLAVE: el primer valor de cadena de esa clave del payload, desescapado (\" \\ \n \t \/). Lee todo el
# payload (una línea o varias) y deja de buscar al llegar a "tool_response", para que la salida de una orden no falsee
# agent_id, cwd ni session_id. Una comilla escapada (\") no abre ni cierra nada. \uXXXX se deja tal cual.
json_str() {
    case $HOOK_IN in *"\"$1\""*) ;; *) return 0 ;; esac
    printf '%s' "$HOOK_IN" | awk -v key="$1" '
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
                        else if (c == "u") out = out "\\"
                    }
                    out = out c; i++
                }
                printf "%s", out
                exit
            }
        }'
}

# deny_msg MENSAJE: lo dice a Claude por stderr y bloquea la herramienta (exit 2).
deny_msg() { printf '[ai-protocol] %s\n' "$1" >&2; exit 2; }

# repo_info DIR: R_TOP (raíz), R_BR (rama) y R_RT (.git/phase-runtime de este worktree, absoluta) con un solo git.
# Falla (1) fuera de un repo o sin commits.
repo_info() {
    _ri=$(git -C "$1" rev-parse --show-toplevel --abbrev-ref HEAD --git-path phase-runtime 2> /dev/null) || return 1
    R_TOP=${_ri%%"$NL"*}; _ri=${_ri#*"$NL"}
    R_BR=${_ri%%"$NL"*}; R_RT=${_ri#*"$NL"}
    [ -n "$R_TOP" ] && [ -n "$R_BR" ] && [ -n "$R_RT" ] || return 1
    case $R_RT in /*) ;; *) R_RT=$1/$R_RT ;; esac
}

# in_phase: ¿la rama es phase/<épica>/<fase>?
in_phase() { case $R_BR in phase/*/*) return 0 ;; esac; return 1; }

# phase_file: R_PH = el archivo de la fase de la rama (.ai/epics/<épica>/phase-<FF>.md) o, si no existe, el «Archivo de
# la fase» de .ai/STATE.md. Vacío si no hay ninguno.
phase_file() {
    R_PH=''
    _e=${R_BR#phase/}
    _f=$R_TOP/.ai/epics/${_e%%/*}/phase-${_e#*/}.md
    if [ -f "$_f" ]; then R_PH=$_f; return 0; fi
    [ -f "$R_TOP/.ai/STATE.md" ] || return 0
    _f=$(sed -n 's/^- \*\*Archivo de la fase:\*\* *//p' "$R_TOP/.ai/STATE.md" | tr -d '`' | head -n 1)
    case $_f in ''|—) return 0 ;; esac
    [ -f "$R_TOP/$_f" ] && R_PH=$R_TOP/$_f
    return 0
}

# is_secret RUTA: ¿es un secreto, en cualquier repo y con ruta absoluta? Sólo mira el nombre y unos directorios.
is_secret() {
    case $1 in
        */.ssh/*|*/.aws/*|*/.config/gh/*|.ssh/*|.aws/*) return 0 ;;
    esac
    case ${1##*/} in
        .env.example|.env.test""ing) return 1 ;;
        .env|.env.*|*.pem|*.key|id_rsa*|id_ed25519*|credentials.json|*.p8|*.p12|*.jks|*.keystore) return 0 ;;
    esac
    return 1
}

# prot_awk MODO: el awk que carga el lock (LOCKF) y el «### No tocar» de la fase (PHF) y decide sobre un destino.
# MODO path: TARGET es una ruta relativa al repo; imprime «kit RUTA» o «nt TOKEN» si casa, nada si no.
# MODO cmd:  CMD es una orden de shell; imprime lo mismo si ESCRIBE (marca de escritura) sobre una ruta protegida.
# Lee todo de ENVIRON (las barras invertidas del payload no pasan por -v).
prot_awk() {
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
