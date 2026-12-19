#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# verify-lib.sh — la maquinaria de bin/verify.sh: los gates en lotes paralelos,
# su salida en orden, el log entero de cada gate en rojo y las métricas que
# sella bin/verify-seal.sh.
#
# ◆ USO
#   bin/verify.sh, que es del stack y la ÚNICA descripción de sus gates y de su
#   orden, lo carga con «. ./bin/verify-lib.sh» y después:
#     verify_init "$@"        --fast, --all o --related <rev> (implica --fast); el sello, los logs y VERIFY_JOBS
#     run '<gate>' <orden…>   lanza un gate en el lote abierto
#     flush                   espera al lote y lo imprime en el orden en que
#                             se lanzó; el siguiente run abre otro
#     metric <VAR> <n>        desde un gate, lo que sella un verde completo
#                             (MIN_TESTS 2345, MAX_SUPPRESSIONS 3…)
#     verify_finish           sella, resume los rojos y sale
#   Este archivo no hace nada por sí solo.
#
# ◆ LOTES
#   Los gates de un lote corren a la vez, de VERIFY_JOBS en VERIFY_JOBS: la
#   variable de entorno o de .ai/project/verify.conf; si no, los núcleos de la
#   máquina, 4 como mucho. Con VERIFY_JOBS=1, uno detrás de otro, cada uno
#   impreso al acabar. Un gate que genera archivos que otro lee va en un lote
#   anterior: lo decide bin/verify.sh con sus flush.
#
# ◆ LOGS
#   El de cada gate en rojo, entero, en $(git rev-parse --git-path
#   verify-logs)/<gate>.log, con el nombre en ASCII (análisis → analisis.log):
#   dentro de .git, así que no ensucia git status (ni la firma), y cada worktree
#   tiene el suyo. Se vacía al empezar cada verify. En la consola, un log de más
#   de 40 líneas se ve compacto (las 15 primeras y las 25 últimas) con su ruta.
#   Sin git o sin poder escribir ahí (un contenedor que no ve el .git de un
#   worktree), en un directorio temporal que sólo se borra si no hubo rojos.
#
# ◆ CONTRATO
#   POSIX sh (bin/verify.sh corre también en php:*-alpine, sin bash). Sólo
#   escribe en su directorio temporal, en verify-logs/ y, con un verde
#   completo, el sello.
# ─────────────────────────────────────────────────────────────────────────────

# verify_cleanup y verify_abort: los trap de verify_init. Al salir, el directorio temporal, el lock del worktree (si es
# nuestro) y el de los logs de repuesto si quedó vacío; con Ctrl-C, los gates en marcha (sus hijos pueden sobrevivir: los
# workers de Pest).
# shellcheck disable=SC2329  # las llaman los trap
verify_cleanup() {
    [ -z "${TMPD:-}" ] || rm -rf "$TMPD"
    [ -z "${VJ_KEEP:-}" ] || rmdir "$LOGD" 2> /dev/null
    if [ "${VJ_LOCK_OWNED:-0}" -eq 1 ] && [ -n "${LOCKD:-}" ]; then
        rm -rf "$LOCKD" 2> /dev/null
    fi
    return 0
}
# shellcheck disable=SC2329,SC2086  # la llama el trap; PIDS es una lista de pids
verify_abort() {
    [ -z "$PIDS" ] || kill $PIDS 2> /dev/null
    exit 130
}

