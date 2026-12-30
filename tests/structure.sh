#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# tests/structure.sh — el núcleo y los stacks están donde dicen sus manifiestos.
#
# ◆ QUÉ COMPRUEBA
#   1. manifiestos  — core/core.json y cada stacks/<stack>/stack.json tienen
#                     nombre (el de su carpeta) y versión X.Y.Z[-pre]; cada
#                     stack, además, el rango del núcleo y sus gates. Una
#                     carpeta de stacks/ sin stack.json sólo puede tener un
#                     README.md (un stack anunciado, como expo).
#   2. archivos     — «files» y «seed» de cada manifiesto listan exactamente
#                     los archivos de su carpeta, salvo el propio manifiesto y
#                     CHANGELOG.md; ninguno se repite.
#   3. capas        — ningún stack trae un archivo que ya trae el núcleo: el
#                     stack añade, no sobrescribe.
#   4. gates        — los «gates» de stack.json son los `run '<gate>'` de su
#                     bin/verify.sh, que carga bin/verify-lib.sh, cierra cada
#                     lote de gates con flush y acaba en verify_finish.
#   5. referencias  — ningún stack cita un archivo que sólo trae otro stack, ni
#                     la carpeta de otro stack; el núcleo no cita un archivo
#                     que no traigan todos los stacks.
#   6. permisos     — cada orden de `git push` y `gh pr` de phase/cierre.md
#                     (§Entrega y §Fricciones del protocolo), y cada orden de git
#                     de phase/SKILL.md §Rama de la fase, va suelta, y encaja
#                     con un «allow» y con ningún «deny» del
#                     .claude/settings.json de cada stack. Lo mismo cada
#                     `sh bin/…` o `bash bin/…` de un archivo del núcleo,
#                     frente a cada stack, y de un archivo de un stack, frente
#                     al suyo, y sin redirecciones (`--out`, no `>`). §Entrega
#                     firma con bin/signoff.sh, y cada
#                     stack deniega publicar un status a mano (gh api
#                     …/statuses/…): la firma sólo sale del script.
#   7. frontmatter  — cada subagente de core/.claude/agents/ y cada skill de
#                     core/.claude/skills/ usa sólo claves que Claude Code
#                     documenta, y su «name» es el de su archivo o carpeta. Un
#                     subagente fija model (haiku, sonnet, opus, fable, inherit
#                     o un id claude-…), maxTurns (1–150) y, si lo lleva,
#                     effort; ninguno lista Agent en «tools»; reviewer y
#                     explorer no tienen Edit, Write ni NotebookEdit en «tools»
#                     y los niegan en «disallowedTools»; el medidor (que escribe
#                     en su copia) corre en Sonnet. Una skill sólo lleva
#                     model o effort con «context: fork»: en la sesión, cambiar
#                     de modelo vuelve a leer toda la conversación sin caché.
#   8. hooks        — el bloque «hooks» de los settings.json de los stacks es
#                     idéntico byte a byte; cada bin/hooks/X.sh que cita está en
#                     core.json y en core/bin/hooks/, y todo hook (salvo lib.sh)
#                     está citado; cada orden envuelve el script con
#                     «[ ! -f "$f" ] ||»; el deny de Edit de secretos está en los
#                     tres, y ningún deny casa con .env.example ni con el .env de
#                     testing.
#   9. reglas por ruta — cada stack trae un puente stacks/<s>/.claude/rules/<tema>.md
#                     por cada .ai/rules/<tema>.md, y ninguno más; su frontmatter
#                     tiene sólo «paths» (lista YAML, con un glob entre comillas
#                     al menos); el cuerpo cita `.ai/rules/<tema>.md`, no lleva
#                     «@» (sin import) y ocupa 600 bytes o menos.
#  10. enrutado     — /review cita bin/review-route.sh, su paso 4 no decide el
#                     modelo por «CAMBIO AUTORIZADO» y el revisor corre en
#                     Sonnet por defecto; plan-epic, plan-phase y review-epic
#                     mandan las búsquedas a explorer y las mediciones a medidor,
#                     y plan-epic registra el ámbito de commit de la épica;
#                     /run-epic cita sus scripts y /review tiene su modo «Tramo»;
#                     /test-epic se entrega, se anuncia en CLAUDE.md y usa rama phase/.
#
# ◆ FORMATO DE LOS MANIFIESTOS
#   JSON con un valor por línea, como lo escribe cualquier formateador: los
#   scripts lo leen con awk y sed, porque la imagen Alpine de la CI no trae jq.
#
# ◆ USO
#   sh tests/structure.sh
#
# ◆ CONTRATO
#   Sale 0 si todo cuadra y != 0 si no. Sólo lee el repo.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1
TMPD=$(mktemp -d)
trap 'rm -rf "$TMPD"' EXIT

# bad <mensaje>: anota un fallo; vale también desde un subshell (los «| while read»).
bad() { printf '  ✗ %s\n' "$1" | tee -a "$TMPD/problems"; }

# json_str <archivo> <clave>: el valor de una clave de texto («"clave": "valor"» en su línea).
json_str() { sed -n "s/^ *\"$2\": *\"\\(.*\\)\",\\{0,1\\} *\$/\\1/p" "$1" | head -n 1; }

# json_list <archivo> <clave>: los elementos de una lista, uno por línea.
json_list() {
    awk -v k="\"$2\":" '
        !f && index($0, k) { if ($0 ~ /\[ *\]/) exit; f = 1; next }
        f && /^ *\]/ { exit }
        f { l = $0; sub(/^ *"/, "", l); sub(/",? *$/, "", l); if (l != "") print l }' "$1"
}

