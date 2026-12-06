#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# check-plan.sh — lo que de un plan de fase se comprueba sin leerlo.
#
# ◆ QUÉ COMPRUEBA (las fases de una épica, antes de ejecutarlas)
#   P1  §5: un criterio asigna una variable que zsh reserva (`status=`, `path=`)      error
#   P2  §5: un criterio lleva comillas invertidas dentro de la orden                  error
#   P3  ### Crear: el archivo ya existe en el árbol                                    error
#   P4  ### Modificar / ### Borrar: el archivo no existe                               error
#   P5  ### Borrar: un documento de .ai/ aún lo cita y no está en ### Modificar        error
#   P6  §9: un ámbito de commit no está registrado (RULES.md §Ámbitos de commit,
#       COMMIT-SCOPES.md, phase-<NN>-<FF>, o lo registra la fila 1)                    error
#   P7  §5: una orden la deniega .claude/settings.json o la rechaza bin/hooks/guard-bash.sh   aviso
#   P8  §5: un `grep` con `$` sin -F ni comillas simples                               aviso
#   P9  ### Crear / Modificar / Borrar: la ruta cae en «No tocar» (su ruta líder o las encadenadas)  error
#   P10 épica `> **Ejecución:** run-epic` (.claude/skills/run-epic/SKILL.md): no declara `Rama base`; ≤ EPIC_MAX_PHASES
#       fases; las intermedias llevan en §5 `bin/verify.sh --fast` y al menos un test focalizado; el «Criterio de cierre»
#       lleva el `bin/verify.sh` completo; las fases [humano]/[entorno]/operación/validación externa sólo van al final,
#       sin fases de código detrás; las fases HECHA o ESPERA_EVIDENCIA (cerradas con /phase) no cuentan ni se miran   error
#   P3, P4 y P5 se saltan en una fase que ya empezó (HECHA, EN_CURSO, BLOQUEADA,
#   VERIFICACION_ROJA, ESPERA_EVIDENCIA). Un archivo que crea (P4) o borra (P3) una fase
#   anterior de la épica que aún no está HECHA se da por bueno: las fases se redactan por
#   adelantado.
#   De cada viñeta de ### Crear, ### Modificar y ### Borrar se toma el primer token
#   entre comillas invertidas y los encadenados a él con «, », « y », « o » o « e »;
#   se descartan los comodines (* ? [ { <), los que llevan espacios y los que no
#   tienen ni «/» ni «.».
#
# ◆ USO
#   sh bin/check-plan.sh [--strict] [<NN-slug> [<FF>]]
#     sin argumentos   la épica y la fase activas de .ai/STATE.md
#     solo la épica    todas sus phase-*.md
#     --strict         los avisos (⚠) también hacen fallar
#
# ◆ CONTRATO
#   Sale 0 en verde, 1 en rojo, 2 si el uso está mal. Sólo lee. POSIX sh + awk, sin comm.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

usage() { echo 'uso: sh bin/check-plan.sh [--strict] [<NN-slug> [<FF>]]' >&2; exit 2; }
ROOT=$(cd "$(dirname "$0")/.." && pwd)
AI=$ROOT/.ai
STRICT=0
E=''; FF=''
for a in "$@"; do
    case $a in
        --strict) STRICT=1 ;;
        -*) usage ;;
        *) if [ -z "$E" ]; then E=$a; elif [ -z "$FF" ]; then FF=$a; else usage; fi ;;
    esac
