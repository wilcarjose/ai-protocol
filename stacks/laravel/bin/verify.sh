#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify.sh — el único gate de «el código está sano».
#
# ◆ CÓMO SE EJECUTA
#   bash bin/verify.sh            todos los gates: el del cierre de una fase
#   bash bin/verify.sh --all      igual, aunque desde el último verde sólo
#                                 hayan cambiado documentos (bin/verify-seal.sh)
#   bash bin/verify.sh --fast     sólo los baratos (sin la auditoría ni la
#                                 suite): el de cada commit de fila
#                                 (.claude/skills/phase/SKILL.md §Commits
#                                 durante la fase)
#   bash bin/verify.sh --related <rev>
#                                 --fast y además los tests relacionados con
#                                 lo que cambió desde <rev> (git diff <rev>..HEAD):
#                                 en Laravel no hay equivalente fiable: lo dice y
#                                 los corre el verify completo.
#                                 No toca MIN_TESTS. Un <rev> que no existe sale 2.
#   Sirve igual `sh bin/verify.sh`: está escrito en POSIX sh porque la imagen
#   habitual de PHP (php:*-alpine) no trae bash.
#
# ◆ CONTRATO
#   Sale 0 si todo está en verde y != 0 si algo falla. Este script es la ÚNICA
#   descripción de los gates y de su orden: la skill /phase y .ai/WORKFLOW.md
#   remiten aquí sin repetirlos, así que se cambian aquí sin tocar
#   documentación. Orden: barato y ruidoso primero, la suite al final.
#
# ◆ LOTES Y LOGS (bin/verify-lib.sh)
#   Los gates de un lote corren a la vez (VERIFY_JOBS); cada flush cierra uno.
#   PHPStan y la suite usan todos los núcleos: nunca van juntos, ni dos Pest a
#   la vez. El log entero de un gate en rojo queda en .git/verify-logs/.
#
# ◆ EL PROYECTO
#   Este script es del kit: una fase no lo cambia (.ai/WORKFLOW.md §Archivos
#   del protocolo). Lo que es del proyecto —la baseline, que sólo se mueve en
#   la dirección buena, y el servicio de Docker Compose— vive en
#   .ai/project/verify.conf, que el script lee al empezar.
#
# ◆ HERRAMIENTAS
#   Además de las del stack: git y gitleaks (gates «protocolo» y «secretos»).
#   Si falta una, su gate falla y dice cómo instalarla.
# ─────────────────────────────────────────────────────────────────────────────
cd "$(dirname "$0")/.." || exit 1

# Lo que el entorno del host fija y verify.conf, que usa ${VAR:-…}, no pisa: viaja al contenedor (más abajo).
FWD=''
[ -z "${VERIFY_JOBS+x}" ] || FWD="$FWD -e VERIFY_JOBS=$VERIFY_JOBS"
[ -z "${PEST_PARALLEL+x}" ] || FWD="$FWD -e PEST_PARALLEL=$PEST_PARALLEL"
[ -z "${PEST_PROCESSES+x}" ] || FWD="$FWD -e PEST_PROCESSES=$PEST_PROCESSES"

# ─────────────────────────────────────────────────────────────────────────────
# CONFIGURACIÓN DEL PROYECTO: MIN_TESTS, MAX_PHPSTAN_IGNORES, VERIFY_SERVICE…
# ─────────────────────────────────────────────────────────────────────────────
[ -f .ai/project/verify.conf ] || {
    echo '✗ falta .ai/project/verify.conf (la baseline y la configuración del proyecto); install.sh --upgrade lo crea'
    exit 1
}
# shellcheck source=/dev/null  # es del proyecto
. ./.ai/project/verify.conf
: "${VERIFY_SERVICE:=}"
: "${COMPOSE_CMD:=docker compose}"
: "${MIN_TESTS:?falta en .ai/project/verify.conf}"
: "${MAX_PHPSTAN_IGNORES:?falta en .ai/project/verify.conf}"
# La suite en paralelo (Pest --parallel), si el proyecto la activa en verify.conf; sin la línea, en serie.
: "${PEST_PARALLEL:=0}"
: "${PEST_PROCESSES:=}"

# laravel/pao (en el esqueleto de Laravel) cambia la salida de Pest y PHPStan por JSON cuando detecta un agente;
# los gates leen la salida de siempre. Pint no hace caso de PAO_DISABLE ni de --format: lo decide su propio
# laravel/agent-detector con las variables de cada agente (AI_AGENT, CLAUDECODE…), y su gate corre sin entorno.
export PAO_DISABLE=1

# Memoria de PHPStan. Con el memory_limit por defecto, un worker paralelo puede
# reventar sin que haya ningún error de código y el gate parece intermitente.
: "${PHPSTAN_MEMORY_LIMIT:=1G}"