# pkg_files <carpeta> <manifiesto>: «files» y «seed», ordenados.
pkg_files() { { json_list "$1/$2" files; json_list "$1/$2" seed; } | sort; }

# ── 1 y 2. Manifiestos y archivos ───────────────────────────────────────────
STACKS=''
NSTACKS=0
check_pkg() {
    dir=$1; manifest=$2; name=${dir##*/}
    m="$dir/$manifest"
    printf '◆ %s (%s)\n' "$dir" "$manifest"
    [ "$(json_str "$m" name)" = "$name" ] || bad "$m: «name» no es «$name»"
    json_str "$m" version | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$' \
        || bad "$m: «version» no es X.Y.Z[-pre]"
    if [ "$manifest" = stack.json ]; then
        json_str "$m" core | grep -qE '^>=[0-9][^ ]* <[0-9][^ ]*$' \
            || bad "$m: «core» no es un rango «>=X.Y.Z <X.Y.Z»"
        [ -n "$(json_list "$m" gates)" ] || bad "$m: no declara «gates»"
    fi
    pkg_files "$dir" "$manifest" > "$TMPD/$name.listed"
    uniq -d "$TMPD/$name.listed" | while read -r f; do bad "$m: «$f» aparece más de una vez"; done
    ( cd "$dir" && find . -type f | sed 's#^\./##' ) | grep -vxF -e "$manifest" -e CHANGELOG.md | sort > "$TMPD/$name.real"
    comm -13 "$TMPD/$name.listed" "$TMPD/$name.real" | while read -r f; do bad "$dir/$f no está en $manifest"; done
    comm -23 "$TMPD/$name.listed" "$TMPD/$name.real" | while read -r f; do bad "$m lista «$f», que no existe"; done
    [ -s "$TMPD/$name.listed" ] || bad "$m: no lista ningún archivo"
    # «moved»: «<ruta anterior> <ruta nueva>» de una semilla que el kit renombró (install.sh --upgrade la renombra en el
    # proyecto). La nueva es una semilla del paquete y la anterior ya no la trae.
    json_list "$m" moved | while read -r was now extra; do
        [ -n "$now" ] && [ -z "$extra" ] || { bad "$m: «moved» no es «<ruta anterior> <ruta nueva>»: $was"; continue; }
        json_list "$m" seed | grep -qxF -- "$now" || bad "$m: «moved» renombra a «$now», que no es una semilla del paquete"
        grep -qxF -- "$was" "$TMPD/$name.listed" && bad "$m: «moved» viene de «$was», que el paquete todavía lista"
    done
}

[ -f core/core.json ] || { echo '✗ falta core/core.json'; exit 1; }
check_pkg core core.json
for d in stacks/*/; do
    d=${d%/}
    if [ -f "$d/stack.json" ]; then
        check_pkg "$d" stack.json
        STACKS="$STACKS ${d##*/}"
        NSTACKS=$((NSTACKS + 1))
    else
        printf '◆ %s (anunciado)\n' "$d"
        other=$( cd "$d" && find . -type f | sed 's#^\./##' | grep -vxF README.md )
        [ -z "$other" ] || bad "$d no tiene stack.json y no es sólo un README.md: $(printf '%s' "$other" | tr '\n' ' ')"
    fi
done
[ -n "$STACKS" ] || bad 'no hay ningún stack con stack.json'

# ── 3. El stack añade, no sobrescribe ───────────────────────────────────────
printf '◆ capas (ningún stack trae un archivo del núcleo)\n'
for s in $STACKS; do
    comm -12 "$TMPD/core.listed" "$TMPD/$s.listed" | while read -r f; do bad "stacks/$s/$f ya lo trae el núcleo"; done
done

# ── 4. Gates ────────────────────────────────────────────────────────────────
printf '◆ gates (stack.json frente a los run de bin/verify.sh)\n'
for s in $STACKS; do
    v="stacks/$s/bin/verify.sh"
    [ -f "$v" ] || { bad "stacks/$s no trae bin/verify.sh"; continue; }
    json_list "stacks/$s/stack.json" gates | sort > "$TMPD/$s.gates"
    sed -n "s/^ *run '\\([^']*\\)'.*/\\1/p" "$v" | sort > "$TMPD/$s.runs"
    comm -13 "$TMPD/$s.gates" "$TMPD/$s.runs" | while read -r g; do bad "$v corre el gate «$g», que stack.json no declara"; done
    comm -23 "$TMPD/$s.gates" "$TMPD/$s.runs" | while read -r g; do bad "stacks/$s/stack.json declara el gate «$g», que $v no corre"; done
    # Los gates corren en los lotes de bin/verify-lib.sh: cada run tiene un flush detrás, antes de verify_finish, que
    # es lo que imprime el resultado y sale con él.
    awk '
        /^[ \t]*\. \.\/bin\/verify-lib\.sh[ \t]*$/ { lib = 1 }
        /^[ \t]*run \047/ { if (!open) { g = $0; sub(/^[ \t]*run \047/, "", g); sub(/\047.*/, "", g) } open = 1 }
        /^[ \t]*flush[ \t]*$/ { open = 0 }
        /^[ \t]*verify_finish[ \t]*$/ { fin = 1; if (open) print "el gate «" g "» no tiene un flush detrás antes de verify_finish"; open = 0 }
        END {
            if (!lib) print "no carga bin/verify-lib.sh («. ./bin/verify-lib.sh»)"
            if (!fin) print "no acaba en verify_finish"
        }' "$v" | while read -r m; do bad "$v: $m"; done
done