done
case $FF in ''|[0-9][0-9]|[0-9][0-9][a-z]) ;; *) usage ;; esac
if [ -z "$E" ]; then
    # shellcheck disable=SC2046  # dos palabras: la épica y la fase, o «—»
    set -- $(awk '
        index($0, "- **Épica activa:** ") == 1 { e = substr($0, length("- **Épica activa:** ") + 1) }
        index($0, "- **Fase activa:** ") == 1  { f = substr($0, length("- **Fase activa:** ") + 1) }
        END { gsub(/[ `\/]/, "", e); gsub(/[ `]/, "", f); print (e == "" ? "—" : e), (f == "" ? "—" : f) }' "$AI/STATE.md" 2> /dev/null)
    E=${1:-—}; FF=${2:-—}
    [ "$E" != '—' ] || { echo '✗ check-plan: no hay fase activa en .ai/STATE.md; pasa <NN-slug> [<FF>]' >&2; exit 2; }
    [ "$FF" != '—' ] || FF=''
fi
[ -d "$AI/epics/$E" ] || { printf '✗ check-plan: no existe .ai/epics/%s\n' "$E" >&2; exit 2; }
[ -z "$FF" ] || [ -f "$AI/epics/$E/phase-$FF.md" ] || { printf '✗ check-plan: no existe .ai/epics/%s/phase-%s.md\n' "$E" "$FF" >&2; exit 2; }

TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT
TAB=$(printf '\t')
NL='
'
ERRS=0; WARNS=0

# Los ámbitos válidos: los transversales de RULES.md §Ámbitos de commit y los de COMMIT-SCOPES.md (sus líneas con
# {{RELLENAR son el ejemplo de la plantilla).
SCOPES=$NL
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
if [ -f "$AI/RULES.md" ]; then
    SCOPES=$SCOPES$(awk '/^## .*Ámbitos de commit/ { f = 1; next } f && /^## / { exit } f && /^- Del dominio/ { exit } f' "$AI/RULES.md" \
        | grep -o '`[a-z0-9-]*`' | tr -d '`')$NL
fi
# shellcheck disable=SC2016
[ ! -f "$AI/project/COMMIT-SCOPES.md" ] || SCOPES=$SCOPES$(grep -v '{{RELLENAR' "$AI/project/COMMIT-SCOPES.md" | grep -o '`[a-z0-9-]*`' | tr -d '`')$NL

# Los deny de Bash de .claude/settings.json, uno por línea (con «:*» final leído como «*»).
DENY=$NL
if [ -f "$ROOT/.claude/settings.json" ]; then
    DENY=$DENY$(awk 'index($0, "\"deny\":") { f = 1; next } f && /^ *\]/ { exit } f' "$ROOT/.claude/settings.json" \
        | grep -oE '"Bash\([^"]*\)"' | sed 's/^"Bash(//; s/)"$//; s/:\*$/*/')$NL
fi
GUARD=$ROOT/bin/hooks/guard-bash.sh

# El JSON de un payload de Bash para guard-bash.sh: \ → \\, " → \" y los saltos de línea → \n.
json_esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }'; }

# La cabecera «Estado» de una fase.
phase_state() { sed -n '/^> \*\*Estado:\*\*/{s/^> \*\*Estado:\*\* *\([A-Z_]*\).*/\1/;p;q;}' "$1"; }