# ─────────────────────────────────────────────────────────────────────────────
# ¿En el host o en el contenedor?
# ─────────────────────────────────────────────────────────────────────────────
in_container() { [ -f /.dockerenv ] || [ "${VERIFY_IN_DOCKER:-0}" = "1" ]; }

if [ -n "$VERIFY_SERVICE" ] && ! in_container && [ "${CI:-false}" != "true" ]; then
    printf '▸ en el host: relanzando dentro del servicio «%s»…\n' "$VERIFY_SERVICE"
    T_TTY=''
    [ -t 1 ] || T_TTY='-T'
    # shellcheck disable=SC2086  # separar COMPOSE_CMD, FWD y T_TTY es lo que se quiere
    exec $COMPOSE_CMD exec -e VERIFY_IN_DOCKER=1 $FWD $T_TTY "$VERIFY_SERVICE" sh bin/verify.sh "$@"
fi

# run, flush, metric y el sello: bin/verify-lib.sh, del núcleo.
[ -f bin/verify-lib.sh ] || { echo '✗ falta bin/verify-lib.sh (core 2.52.0 o posterior): install.sh --upgrade'; exit 1; }
# shellcheck source=/dev/null  # es del núcleo
. ./bin/verify-lib.sh
verify_init "$@"

# ─────────────────────────────────────────────────────────────────────────────
# Gates propios del stack
# ─────────────────────────────────────────────────────────────────────────────

# El contrato HTTP no cambia sin autorización (.ai/RULES.md §Contrato HTTP): si las rutas difieren del
# baseline, el cambio es involuntario hasta que se demuestre lo contrario.
# shellcheck disable=SC2329  # se invoca a través de run()
routes_gate() {
    if [ ! -f docs/contract/routes-baseline.txt ]; then
        echo 'falta docs/contract/routes-baseline.txt; genéralo con:'
        echo '  php scripts/normalize-routes.php --write'
        return 1
    fi
    php scripts/normalize-routes.php > "$TMPD/routes.txt" || return 1
    if ! diff -u docs/contract/routes-baseline.txt "$TMPD/routes.txt"; then
        echo 'las rutas cambiaron. Si es un cambio de contrato autorizado, regenera el baseline en la misma fase.'
        return 1
    fi
    echo "rutas: $(grep -cE '^[A-Z]+\|' docs/contract/routes-baseline.txt) sin cambios"
}

# La deuda de análisis estático sólo mengua (.ai/RULES.md §Verificación del stack).
# shellcheck disable=SC2329  # se invoca a través de run()
phpstan_debt_gate() {
    n=0
    [ -f phpstan-baseline.neon ] && n=$(grep -c 'message:' phpstan-baseline.neon)
    metric MAX_PHPSTAN_IGNORES "$n"
    echo "phpstan-baseline.neon: $n entrada(s) (máximo $MAX_PHPSTAN_IGNORES)"
    [ "$n" -le "$MAX_PHPSTAN_IGNORES" ] || {
        echo "el baseline de PHPStan creció: $n > $MAX_PHPSTAN_IGNORES; los errores nuevos se arreglan, no se ignoran"
        return 1
    }
}

# Ningún secreto en el historial de git: lo que se empuja ya no se puede retirar. Va antes del push, también con
# --fast.
# shellcheck disable=SC2329  # se invoca a través de run()
secrets_gate() {
    command -v gitleaks > /dev/null 2>&1 || {
        echo 'falta gitleaks (https://github.com/gitleaks/gitleaks#installing; en la nube, docs/modos.md del kit)'
        return 1
    }
    # Con --fast, sólo los commits que la rama añade a la base (el historial entero lo mira el verify completo).
    range=
    if [ "$FAST" -eq 1 ]; then
        for b in origin/main main; do
            git rev-parse --verify -q "$b^{commit}" > /dev/null 2>&1 && { range="$b..HEAD"; break; }
        done
    fi
    if [ -n "$range" ]; then
        gitleaks git --no-banner --no-color --redact --verbose --log-level=warn --log-opts="$range" . \
            && echo "secretos: ninguno en los commits de $range (el verify completo mira el historial entero)"
    else
        gitleaks git --no-banner --no-color --redact --verbose --log-level=warn . && echo 'secretos: ninguno en el historial de git'
    fi
}