# ── 5. Referencias entre stacks ─────────────────────────────────────────────
printf '◆ referencias (un stack sólo depende del núcleo)\n'
# refs <paquete> <archivo con rutas>: «archivo<TAB>ruta» por cada ruta que cita un archivo que el paquete lista (su
# manifiesto y su CHANGELOG.md no cuentan: hablan del paquete, no lo usan).
refs() {
    dir=stacks/$1
    [ "$1" = core ] && dir=core
    # Un grep por ruta sobre todos los archivos del paquete, no uno por pareja: con tres stacks eran miles de procesos.
    # Las rutas del kit no llevan espacios.
    files=$(sed "s#^#$dir/#" "$TMPD/$1.listed")
    sort -u "$2" | while read -r p; do
        [ -n "$p" ] || continue
        # shellcheck disable=SC2086  # la lista de archivos se parte a propósito
        grep -lF -- "$p" $files | while read -r f; do printf '%s\t%s\n' "$f" "$p"; done
    done
}
for s in $STACKS; do
    : > "$TMPD/foreign"
    for t in $STACKS; do
        [ "$t" = "$s" ] && continue
        printf 'stacks/%s/\n' "$t" >> "$TMPD/foreign"
        comm -23 "$TMPD/$t.listed" "$TMPD/$s.listed" >> "$TMPD/foreign"
    done
    refs "$s" "$TMPD/foreign" | while IFS="$(printf '\t')" read -r f p; do
        bad "$f cita «$p», que es de otro stack"
    done
done
# Lo que no traen todos los stacks: el núcleo no puede contar con ello.
for s in $STACKS; do cat "$TMPD/$s.listed"; done | sort | uniq -c \
    | awk -v n="$NSTACKS" '$1 < n { print $2 }' > "$TMPD/partial"
refs core "$TMPD/partial" | while IFS="$(printf '\t')" read -r f p; do
    bad "$f cita «$p», que no traen todos los stacks"
done

# ── 6. Las órdenes del núcleo, frente a los permisos ────────────────────────
printf '◆ permisos (las órdenes de la entrega, de la rama y de bin/ frente a .claude/settings.json)\n'
c=core/.claude/skills/phase/cierre.md
r=core/.claude/skills/phase/SKILL.md
# «archivo<TAB>orden». Los marcadores se rellenan como en una fase de verdad: la rama de la fase tiene que encajar
# con «phase/*». Las de bin/ salen de cualquier archivo del núcleo: con «dontAsk», una que no se permite se deniega
# sin preguntar.
# shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
{
    awk '/^## / { f = ($0 == "## Entrega" || $0 == "## Fricciones del protocolo") } f' "$c" \
        | grep -oE '`(git push|gh pr|gh api -X PATCH) [^`]*`' | sed "s#^#$c$(printf '\t')#"
    awk '/^## / { f = ($0 == "## Rama de la fase") } f' "$r" \
        | grep -oE '`git [^`]*`' | sed "s#^#$r$(printf '\t')#"
    while read -r f; do
        grep -oE '`(sh|bash) bin/[^`]*`' "core/$f" | sed "s#^#core/$f$(printf '\t')#"
    done < "$TMPD/core.listed"
} | tr -d '`' | sed 's#<rama de la fase>#phase/01-demo/01#g; s#<rama base>#main#g; s#<[^>]*>#x#g' | sort -u > "$TMPD/orders"
grep -q "^$c" "$TMPD/orders" || bad "$c: §Entrega no tiene ninguna orden de git push ni de gh pr"
grep -q "^$r" "$TMPD/orders" || bad "$r: §Rama de la fase no tiene ninguna orden de git"
grep -qF 'sh bin/protocol-feedback.sh' "$TMPD/orders" || bad "$c: §Fricciones del protocolo no tiene la orden de bin/protocol-feedback.sh"
grep -qF 'sh bin/signoff.sh' "$TMPD/orders" || bad "$c: §Entrega no tiene la orden de bin/signoff.sh"
while IFS="$(printf '\t')" read -r src o; do
    case "$o" in *'&&'*|*'||'*|*';'*|*'|'*|*'<<'*|*'>'*) bad "$src: «$o» no va suelta" ;; esac
done < "$TMPD/orders"