# verify_init [--fast|--all|--related <rev>]: FAST, ALL, RELATED y DOCS_ONLY; el lock por worktree, el directorio
# temporal, los logs y VERIFY_JOBS.
# --related <rev> implica --fast y deja en RELATED el <rev> (los gates de tests relacionados de cada stack lo leen); un <rev>
# que no existe, o sin valor, sale 2 con el uso.
verify_init() {
    FAST=0
    ALL=0
    RELATED=''
    while [ $# -gt 0 ]; do
        case $1 in
            --fast) FAST=1 ;;
            --all) ALL=1 ;;
            --related)
                if [ $# -ge 2 ] && git rev-parse --verify -q "$2^{commit}" > /dev/null 2>&1; then
                    # shellcheck disable=SC2034  # RELATED lo lee bin/verify.sh
                    RELATED=$2; FAST=1; shift
                else
                    echo "uso: bash bin/verify.sh [--fast | --all | --related <rev>]  («${2:-}» no es una revisión de git)" >&2; exit 2
                fi ;;
        esac
        shift
    done
    FAIL=0
    VJ_N=0
    VJ_BATCH=''
    VJ_RUNNING=0
    PIDS=''
    VJ_KEEP=''
    TMPD=''
    LOCKD=''
    VJ_LOCK_OWNED=0
    trap verify_cleanup EXIT
    trap verify_abort INT TERM

    # Lock por worktree: impide que dos bin/verify.sh corran a la vez sobre el mismo árbol/logs/BD.
    vj_lock_path=$(git rev-parse --git-path verify.lock 2> /dev/null) || vj_lock_path=''
    case $vj_lock_path in ''|/*) ;; *) vj_lock_path=$PWD/$vj_lock_path ;; esac
    if [ -n "$vj_lock_path" ] && [ -w "$(dirname "$vj_lock_path")" ]; then
        if ! mkdir "$vj_lock_path" 2> /dev/null; then
            vj_old_pid=$(cat "$vj_lock_path/pid" 2> /dev/null) || vj_old_pid=''
            if [ -z "$vj_old_pid" ]; then
                sleep 1
                vj_old_pid=$(cat "$vj_lock_path/pid" 2> /dev/null) || vj_old_pid=''
            fi
            case $vj_old_pid in ''|*[!0-9]*) vj_old_pid='' ;; esac
            if [ -n "$vj_old_pid" ] && kill -0 "$vj_old_pid" 2> /dev/null; then
                echo "✗ verify: ya hay otro bin/verify.sh en ejecución en este worktree (PID $vj_old_pid, lock $vj_lock_path)" >&2
                exit 1
            fi
            rm -rf "$vj_lock_path" 2> /dev/null
            if ! mkdir "$vj_lock_path" 2> /dev/null; then
                echo "✗ verify: otro bin/verify.sh acaba de tomar el lock en este worktree ($vj_lock_path)" >&2
                exit 1
            fi
        fi
        LOCKD=$vj_lock_path
        VJ_LOCK_OWNED=1
        printf '%s\n' "$$" > "$LOCKD/pid" 2> /dev/null || true
    fi

    TMPD=$(mktemp -d) || exit 1

    if [ -z "${VERIFY_JOBS:-}" ]; then
        VERIFY_JOBS=$(nproc 2> /dev/null || getconf _NPROCESSORS_ONLN 2> /dev/null)
        case $VERIFY_JOBS in ''|*[!0-9]*) VERIFY_JOBS=2 ;; esac
        [ "$VERIFY_JOBS" -le 4 ] || VERIFY_JOBS=4
    fi
    case $VERIFY_JOBS in ''|*[!0-9]*) VERIFY_JOBS=1 ;; esac
    [ "$VERIFY_JOBS" -ge 1 ] || VERIFY_JOBS=1

    LOGD=$(git rev-parse --git-path verify-logs 2> /dev/null) || LOGD=''
    case $LOGD in ''|/*) ;; *) LOGD=$PWD/$LOGD ;; esac
    if [ -n "$LOGD" ]; then
        rm -rf "$LOGD" 2> /dev/null
        { mkdir -p "$LOGD" 2> /dev/null && [ -w "$LOGD" ]; } || LOGD=''
    fi
    if [ -z "$LOGD" ]; then
        LOGD=$(mktemp -d) || exit 1
        VJ_KEEP=1
    fi

    # El sello del último verify en verde (bin/verify-seal.sh): si desde entonces sólo cambiaron documentos, o la
    # baseline dentro de lo que ese verde cumple, los tests y el build ya pasaron sobre este mismo código. Sin sello,
    # con otro código o con --all, corre todo.
    DOCS_ONLY=''
    [ "$ALL" -eq 1 ] || DOCS_ONLY=$(sh bin/verify-seal.sh scope 2> /dev/null) || DOCS_ONLY=''
    if [ -n "$DOCS_ONLY" ]; then
        vj_sealed=$(sh bin/verify-seal.sh metrics 2> /dev/null) || vj_sealed=''
        printf '▸ sólo documentos desde el verde de %s%s: tests y build reutilizados (corren docs, protocolo y secretos; --all lo fuerza todo)\n' \
            "${DOCS_ONLY#docs }" "${vj_sealed:+, sellado con $vj_sealed}"
    fi
}

# run <gate> <orden…>: lanza un gate. Con DOCS_ONLY sólo corren docs, protocolo y secretos.
run() {
    vj_name=$1
    shift
    if [ -n "$DOCS_ONLY" ]; then
        case $vj_name in docs|protocolo|secretos) ;; *) return 0 ;; esac
    fi
    VJ_N=$((VJ_N + 1))
    vj=$TMPD/j.$VJ_N
    printf '%s\n' "$vj_name" > "$vj.name"
    if [ "$VERIFY_JOBS" -le 1 ]; then
        printf '\n▸ %s\n' "$vj_name"
        ( "$@" ) > "$vj.log" 2>&1 < /dev/null
        echo $? > "$vj.rc"
        vj_report "$VJ_N"
        return 0
    fi
    # Con VERIFY_JOBS en marcha, espera al más antiguo (sin «wait -n», que no es POSIX).
    if [ "$VJ_RUNNING" -ge "$VERIFY_JOBS" ]; then
        wait "${PIDS%% *}" 2> /dev/null
        case $PIDS in *' '*) PIDS=${PIDS#* } ;; *) PIDS='' ;; esac
        VJ_RUNNING=$((VJ_RUNNING - 1))
    fi
    # El código de salida, dentro del subshell: un gate que hace «exit» no se lleva la marca.
    ( ( "$@" ) > "$vj.log" 2>&1 < /dev/null; echo $? > "$vj.rc" ) &
    PIDS="${PIDS:+$PIDS }$!"
    VJ_RUNNING=$((VJ_RUNNING + 1))
    VJ_BATCH="${VJ_BATCH:+$VJ_BATCH }$VJ_N"
}

# flush: espera al lote abierto y lo imprime en el orden en que se lanzó.
flush() {
    [ -n "$VJ_BATCH" ] || return 0
    case $VJ_BATCH in
        *' '*)
            vj_names=''
            for vj_i in $VJ_BATCH; do vj_names="${vj_names:+$vj_names, }$(cat "$TMPD/j.$vj_i.name")"; done
            printf '\n… en paralelo (%s a la vez): %s\n' "$VERIFY_JOBS" "$vj_names"
            ;;
    esac
    wait
    for vj_i in $VJ_BATCH; do
        printf '\n▸ %s\n' "$(cat "$TMPD/j.$vj_i.name")"
        vj_report "$vj_i"
    done
    VJ_BATCH=''
    PIDS=''
    VJ_RUNNING=0
}

# vj_file <gate>: el nombre del gate en ASCII, para su log (análisis → analisis).
vj_file() {
    printf '%s' "$1" | LC_ALL=C sed -e 's/á/a/g; s/é/e/g; s/í/i/g; s/ó/o/g; s/ú/u/g; s/ñ/n/g; s/ü/u/g' \
        -e 's/[^A-Za-z0-9-]/_/g'
}

# vj_report <n>: el resultado de un gate. En verde, su última línea; en rojo, su log (compacto si pasa de 40 líneas)
# y la ruta del log entero.
vj_report() {
    vj=$TMPD/j.$1
    vj_name=$(cat "$vj.name")
    vj_rc=$(cat "$vj.rc" 2> /dev/null) || vj_rc=1
    case $vj_rc in ''|*[!0-9]*) vj_rc=1 ;; esac
    if [ "$vj_rc" -eq 0 ]; then
        tail -n 1 "$vj.log" | sed 's/^/  │ /'
        printf '  ✓\n'
        return 0
    fi
    FAIL=1
    vj_keep=$LOGD/$(vj_file "$vj_name").log
    rm -f "$vj_keep" 2> /dev/null
    cp "$vj.log" "$vj_keep" 2> /dev/null || vj_keep="$vj.log (se borra al salir: no pude copiarlo)"
    vj_lines=$(wc -l < "$vj.log")
    vj_lines=$((vj_lines + 0))
    if [ "$vj_lines" -le 40 ]; then
        sed 's/^/  │ /' "$vj.log"
    else
        head -n 15 "$vj.log" | sed 's/^/  │ /'
        printf '  │ … (%s líneas omitidas)\n' $((vj_lines - 40))
        tail -n 25 "$vj.log" | sed 's/^/  │ /'
    fi
    vj_where=''
    [ -z "$VJ_KEEP" ] || vj_where=' (fuera del repo: sin git o sin poder escribir en su directorio)'
    printf '  │ log completo: %s%s\n' "$vj_keep" "$vj_where"
    printf '  ✗\n'
    # Para el resumen del final: lo que falló cabe en la cola de la salida (un gate posterior la tapa).
    { printf '▸ %s\n' "$vj_name"; tail -n 12 "$vj.log" | sed 's/^/  │ /'; printf '  │ log completo: %s\n' "$vj_keep"; } \
        >> "$TMPD/red.log"
}

# metric <VAR> <n>: lo que sella un verde completo; un archivo por métrica, que un gate en paralelo no pisa.
metric() { printf '%s=%s\n' "$1" "$2" > "$TMPD/m.$1"; }

# verify_finish: cierra el último lote, sella un verde completo sobre código nuevo y sale con el resultado.
verify_finish() {
    flush
    # Sólo un verde completo sobre código nuevo sella; uno que reutiliza el sello no lo mueve.
    if [ "$FAIL" -eq 0 ] && [ "$FAST" -eq 0 ] && [ -z "$DOCS_ONLY" ]; then
        # shellcheck disable=SC2046  # una palabra por métrica
        sh bin/verify-seal.sh write $(cat "$TMPD"/m.* 2> /dev/null)
    fi
    printf '\n'
    if [ "$FAIL" -eq 0 ]; then echo '✅ VERDE'; else
        # Los gates en rojo otra vez, juntos y al final: con «| tail» se ve lo que hay que arreglar sin repetir el verify.
        printf 'Gates en rojo:\n'
        cat "$TMPD/red.log"
        echo '❌ ROJO'
    fi
    exit "$FAIL"
}