# composer audit, un aviso por línea (paquete, versiones afectadas, título y enlace): el cuerpo por defecto ocupa
# varias líneas por aviso y la cola de la salida no los enseña todos.
# shellcheck disable=SC2329  # se invoca a través de run()
deps_gate() {
    composer audit --no-interaction --no-dev --format=json > "$TMPD/audit.json" 2> "$TMPD/audit.err"
    rc=$?
    # shellcheck disable=SC2016  # los $ son de PHP, no de sh
    php -r '
        $a = json_decode((string) file_get_contents($argv[1]), true);
        if (!is_array($a)) { echo "composer audit no devolvió JSON: ¿hay red?\n"; exit(1); }
        $n = 0;
        foreach (($a["advisories"] ?? []) as $pkg => $list)
            foreach ($list as $x) {
                $n++;
                echo "$pkg {$x["affectedVersions"]}: {$x["title"]} ({$x["link"]})\n";
            }
        foreach (array_keys($a["abandoned"] ?? []) as $pkg) echo "$pkg: abandonado\n";
        echo "$n aviso(s)\n";
    ' "$TMPD/audit.json" || { tail -n 5 "$TMPD/audit.err"; return 1; }
    return "$rc"
}

# La suite completa y su baseline: el conteo sale de la línea «Tests: … N passed» de Pest, que con --parallel también es
# una sola y la del total (debajo, «Parallel: N processes»). Corre contra el motor de producción con la conexión de
# .env.testing (.ai/rules/tests.md §Tests): el phpunit.xml del esqueleto la pisa con SQLite en memoria. Su salida va
# entera al log del gate: en rojo, el fallo de verdad suele estar arriba.
# shellcheck disable=SC2329  # se invoca a través de run()
tests_gate() {
    if grep -qE '<env name="DB_(CONNECTION|DATABASE)"' phpunit.xml 2> /dev/null; then
        echo 'phpunit.xml fija DB_CONNECTION o DB_DATABASE: quítalos, la conexión de los tests sale de .env.testing'
        return 1
    fi
    set -- --colors=never
    { [ "$PEST_PARALLEL" = 1 ] || [ -n "$PEST_PROCESSES" ]; } && set -- "$@" --parallel
    [ -z "$PEST_PROCESSES" ] || set -- "$@" "--processes=$PEST_PROCESSES"
    ./vendor/bin/pest "$@" > "$TMPD/pest.log" 2>&1
    rc=$?
    cat "$TMPD/pest.log"
    [ "$rc" -eq 0 ] || return 1
    count=$(sed -n 's/.*Tests:.* \([0-9][0-9]*\) passed.*/\1/p' "$TMPD/pest.log" | tail -n 1)
    [ -n "$count" ] || { echo 'no pude leer el conteo de tests de la salida de Pest'; return 1; }
    metric MIN_TESTS "$count"
    echo "tests: $count (mínimo $MIN_TESTS)"
    [ "$count" -ge "$MIN_TESTS" ] || { echo "el conteo de tests bajó: $count < $MIN_TESTS"; return 1; }
}

# Con --related <rev>: Pest no tiene un equivalente fiable de «los tests relacionados»; los corre el verify completo.
# shellcheck disable=SC2329  # se invoca a través de run()
related_gate() {
    echo 'tests relacionados: no disponible en Laravel (los corre el verify completo)'
}

# ─────────────────────────────────────────────────────────────────────────────
# Gates — barato primero, en lotes
# ─────────────────────────────────────────────────────────────────────────────
# check-docs salta las fases cerradas que no cambiaron; --all (y la CI, que no tiene sello ni historia que comparar) las revisa.
DOCS_ARGS=--strict
{ [ "$ALL" -eq 1 ] || [ -n "${CI:-}" ]; } && DOCS_ARGS='--strict --all'
# Lote 1: los baratos, que sólo leen (contrato genera en su directorio temporal).
# shellcheck disable=SC2086  # son dos opciones
run 'docs'          sh bin/check-docs.sh $DOCS_ARGS
run 'protocolo'     sh bin/check-protocol.sh
run 'secretos'      secrets_gate
run 'estilo'        env -i PATH="$PATH" HOME="$HOME" ./vendor/bin/pint --test
run 'deuda'         phpstan_debt_gate
run 'rutas'         routes_gate
# El contrato es el OpenAPI que genera el código: si ya no genera el baseline, cambió (.ai/RULES.md §Contrato HTTP).
run 'contrato'      sh bin/contract.sh --check
flush
# Lote 2: PHPStan, que usa todos los núcleos, con tests/Architecture, que tiene su propio gate en los dos modos (las
# suites del phpunit.xml de Laravel son Unit y Feature).
run 'análisis'      ./vendor/bin/phpstan analyse --no-progress --memory-limit="$PHPSTAN_MEMORY_LIMIT"
run 'arquitectura'  ./vendor/bin/pest --colors=never tests/Architecture
flush
# Lote 3: la auditoría consulta la red y la suite es lo más lento: los dos, sólo en el verify completo.
if [ "$FAST" -eq 0 ]; then
    run 'dependencias'  deps_gate
    run 'suite'         tests_gate
    flush
else
    printf '\n▸ dependencias y suite  (omitidas con --fast; el cierre de una fase exige el verify completo)\n'
    if [ -n "$RELATED" ]; then run 'tests' related_gate; flush; fi
fi

verify_finish