# perms <settings.json> <allow|deny>: los patrones Bash(…) de esa lista, sin el envoltorio.
perms() {
    awk -v k="\"$2\":" 'index($0, k) { f = 1; next } f && /^ *\]/ { exit } f' "$1" \
        | grep -oE '"Bash\([^"]*\)"' | sed 's/^"Bash(//; s/)"$//'
}
# matches <orden> <archivo de patrones>: la orden encaja con alguno, con «*» como comodín, igual que Claude Code.
# shellcheck disable=SC2254  # el patrón va sin comillas a propósito: es un glob
matches() {
    while read -r p; do
        case "$1" in $p) return 0 ;; esac
    done < "$2"
    return 1
}
for s in $STACKS; do
    f=stacks/$s/.claude/settings.json
    [ -f "$f" ] || { bad "stacks/$s no trae .claude/settings.json"; continue; }
    perms "$f" allow > "$TMPD/$s.allow"
    perms "$f" deny > "$TMPD/$s.deny"
    matches 'gh api -X POST repos/x/x/statuses/x -f state=success -f context=verify' "$TMPD/$s.deny" \
        || bad "$f no deniega publicar un status a mano (gh api …/statuses/…): sólo lo publica bin/signoff.sh"
    matches 'git push origin HEAD:main' "$TMPD/$s.deny" \
        || bad "$f no deniega un push con refspec (git push origin HEAD:main)"
    # Claude Code lee un «:*» final como la sintaxis antigua de prefijo: con otro «*» delante, el patrón se toma
    # literal y no encaja nunca. matches() no lo ve, porque en un glob «*:*» sí es comodín.
    cat "$TMPD/$s.allow" "$TMPD/$s.deny" | grep -E '\*.*:\*$' | while read -r p; do
        bad "$f: «Bash($p)» acaba en «:*» con otro «*» delante; Claude Code lo toma como prefijo literal y no encaja nunca (con «:**» es comodín)"
    done
    # Las órdenes de bin/ que citan los archivos del propio stack, sólo frente a sus permisos.
    # shellcheck disable=SC2016  # las comillas invertidas son las del Markdown
    while read -r g; do
        grep -oE '`(sh|bash) bin/[^`]*`' "stacks/$s/$g" | tr -d '`' | sed "s#<[^>]*>#x#g; s#^#stacks/$s/$g$(printf '\t')#"
    done < "$TMPD/$s.listed" | sort -u > "$TMPD/$s.orders"
    while IFS="$(printf '\t')" read -r src o; do
        matches "$o" "$TMPD/$s.allow" || bad "$f no permite «$o», que pide $src"
        if matches "$o" "$TMPD/$s.deny"; then bad "$f deniega «$o», que pide $src"; fi
    done < "$TMPD/orders"
    while IFS="$(printf '\t')" read -r src o; do
        case "$o" in *'&&'*|*'||'*|*';'*|*'|'*|*'<<'*|*'>'*) bad "$src: «$o» no va suelta" ;; esac
        matches "$o" "$TMPD/$s.allow" || bad "$f no permite «$o», que pide $src"
        if matches "$o" "$TMPD/$s.deny"; then bad "$f deniega «$o», que pide $src"; fi
    done < "$TMPD/$s.orders"
done

# ── 7. El frontmatter de los subagentes y de las skills ─────────────────────
printf '◆ frontmatter (claves documentadas; subagentes con modelo y tope de turnos, el revisor y el explorador sin escribir; skills sin cambiar de modelo)\n'
# shellcheck disable=SC2016  # los $ son de awk
awk '
    function has(list, w) { return (" " list " ") ~ ("[ ,]" w "[ ,]") }
    function fin(   k, n, base, agent) {
        if (file == "") return
        n = split(file, P, "/"); agent = (P[n - 1] == "agents"); base = agent ? P[n] : P[n - 1]; sub(/\.md$/, "", base)
        if (!seen) { print file ": no empieza por un frontmatter (---)"; file = ""; return }
        if (V["name"] != base) print file ": name «" V["name"] "» no es «" base "»"
        for (k in K) if (!has(agent ? AK : SK, k)) print file ": la clave «" k "» no es del frontmatter de " (agent ? "un subagente" : "una skill") " de Claude Code"
        if ("effort" in K && !has("low medium high xhigh max", V["effort"])) print file ": effort «" V["effort"] "» no es low, medium, high, xhigh ni max"
        if (agent) {
            if (!("description" in K) || !("tools" in K)) print file ": le falta description o tools"
            if (!has("haiku sonnet opus fable inherit", V["model"]) && V["model"] !~ /^claude-[a-z0-9.-]+$/) print file ": model «" V["model"] "» no es haiku, sonnet, opus, fable, inherit ni un id claude-…"
            if (V["maxTurns"] !~ /^[0-9]+$/ || V["maxTurns"] + 0 < 1 || V["maxTurns"] + 0 > 150) print file ": maxTurns «" V["maxTurns"] "» no es un entero de 1 a 150"
            if (V["tools"] ~ /(^|[ ,])Agent([ ,]|$)/) print file ": tools incluye Agent: un subagente no lanza otros"
            if (has("reviewer explorer", base)) {
                if (V["tools"] ~ /(^|[ ,])(Edit|Write|NotebookEdit)([ ,]|$)/) print file ": tools incluye una herramienta que escribe"
                if (!has(V["disallowedTools"], "Edit") || !has(V["disallowedTools"], "Write") || !has(V["disallowedTools"], "NotebookEdit"))
                    print file ": disallowedTools no niega Edit, Write y NotebookEdit"
            }
            if (base == "medidor" && V["model"] != "sonnet") print file ": el medidor corre en Sonnet, no en «" V["model"] "»"
        } else if ((("model" in K) || ("effort" in K)) && V["context"] != "fork")
            print file ": model o effort sin «context: fork»: cambia el modelo de la sesión, que vuelve a leer toda la conversación sin caché"
        file = ""
    }
    # Las claves que se leen existen siempre: gawk 5.2 aborta al pasar a una función un elemento que no existe.
    FNR == 1 { fin(); file = FILENAME; seen = 0; inm = 0; split("", K); split("", V)
               V["name"] = V["model"] = V["effort"] = V["maxTurns"] = V["tools"] = V["disallowedTools"] = V["context"] = ""
               if ($0 == "---") { seen = inm = 1; next } }
    inm && $0 == "---" { inm = 0; next }
    inm && /^[A-Za-z_][A-Za-z0-9_-]*:/ { k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*:[ \t]*/, "", v); gsub(/^"|"$/, "", v); K[k] = 1; V[k] = v }
    END { fin() }
' AK='name description tools disallowedTools model effort maxTurns color permissionMode skills hooks background isolation memory' \
  SK='name description argument-hint disable-model-invocation user-invocable allowed-tools model effort context agent hooks' \
  core/.claude/agents/*.md core/.claude/skills/*/SKILL.md > "$TMPD/frontmatter" || bad 'el chequeo del frontmatter no terminó (awk)'
while read -r l; do bad "$l"; done < "$TMPD/frontmatter"