# extract <fase.md>: «C|M|D<TAB>ruta» (la primera de la viñeta y las encadenadas), «K|B|W<TAB>texto» (span de un criterio, span con doble backtick o línea de bloque
# con backtick), «N<TAB>ruta» (la ruta líder de una viñeta de «No tocar» y las encadenadas) y «S<TAB>n<TAB>ámbitos<TAB>fila» (§9), «X<TAB>fila» (una fila de §9 sin tipo(ámbito):).
extract() {
    awk '
        { line = $0 }
        c { e = index(line, "-->"); if (e == 0) next; line = substr(line, e + 3); c = 0 }
        { while ((s = index(line, "<!--")) > 0) { rest = substr(line, s + 4); e = index(rest, "-->")
              if (e > 0) line = substr(line, 1, s - 1) substr(rest, e + 3)
              else { line = substr(line, 1, s - 1); c = 1; break } } }
        /^## / { h = substr(line, 4); sub(/^[0-9]+[a-z]?\. */, "", h); sub(/ +$/, "", h)
                 sec = (h == "Archivos") ? "A" : (h == "Criterios de éxito") ? "K" : (h == "Plan de commits") ? "P" : ""; ks = ""; fence = 0; next }
        /^---/ { sec = ""; next }
        sec == "A" && /^### / { t = substr(line, 5); sub(/ +$/, "", t); ks = (t == "Crear") ? "C" : (t == "Modificar") ? "M" : (t == "Borrar") ? "D" : (t == "No tocar") ? "N" : ""; next }
        sec == "A" && ks == "N" && line ~ /^[ \t]*[-*] / {
            if (line ~ /salvo|excepto/) next
            sub(/^[ \t]*[-*][ \t]+/, "", line)
            while (substr(line, 1, 1) == "`") {
                line = substr(line, 2); b = index(line, "`"); if (b == 0) break
                tok = substr(line, 1, b - 1); line = substr(line, b + 1)
                if (tok !~ /[ \t]/ && tok ~ /[\/.]/) { sub(/^\.\//, "", tok); print "N\t" tok }
                if (match(line, /^(,[ \t]+|[ \t]+[yoe][ \t]+)`/)) line = substr(line, RLENGTH); else break
            }
            next }
        sec == "A" && ks != "" && line ~ /^[ \t]*[-*] / {
            a = index(line, "`"); if (a == 0) next
            line = substr(line, a)
            while (substr(line, 1, 1) == "`") {
                line = substr(line, 2); b = index(line, "`"); if (b == 0) break
                tok = substr(line, 1, b - 1); line = substr(line, b + 1)
                if (tok !~ /[*?[{<]/ && tok !~ /[ \t]/ && (index(tok, "/") || index(tok, "."))) { sub(/^\.\//, "", tok); print ks "\t" tok }
                if (match(line, /^(,[ \t]+|[ \t]+[yoe][ \t]+)`/)) line = substr(line, RLENGTH); else break
            }
            next }
        sec == "K" && line ~ /^[ \t]*(```|~~~)/ { fence = !fence; next }
        sec == "K" && fence { if (index(line, "`")) print "W\t" line; next }
        sec == "K" && line ~ /^[ \t]*- \[[ xX]\]/ {
            n = length(line); i = 1
            while (i <= n) {
                if (substr(line, i, 1) != "`") { i++; continue }
                j = i; while (substr(line, j, 1) == "`") j++
                run = j - i; fence_s = substr(line, i, run)
                k = index(substr(line, j), fence_s); if (k == 0) break
                txt = substr(line, j, k - 1); gsub(/^ +| +$/, "", txt)
                print (run >= 2 ? "B" : "K") "\t" txt
                i = j + k - 1 + run
            }
            next }
        sec == "P" && line ~ /^\| *[0-9]+ *\|/ {
            split(line, col, "|"); num = col[2]; gsub(/ /, "", num); cm = col[3]; gsub(/^ +| +$/, "", cm); gsub(/`/, "", cm)
            if (match(cm, /^[a-z]+\([^)]*\)!?: /)) { sc = substr(cm, index(cm, "(") + 1); sc = substr(sc, 1, index(sc, ")") - 1); gsub(/ /, "", sc)
                                                    print "S\t" num "\t" sc "\t" cm }
            else print "X\t" cm
        }
    ' "$1"
}

in_list() { case "$2" in *"$NL$1$NL"*) return 0 ;; esac; return 1; }

# nt_hit <ruta>: imprime la ruta de «No tocar» (NT) que cubre la ruta dada (igual, dentro de una carpeta «x/» o un glob).
nt_hit() {
    while IFS= read -r _t; do
        [ -n "$_t" ] || continue
        # shellcheck disable=SC2254  # en la rama «*\**», $_t es un glob a propósito (entrada del plan con «*»)
        case $_t in
            */) case $1 in "$_t"*) printf '%s' "$_t"; return 0 ;; esac ;;
            *\**) case $1 in $_t) printf '%s' "$_t"; return 0 ;; esac ;;
            *) [ "$1" != "$_t" ] || { printf '%s' "$_t"; return 0; } ;;
        esac
    done <<EOF_NT
$NT
EOF_NT
    return 1
}

# Pendientes de las fases anteriores de la épica que aún no están HECHA (lo que crean y lo que borran, y los ámbitos de
# commit que registran: su COMMIT-SCOPES.md y su fila 1).
PEND_C=$NL; PEND_D=$NL; PEND_S=$NL
printf '◆ check-plan: %s%s\n' "$E" "${FF:+/$FF}"

# P10: la elegibilidad de una épica /run-epic (sólo la lee de su epic-plan.md, como bin/hooks/lib.sh in_epic_run).
EP=$AI/epics/$E/epic-plan.md
if [ -f "$EP" ] && head -n 40 "$EP" | grep -q '^> \*\*Ejecución:\*\* run-epic'; then
    E_ERR=''; E_WARN=''
    grep -q '^> \*\*Rama base:\*\*' "$EP" \
        && E_ERR="$E_ERR  P10 épica run-epic con «Rama base»: la rama es epic/$E y no cabe además una rama base (quita una de las dos)$NL"
    cfgn() { # VAR DEFECTO: el entorno gana; si no, .ai/project/verify.conf («VAR=n» o «VAR=${VAR:-n}»)
        _v=$(eval "printf '%s' \"\${$1:-}\""); case $_v in ''|*[!0-9]*) _v=''
            [ ! -f "$AI/project/verify.conf" ] || _v=$(awk -v k="$1" 'index($0, k "=") == 1 { v = substr($0, length(k) + 2); sub(/^\$\{[A-Za-z_]+:-/, "", v); sub(/[}# \t].*$/, "", v); if (v ~ /^[0-9]+$/) r = v } END { print r }' "$AI/project/verify.conf") ;; esac
        case $_v in ''|*[!0-9]*|0) _v=$2 ;; esac; printf '%s' "$_v"; }
    MAXP=$(cfgn EPIC_MAX_PHASES 8)
    # Una épica a medias (fases ya cerradas con /phase) cuenta sólo lo que le queda por ejecutar: las HECHA y las
    # ESPERA_EVIDENCIA no cuentan ni se les exige nada (ya se hicieron, con otro flujo).
    NPH=0
    # shellcheck disable=SC2013  # números de fase de dos cifras: una palabra por fila
    for _r in $(awk '/^## Fases/ { f = 1; next } f && /^## / { exit } f && /^\| *[0-9][0-9]/ { split($0, c, "|"); gsub(/ /, "", c[2]); print c[2] }' "$EP"); do
        case $(phase_state "$AI/epics/$E/phase-$_r.md" 2> /dev/null) in HECHA|ESPERA_EVIDENCIA) ;; *) NPH=$((NPH + 1)) ;; esac
    done
    [ "$NPH" -le "$MAXP" ] || E_ERR="$E_ERR  P10 épica run-epic con $NPH fases por ejecutar: EPIC_MAX_PHASES es $MAXP (pártela o súbelo en .ai/project/verify.conf)$NL"
    awk '/^## Criterio de cierre/ { f = 1; next } f && /^## / { exit } f' "$EP" | grep -q 'bash bin/verify\.sh' \
        || E_ERR="$E_ERR  P10 épica run-epic: su «Criterio de cierre» no lleva la casilla de \`bash bin/verify.sh\` completo$NL"
    # Las fases en orden: las intermedias llevan el verify --fast y tests focalizados; la cola [humano]/[entorno] es final.
    LAST=''; TAIL=''
    for ph in "$AI/epics/$E"/phase-*.md; do
        [ -f "$ph" ] || continue
        case $(phase_state "$ph") in HECHA|ESPERA_EVIDENCIA) ;; *) LAST=$ph ;; esac
    done
    for ph in "$AI/epics/$E"/phase-*.md; do
        [ -f "$ph" ] || continue
        f=${ph##*/}; f=${f#phase-}; f=${f%.md}
        case $(phase_state "$ph") in HECHA|ESPERA_EVIDENCIA) continue ;; esac
        crit=$(awk '/^## .*Criterios de éxito/ { s = 1; next } s && /^(## |---)/ { exit } s && /^[ \t]*- \[[ xX]\]/' "$ph")
        tipo=$(sed -n 's/^> \*\*Tipo:\*\* *\([^ ·]*\( externa\)\{0,1\}\).*/\1/p' "$ph" | head -n 1)
        cola=''
        case $tipo in operación|'validación externa') cola=1 ;; esac
        printf '%s\n' "$crit" | grep -qE '^[[:space:]]*- \[[ xX]\] \[(humano|entorno)\]' && cola=1
        if printf '%s\n' "$crit" | grep -qE '^[[:space:]]*- \[[ xX]\] \[(humano|entorno)\]'; then
            E_WARN="$E_WARN  P10 phase-$f: casilla [humano]/[entorno] de fase; se retira en core 3.0.0 (docs/plan-test-epic.md §Contrato nuevo: /test-epic, casilla del Criterio de cierre de la épica o «No verificado aquí»)$NL"
        fi
        if [ -n "$cola" ]; then TAIL=$TAIL$f' '
        elif [ -n "$TAIL" ]; then
            E_ERR="$E_ERR  P10 phase-$f es de código y va detrás de la cola [humano]/[entorno]/operación (fase(s) ${TAIL% }): esas sólo van al final$NL"
        fi
        if [ "$ph" != "$LAST" ] && [ -z "$cola" ]; then
            printf '%s\n' "$crit" | grep -q 'bash bin/verify\.sh --fast' \
                || E_ERR="$E_ERR  P10 phase-$f (intermedia de run-epic): §5 no lleva «- [ ] bash bin/verify.sh --fast en verde»$NL"
            [ "$(printf '%s\n' "$crit" | grep -vc 'bash bin/verify\.sh --fast')" -gt 0 ] \
                || E_ERR="$E_ERR  P10 phase-$f (intermedia de run-epic): §5 no lleva tests focalizados además del verify --fast$NL"
        fi
    done
    if [ -n "$E_ERR" ]; then
        printf '  ✗ epic-plan (run-epic)\n'; printf '%s' "$E_ERR" | sed 's/^/    /'
        ERRS=$((ERRS + $(printf '%s' "$E_ERR" | wc -l)))
    else printf '  ✓ epic-plan (run-epic: %s fase(s), tope %s)\n' "$NPH" "$MAXP"; fi
    if [ -n "$E_WARN" ]; then
        printf '  ⚠ epic-plan (run-epic): contrato antiguo (aviso sin coste hasta core 3.0.0: no cuenta con --strict)\n'; printf '%s' "$E_WARN" | sed 's/^/    /'
    fi
fi
for ph in "$AI/epics/$E"/phase-*.md; do
    [ -f "$ph" ] || continue
    f=${ph##*/}; f=${f#phase-}; f=${f%.md}
    st=$(phase_state "$ph")
    extract "$ph" > "$TMPD/rec"
    if [ -z "$FF" ] || [ "$f" = "$FF" ]; then
        started=''
        case $st in HECHA|EN_CURSO|BLOQUEADA|VERIFICACION_ROJA|ESPERA_EVIDENCIA) started=1 ;; esac
        P_ERR=''; P_WARN=''
        MODS=$NL; row1=''; NT=$NL
        while IFS="$TAB" read -r kind a b c; do
            case $kind in M) MODS=$MODS$a$NL ;; N) NT=$NT$a$NL ;; S) [ "$a" != 1 ] || row1=$c ;; esac
        done < "$TMPD/rec"
        while IFS="$TAB" read -r kind a b c; do
            case $kind in
                K)  case $a in
                        status=*|path=*|*[!A-Za-z0-9_]status=*|*[!A-Za-z0-9_]path=*)
                            P_ERR="$P_ERR  P1 §5: «$a» asigna una variable que zsh reserva (status, path): usa rc, o escríbela para bash -c$NL" ;;
                    esac
                    case $a in
                        *' '*)
                            case $a in
                                *'grep '*'$'*)
                                    case $a in *' -F'*|*' -'[A-Za-z]*F*|*"'"*) ;; *) P_WARN="$P_WARN  P8 §5: «$a» busca un «\$» sin -F ni comillas simples$NL" ;; esac ;;
                            esac
                            hit=''
                            while IFS= read -r pat; do
                                [ -n "$pat" ] || continue
                                # shellcheck disable=SC2254  # el patrón del deny es un glob
                                case $a in $pat) hit=$pat; break ;; esac
                            done <<EOF
$DENY
EOF
                            if [ -n "$hit" ]; then P_WARN="$P_WARN  P7 §5: «$a» encaja con el deny «Bash($hit)» de .claude/settings.json$NL"
                            elif [ -f "$GUARD" ]; then
                                json=$(printf '{"session_id":"cp","cwd":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "$ROOT" "$(json_esc "$a")")
                                printf '%s' "$json" | sh "$GUARD" > /dev/null 2>&1; rc=$?
                                case $rc in
                                    0) ;;
                                    2) P_WARN="$P_WARN  P7 §5: bin/hooks/guard-bash.sh rechaza «$a»$NL" ;;
                                    *) P_WARN="$P_WARN  P7 §5: no se pudo evaluar con guard-bash «$a»$NL" ;;
                                esac
                            else P_WARN="$P_WARN  P7 §5: no se pudo evaluar con guard-bash «$a» (falta bin/hooks/guard-bash.sh)$NL"; fi ;;
                    esac ;;
                B)  P_ERR="$P_ERR  P2 §5: «$a» usa comillas invertidas dentro de la orden (doble backtick): la herramienta las toma por una sustitución$NL" ;;
                W)  P_ERR="$P_ERR  P2 §5: la línea de bloque «$a» lleva comillas invertidas dentro de la orden$NL" ;;
                C)  [ -z "$started" ] || continue
                    h=$(nt_hit "$a") && P_ERR="$P_ERR  P9 ### Crear: $a cae en «No tocar» ($h)$NL"
                    if [ -e "$a" ] || [ -e "$ROOT/$a" ]; then in_list "$a" "$PEND_D" || P_ERR="$P_ERR  P3 ### Crear: $a ya existe en el árbol$NL"; fi ;;
                M|D) [ -z "$started" ] || continue
                    h=$(nt_hit "$a") && P_ERR="$P_ERR  P9 ### $([ "$kind" = M ] && echo Modificar || echo Borrar): $a cae en «No tocar» ($h)$NL"
                    p=${a%/}
                    if [ ! -e "$ROOT/$p" ] && ! in_list "$a" "$PEND_C"; then P_ERR="$P_ERR  P4 ### $([ "$kind" = M ] && echo Modificar || echo Borrar): $a no existe$NL"; fi
                    if [ "$kind" = D ] && [ -e "$ROOT/$p" ] && [ -f "$ROOT/$p" ]; then
                        grep -rlF -- "$p" "$AI" 2> /dev/null > "$TMPD/cites"
                        while IFS= read -r d; do
                            r=${d#"$ROOT"/}
                            case $r in .ai/PROTOCOL.md|.ai/archive/*|.ai/epics/*) continue ;; esac
                            case $MODS in *"$NL$r$NL"*) ;; *) P_ERR="$P_ERR  P5 ### Borrar: $a sigue citado en $r, que no está en ### Modificar$NL" ;; esac
                        done < "$TMPD/cites"
                    fi ;;
                S)  for one in $(printf '%s' "$b" | tr ',' ' '); do
                        case $one in phase-[0-9]*-[0-9]*) case ${one#phase-} in *[!0-9a-z-]*) ;; *) continue ;; esac ;; esac
                        printf '%s\n' "$one" | grep -qE '^phase-[0-9]+-[0-9]+[a-z]?$|^epic-[0-9]+$' && continue
                        in_list "$one" "$SCOPES" && continue
                        in_list "$one" "$PEND_S" && continue
                        case $MODS in *"$NL.ai/project/COMMIT-SCOPES.md$NL"*) case $row1 in *"$one"*) continue ;; esac ;; esac
                        P_ERR="$P_ERR  P6 §9 fila $a: el ámbito «$one» no está registrado (RULES.md §Ámbitos de commit, COMMIT-SCOPES.md)$NL"
                    done ;;
                X)  P_ERR="$P_ERR  P6 §9: la fila «$a» no tiene el formato tipo(ámbito): …$NL" ;;
            esac
        done < "$TMPD/rec"
        if [ -n "$P_ERR" ]; then
            printf '  ✗ phase-%s (%s)\n' "$f" "$st"; printf '%s' "$P_ERR" | sed 's/^/    /'
            ERRS=$((ERRS + $(printf '%s' "$P_ERR" | wc -l)))
        fi
        if [ -n "$P_WARN" ]; then
            printf '  ⚠ phase-%s (%s)\n' "$f" "$st"; printf '%s' "$P_WARN" | sed 's/^/    /'
            WARNS=$((WARNS + $(printf '%s' "$P_WARN" | wc -l)))
        fi
        [ -n "$P_ERR$P_WARN" ] || printf '  ✓ phase-%s (%s)\n' "$f" "$st"
    fi
    if [ "$st" != HECHA ]; then
        regs=''; r1s=''
        while IFS="$TAB" read -r kind a b c; do
            case $kind in
                C) PEND_C=$PEND_C$a$NL ;;
                D) PEND_D=$PEND_D$a$NL ;;
                M) [ "$a" != .ai/project/COMMIT-SCOPES.md ] || regs=1 ;;
                S) [ "$a" != 1 ] || r1s=$b ;;
            esac
        done < "$TMPD/rec"
        # Lo que esta fase registra en COMMIT-SCOPES.md (con su fila 1) vale para las siguientes, aunque aún no esté escrito.
        if [ -n "$regs" ]; then
            for one in $(printf '%s' "$r1s" | tr ',' ' '); do PEND_S=$PEND_S$one$NL; done
        fi
    fi
done

if [ "$ERRS" -gt 0 ]; then echo "✗ check-plan: $ERRS error(es), $WARNS aviso(s)"; exit 1; fi
if [ "$WARNS" -gt 0 ] && [ "$STRICT" -eq 1 ]; then echo "✗ check-plan --strict: $WARNS aviso(s)"; exit 1; fi
echo "✓ check-plan: el plan cuadra con el árbol${WARNS:+ ($WARNS aviso(s))}" | sed 's/ (0 aviso(s))//'
exit 0