printf '◆ hooks (el bloque «hooks» y el deny de secretos de los settings.json)\n'
# hooks_block <settings.json>: el valor de "hooks", hasta que se cierran sus llaves.
hooks_block() {
    awk '
        !f && /^ *"hooks": *\{/ { f = 1 }
        f { print; o = gsub(/\{/, "{"); c = gsub(/\}/, "}"); d += o - c; if (d <= 0) exit }' "$1"
}
first=''
for s in $STACKS; do
    sj=stacks/$s/.claude/settings.json
    hooks_block "$sj" > "$TMPD/hooks.$s"
    [ -s "$TMPD/hooks.$s" ] || { bad "$sj: no declara «hooks»"; continue; }
    if [ -z "$first" ]; then first=$s
    else cmp -s "$TMPD/hooks.$first" "$TMPD/hooks.$s" || bad "$sj: el bloque «hooks» no es idéntico al de stacks/$first/.claude/settings.json"; fi
    # Cada orden envuelve el script con «[ ! -f "$f" ] ||»: sin él, un script ausente (rama vieja) sale con 2 y bloquea todo.
    # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
    grep '"command":' "$TMPD/hooks.$s" | grep -vqF '[ ! -f \"$f\" ] ||' && bad "$sj: una orden de «hooks» no envuelve el script con [ ! -f \"\$f\" ] ||"
    grep -o 'bin/hooks/[A-Za-z0-9_.-]*\.sh' "$TMPD/hooks.$s" | sort -u > "$TMPD/hooks.$s.cited"
    while read -r h; do
        json_list core/core.json files | grep -qxF "$h" || bad "$sj cita «$h», que core.json no lista"
        [ -f "core/$h" ] || bad "$sj cita «$h», que no existe en core/"
    done < "$TMPD/hooks.$s.cited"
    for f in core/bin/hooks/*.sh; do
        h=${f#core/}; [ "$h" = bin/hooks/lib.sh ] && continue
        grep -qxF "$h" "$TMPD/hooks.$s.cited" || bad "$sj no cita «$h»"
    done
    # El deny común: editar un secreto (Edit cubre Write, MultiEdit y NotebookEdit) y el settings.json del kit.
    for e in 'Edit(./.env)' 'Edit(./.env.local)' 'Edit(./.env.production)' 'Edit(./.env.*.local)' 'Edit(**/*.pem)' 'Edit(**/*.key)' \
        'Edit(**/id_rsa*)' 'Edit(./credentials.json)' 'Edit(~/.ssh/**)' 'Edit(./.claude/settings.json)'; do
        grep -qF "\"$e\"" "$sj" || bad "$sj no deniega «$e»"
    done
    # Ningún deny de Read o Edit casa con los .env que se pueden leer y editar.
    grep -o '"\(Read\|Edit\)([^"]*)"' "$sj" | sed 's/^"[A-Za-z]*(//; s/)"$//' | awk '
        { g = $0; sub(/^\.\//, "", g); if (g !~ /\.env/) next
          r = ""; for (i = 1; i <= length(g); i++) { c = substr(g, i, 1)
              if (c == "*") { if (substr(g, i + 1, 1) == "*") { r = r ".*"; i++ } else r = r "[^/]*" }
              else if (c == ".") r = r "\\."
              else r = r c }
          r = "^" r "$"
          if (".env.example" ~ r) print $0 " casa con .env.example"
          if (".env.test" "ing" ~ r) print $0 " casa con el .env de testing" }' > "$TMPD/envdeny"
    while read -r l; do bad "$sj: el deny «$l»"; done < "$TMPD/envdeny"
done

printf '◆ reglas por ruta (los puentes de .claude/rules/ frente a .ai/rules/)\n'
for s in $STACKS; do
    rd=stacks/$s/.claude/rules
    for f in "stacks/$s"/.ai/rules/*.md; do
        [ -f "$rd/${f##*/}" ] || bad "$rd/${f##*/}: falta el puente de ${f#"stacks/$s/"}"
    done
    for f in "$rd"/*.md; do
        [ -f "$f" ] || continue
        t=${f##*/}
        [ -f "stacks/$s/.ai/rules/$t" ] || bad "$f: no hay un .ai/rules/$t del que ser puente"
        awk -v file="$f" -v t="$t" '
            NR == 1 { if ($0 != "---") { print file ": no empieza con el frontmatter «---»"; bad = 1; exit } ; inm = 1; next }
            inm && $0 == "---" { inm = 0; body = 1; next }
            inm { if ($0 ~ /^paths:[ \t]*$/) { np++ } else if ($0 ~ /^  - "[^"]+"[ \t]*$/) { ng++ }
                  else print file ": el frontmatter sólo lleva «paths» como lista de globs entre comillas: " $0
                  next }
            body { text = text $0 "\n"; if ($0 ~ /@/) print file ": el cuerpo lleva «@» (un import)"; if (index($0, "`.ai/rules/" t "`")) cita = 1 }
            END { if (bad) exit
                  if (inm) print file ": el frontmatter no se cierra"
                  if (np != 1) print file ": falta «paths:» (o está repetido) en el frontmatter"
                  if (ng < 1) print file ": «paths» no tiene ningún glob entre comillas"
                  if (!cita) print file ": el cuerpo no cita `.ai/rules/" t "`"
                  if (length(text) > 600) print file ": el cuerpo ocupa " length(text) " bytes, más de 600: es un puente, no una copia" }
        ' "$f" > "$TMPD/bridge"
        while read -r l; do bad "$l"; done < "$TMPD/bridge"
    done
done

# ── 10. El enrutado de modelos del revisor ──────────────────────────────────
printf '◆ enrutado (el revisor corre en Sonnet; Opus sólo como segunda pasada por rutas sensibles)\n'
rv=core/.claude/skills/review/SKILL.md
grep -q 'bin/review-route\.sh' "$rv" || bad "$rv no cita bin/review-route.sh: Opus no puede ser una segunda pasada por rutas sensibles"
awk '/^4\. \*\*El revisor/ { f = 1; next } f && /^5\. / { exit } f && /CAMBIO AUTORIZADO/ { print "x" }' "$rv" | grep -q . \
    && bad "$rv (paso 4): «CAMBIO AUTORIZADO» no decide el modelo del revisor: lo lleva casi toda fase de una API"
for sk in plan-epic plan-phase review-epic fix-epic test-epic; do
    for ag in explorer medidor; do
        grep -q "\`$ag\`" "core/.claude/skills/$sk/SKILL.md" || bad "core/.claude/skills/$sk/SKILL.md no manda las búsquedas o mediciones a \`$ag\` (general-purpose hereda Opus)"
    done
done
grep -q 'COMMIT-SCOPES' core/.claude/skills/plan-epic/SKILL.md || bad 'core/.claude/skills/plan-epic/SKILL.md no dice que /plan-epic registra el ámbito de commit de la épica'
! grep -q 'si \*\*estrena\*\* un ámbito, su' core/.claude/skills/plan-phase/SKILL.md || bad 'core/.claude/skills/plan-phase/SKILL.md manda registrar el ámbito en la primera fila sin decir que /plan-epic ya lo registró'
# /run-epic: la skill cita bin/ que el núcleo entrega, los stacks permiten perf-log, y /review tiene su modo tramo.
re=core/.claude/skills/run-epic/SKILL.md
for b in perf-log close-phase session-tokens check-plan signoff; do
    grep -q "bin/$b\\.sh" "$re" || bad "$re no cita bin/$b.sh"
    grep -q "\"bin/$b.sh\"" core/core.json || bad "core/core.json no entrega bin/$b.sh, que /run-epic usa"
done
for st in laravel nextjs expo; do grep -q '"Bash(sh bin/perf-log.sh\*)"' stacks/$st/.claude/settings.json || bad "stacks/$st/.claude/settings.json no permite «sh bin/perf-log.sh», que /run-epic usa"; done
grep -q 'close-phase.sh HECHA --epic-run' "$re" || bad "$re no cierra las fases con close-phase.sh --epic-run"
grep -q '^## Tramo' core/.claude/skills/review/SKILL.md || bad 'core/.claude/skills/review/SKILL.md no tiene «## Tramo» (el modo de /run-epic)'
grep -q 'review/SKILL.md §Tramo' "$re" || bad "$re no remite a review/SKILL.md §Tramo"
grep -q '^model: sonnet$' core/.claude/agents/reviewer.md || bad 'core/.claude/agents/reviewer.md no corre en Sonnet por defecto'

# /fix-epic: la skill existe, el núcleo la entrega, CLAUDE.md la anuncia y encadena review-epic → plan-epic → run-epic.
fe=core/.claude/skills/fix-epic/SKILL.md
[ -f "$fe" ] || bad "$fe no existe"
grep -q '"\.claude/skills/fix-epic/SKILL\.md"' core/core.json || bad 'core/core.json no entrega .claude/skills/fix-epic/SKILL.md'
# shellcheck disable=SC2016  # las comillas invertidas son texto literal de Markdown
grep -q '`/fix-epic <NN-slug>`' core/CLAUDE.md || bad 'core/CLAUDE.md no anuncia /fix-epic'
grep -q '^disable-model-invocation: true$' "$fe" || bad "$fe no es de invocación manual (disable-model-invocation)"
grep -q 'Revisión de la épica' "$fe" || bad "$fe no busca «## Revisión de la épica»"
grep -q 'plan-epic/SKILL\.md' "$fe" || bad "$fe no remite a plan-epic/SKILL.md"
grep -q 'run-epic/SKILL\.md' "$fe" || bad "$fe no remite a run-epic/SKILL.md"
grep -q 'Ejecución:\*\* run-epic' "$fe" || bad "$fe no declara «Ejecución: run-epic»"
grep -q 'fix-epic' core/.claude/skills/review-epic/SKILL.md || bad 'core/.claude/skills/review-epic/SKILL.md no ofrece /fix-epic como opción'
grep -q '/fix-epic\*)' core/bin/hooks/on-quota-stop.sh || bad 'core/bin/hooks/on-quota-stop.sh no reconoce /fix-epic'

# /test-epic: la skill existe, el núcleo la entrega, CLAUDE.md la anuncia y escribe donde los stacks permiten.
te=core/.claude/skills/test-epic/SKILL.md
[ -f "$te" ] || bad "$te no existe"
grep -q '"\.claude/skills/test-epic/SKILL\.md"' core/core.json || bad 'core/core.json no entrega .claude/skills/test-epic/SKILL.md'
# shellcheck disable=SC2016  # las comillas invertidas son texto literal de Markdown
grep -q '`/test-epic <NN-slug>`' core/CLAUDE.md || bad 'core/CLAUDE.md no anuncia /test-epic'
grep -q '^disable-model-invocation: true$' "$te" || bad "$te no es de invocación manual (disable-model-invocation)"
grep -q 'AskUserQuestion' "$te" || bad "$te no pregunta con AskUserQuestion"
grep -q 'evidence/test-session-' "$te" || bad "$te no escribe evidence/test-session-<fecha>.md"
grep -q 'phase/<NN-slug>/test-' "$te" || bad "$te no usa una rama phase/ (un chore/ no está permitido)"
grep -q '\.ai/rules/tests\.md' "$te" || bad "$te no remite a .ai/rules/tests.md para las particularidades del stack"
grep -q 'Omitir' "$te" || bad "$te no contempla pasos opcionales con «Omitir»"
grep -q '\.env' "$te" || bad "$te no recuerda no leer .env"

# Plantilla de runbook de /test-epic: la entrega el núcleo y trae el formato de paso, el entorno, preparación y «Error observado».
rb=core/docs/runbooks/test-epic.template.md
[ -f "$rb" ] || bad "$rb no existe"
grep -q '"docs/runbooks/test-epic\.template\.md"' core/core.json || bad 'core/core.json no entrega docs/runbooks/test-epic.template.md'
grep -q '^## Entorno' "$rb" || bad "$rb no tiene «## Entorno»"
grep -q '^## Preparación' "$rb" || bad "$rb no tiene «## Preparación»"
grep -q '^1\. <qué se hace> → <qué debe verse>' "$rb" || bad "$rb no trae el formato «n. <qué se hace> → <qué debe verse>»"
grep -q 'Error observado' "$rb" || bad "$rb no deja el hueco «Error observado» por paso"
grep -q 'test-epic\.template\.md' core/.claude/skills/test-epic/SKILL.md || bad 'core/.claude/skills/test-epic/SKILL.md no remite a la plantilla de runbook'
grep -q 'X-Tenant-Id' stacks/laravel/.ai/rules/tests.md || bad 'stacks/laravel/.ai/rules/tests.md no documenta X-Tenant-Id para /test-epic'
grep -q 'queue:work' stacks/laravel/.ai/rules/tests.md || bad 'stacks/laravel/.ai/rules/tests.md no documenta queue:work para /test-epic'
grep -q 'cacheComponents' stacks/nextjs/.ai/rules/tests.md || bad 'stacks/nextjs/.ai/rules/tests.md no documenta la revisión de avisos cacheComponents para /test-epic'
grep -q 'EXPO_PUBLIC_API_URL' stacks/expo/.ai/rules/tests.md || bad 'stacks/expo/.ai/rules/tests.md no documenta la red local y EXPO_PUBLIC_API_URL para /test-epic'

# phase-runner: el ejecutor de /run-epic (maxTurns, sin Agent ni AskUserQuestion), su procedimiento y el orquestador sin corte de sesión.
pr=core/.claude/agents/phase-runner.md
[ -f "$pr" ] || bad "$pr no existe"
grep -q '"\.claude/agents/phase-runner\.md"' core/core.json || bad 'core/core.json no entrega .claude/agents/phase-runner.md'
grep -q '"\.claude/skills/run-epic/fase\.md"' core/core.json || bad 'core/core.json no entrega .claude/skills/run-epic/fase.md'
[ -f core/.claude/skills/run-epic/fase.md ] || bad 'core/.claude/skills/run-epic/fase.md no existe'
grep -q '^maxTurns: [0-9]' "$pr" || bad "$pr no tiene maxTurns"
grep -q '^tools:.*\bAgent\b' "$pr" && bad "$pr tiene Agent entre sus tools"
grep -q '^tools:.*AskUserQuestion' "$pr" && bad "$pr tiene AskUserQuestion entre sus tools"
grep -q '^disallowedTools:.*\bAgent\b' "$pr" || bad "$pr no prohíbe Agent"
grep -q 'run-epic/fase.md' "$pr" || bad "$pr no remite a run-epic/fase.md"
grep -q 'phase-runner' "$re" || bad "$re no lanza el phase-runner"
grep -qi 'abre una sesión nueva\|en sesión nueva' "$re" && bad "$re todavía manda abrir una sesión nueva"

# /pause y /continue: skills bajo demanda, bin/resume-state.sh, hook Stop on-quota-stop.sh y anuncios en CLAUDE.md.
for sk in pause continue; do
    skf="core/.claude/skills/$sk/SKILL.md"
    [ -f "$skf" ] || bad "$skf no existe"
    grep -q "\"\\.claude/skills/$sk/SKILL\\.md\"" core/core.json || bad "core/core.json no entrega .claude/skills/$sk/SKILL.md"
    grep -q '^disable-model-invocation: true$' "$skf" || bad "$skf no es de invocación manual (disable-model-invocation)"
    grep -q 'bin/resume-state\.sh' "$skf" || bad "$skf no cita bin/resume-state.sh"
done
# shellcheck disable=SC2016  # las comillas invertidas son texto literal de Markdown
grep -q '`/continue`' core/CLAUDE.md || bad 'core/CLAUDE.md no anuncia /continue'
grep -q '"bin/resume-state.sh"' core/core.json || bad 'core/core.json no entrega bin/resume-state.sh'
grep -q '"bin/hooks/on-quota-stop.sh"' core/core.json || bad 'core/core.json no entrega bin/hooks/on-quota-stop.sh'
if ! grep -q '"Stop"' core/.agents/hooks.json || ! grep -q 'on-quota-stop\.sh' core/.agents/hooks.json; then
    bad 'core/.agents/hooks.json no registra el hook Stop con on-quota-stop.sh'
fi
for st in laravel nextjs expo; do
    grep -q '"Bash(sh bin/resume-state.sh\*)"' "stacks/$st/.claude/settings.json" \
        || bad "stacks/$st/.claude/settings.json no permite «sh bin/resume-state.sh»"
done

# ── 11. Google Antigravity (.agents/) ───────────────────────────────────────
printf '◆ antigravity (.agents/skills.json, hooks.json, agents/ y rules/ por stack)\n'
[ -f core/.agents/skills.json ] || bad 'falta core/.agents/skills.json'
grep -q '"\.claude/skills"' core/.agents/skills.json || bad 'core/.agents/skills.json no apunta a .claude/skills'
[ -f core/.agents/hooks.json ] || bad 'falta core/.agents/hooks.json'
# shellcheck disable=SC2016  # texto literal
grep '"command":' core/.agents/hooks.json | grep -vqF '[ ! -f \"$f\" ] ||' \
    && bad 'core/.agents/hooks.json: una orden no envuelve el script con [ ! -f "$f" ] ||'
awk '/"PostToolUse"/ { p = 1 } p && /"matcher"[ \t]*:[ \t]*"\*"/ { print "bad"; exit } p && /"PreInvocation"/ { p = 0 }' core/.agents/hooks.json | grep -q bad \
    && bad 'core/.agents/hooks.json: PostToolUse no debe usar "matcher": "*" (cuenta herramientas de UI)'
grep -qF '.claude/agents/reviewer.md' core/.agents/agents/reviewer.md \
    && bad 'core/.agents/agents/reviewer.md no debe citar .claude/agents/reviewer.md (duplica instrucciones)'
grep -o 'bin/hooks/[A-Za-z0-9_.-]*\.sh' core/.agents/hooks.json | sort -u | while read -r h; do
    [ -f "core/$h" ] || bad "core/.agents/hooks.json cita «$h», que no existe en core/"
    json_list core/core.json files | grep -qxF "$h" || bad "core/.agents/hooks.json cita «$h», que core.json no lista"
done
for cf in core/.claude/agents/*.md; do
    base=${cf##*/}
    af="core/.agents/agents/$base"
    [ -f "$af" ] || { bad "$af: falta el subagente de Antigravity equivalente a $cf"; continue; }
    awk -v file="$af" -v name="${base%.md}" '
        NR == 1 { if ($0 != "---") { print file ": no empieza con «---»"; exit }; inm = 1; next }
        inm && $0 == "---" { inm = 0; next }
        inm && /^[A-Za-z_][A-Za-z0-9_-]*:/ {
            k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*:[ \t]*/, "", v); gsub(/^"|"$/, "", v)
            K[k] = 1; V[k] = v
        }
        END {
            if (inm) { print file ": frontmatter sin cerrar"; exit }
            if (V["name"] != name) print file ": name «" V["name"] "» no es «" name "»"
            if (V["description"] == "") print file ": falta description"
            if (V["subagent"] != "true") print file ": falta subagent: true"
            if (V["mainAgent"] != "false") print file ": falta mainAgent: false"
            if (V["model"] !~ /^(flash_lite|flash|pro|inherit)$/) print file ": model «" V["model"] "» no es flash_lite|flash|pro|inherit"
            if (V["tools"] == "") print file ": falta tools"
            if (V["tools"] ~ /invoke_subagent/) print file ": tools no debe incluir invoke_subagent"
            if ((name == "explorer" || name == "reviewer") && V["tools"] ~ /(edit_file|write_file)/)
                print file ": subagente de solo lectura incluye edit_file o write_file"
        }' "$af" > "$TMPD/agy-agent"
    while read -r l; do bad "$l"; done < "$TMPD/agy-agent"
done
for s in $STACKS; do
    ard=stacks/$s/.agents/rules
    for f in "stacks/$s"/.ai/rules/*.md; do
        [ -f "$ard/${f##*/}" ] || bad "$ard/${f##*/}: falta el puente de Antigravity de ${f#"stacks/$s/"}"
    done
    for f in "$ard"/*.md; do
        [ -f "$f" ] || continue
        t=${f##*/}
        [ -f "stacks/$s/.ai/rules/$t" ] || bad "$f: no hay un .ai/rules/$t del que ser puente"
        awk -v file="$f" -v t="$t" '
            NR == 1 { if ($0 != "---") { print file ": no empieza con «---»"; bad = 1; exit }; inm = 1; next }
            inm && $0 == "---" { inm = 0; body = 1; next }
            inm && /^[A-Za-z_][A-Za-z0-9_-]*:/ {
                k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*:[ \t]*/, "", v)
                K[k] = 1; V[k] = v
                next
            }
            body { text = text $0 "\n"; if ($0 ~ /@/) print file ": el cuerpo lleva «@» (un import)"; if (index($0, "`.ai/rules/" t "`")) cita = 1 }
            END {
                if (bad) exit
                if (inm) print file ": el frontmatter no se cierra"
                if (V["trigger"] != "glob") print file ": trigger debe ser «glob», es «" V["trigger"] "»"
                if (V["globs"] !~ /^".*\*\*\/.*"$/) print file ": globs debe ir entre comillas con prefijo **/"
                if (V["globs"] ~ /[{}]/) print file ": globs tiene llaves {} sin expandir: " V["globs"]
                if (V["description"] == "") print file ": falta description"
                if (!cita) print file ": el cuerpo no cita `.ai/rules/" t "`"
                if (length(text) > 600) print file ": el cuerpo ocupa " length(text) " bytes, más de 600"
            }' "$f" > "$TMPD/agy-bridge"
        while read -r l; do bad "$l"; done < "$TMPD/agy-bridge"
    done
done
printf '\n'
FAIL=0
[ -s "$TMPD/problems" ] && FAIL=1
if [ "$FAIL" -eq 0 ]; then echo '✓ tests/structure.sh: el núcleo y los stacks cuadran con sus manifiestos'
else echo '✗ tests/structure.sh: hay fallos'; fi
exit "$FAIL"
