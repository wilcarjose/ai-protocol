#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# resume-state.sh — guarda, consulta y limpia el estado efímero de pausa en
# .git/phase-runtime/resume.md (fuera del árbol de git: nunca ensucia PRs).
#
# ◆ USO
#   sh bin/resume-state.sh save [--workflow <wf>] [--args "<args>"]
#       [--reason "<motivo>"] [--reset "<cuándo>"] [--step "<paso>"]
#       [--notes "<notas>"] [--next "<siguiente>"] [--source <agent|hook-stop>]
#       [--transcript "<ruta>"]
#   sh bin/resume-state.sh show
#   sh bin/resume-state.sh clear
#   sh bin/resume-state.sh quota-update [--print]   # lee statusLine JSON en stdin
#
# ◆ CONTRATO
#   POSIX sh + awk + git (sin jq ni python3; compatible con Alpine/busybox).
#   Sale 0 en operaciones válidas; 2 en error de uso; 1 si falta repo git.
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

usage() {
    echo 'uso: sh bin/resume-state.sh save [opciones] | show | clear | quota-update [--print]' >&2
    exit 2
}

ROOT=$(cd "$(dirname "$0")/.." 2> /dev/null && pwd) || exit 1
CMD=${1:-}
if [ $# -gt 0 ]; then shift; else usage; fi

resolve_rt() {
    _dir=${1:-$ROOT}
    _rt=$(git -C "$_dir" rev-parse --git-path phase-runtime 2> /dev/null || true)
    [ -n "$_rt" ] || return 1
    case $_rt in /*) ;; *) _rt=$_dir/$_rt ;; esac
    RT=$_rt
    return 0
}

state_ptr() {
    _st="$ROOT/.ai/STATE.md"
    if [ ! -f "$_st" ]; then
        printf '%s' '—/—'
        return 0
    fi
    awk '
        index($0, "- **Épica activa:** ") == 1 { e = substr($0, length("- **Épica activa:** ") + 1) }
        index($0, "- **Fase activa:** ") == 1  { f = substr($0, length("- **Fase activa:** ") + 1) }
        END {
            gsub(/[ `]/, "", e); gsub(/[ `]/, "", f)
            printf "%s/%s", (e == "" ? "—" : e), (f == "" ? "—" : f)
        }' "$_st" 2> /dev/null || printf '%s' '—/—'
}

infer_workflow() {
    _br=$1
    _dirty=$2
    case $_br in
        epic/?*)
            _sl=${_br#epic/}
            if [ -f "$ROOT/.ai/epics/$_sl/epic-plan.md" ] && grep -q '^> \*\*Ejecución:\*\* *run-epic' "$ROOT/.ai/epics/$_sl/epic-plan.md" 2> /dev/null; then
                printf 'run-epic\t%s\n' "$_sl"
                return 0
            fi ;;
        phase/*/*)
            _rest=${_br#phase/}
            printf 'phase\t%s %s\n' "${_rest%%/*}" "${_rest#*/}"
            return 0 ;;
        chore/plan-epic-*)
            printf 'plan-epic\t%s\n' "${_br#chore/plan-epic-}"
            return 0 ;;
        chore/plan-phase-*)
            printf 'plan-phase\t%s\n' "${_br#chore/plan-phase-}"
            return 0 ;;
    esac
    case $_dirty in
        *'.ai/epics/'*)
            _ep=$(printf '%s\n' "$_dirty" | sed -n 's|.*\.ai/epics/\([0-9][0-9]-[A-Za-z0-9_-]*\)/.*|\1|p' | head -n 1)
            printf 'plan-epic\t%s\n' "${_ep:-}"
            return 0 ;;
    esac
    printf 'unknown\t\n'
}

# ── quota-update: lee statusLine JSON de Claude Code en stdin ────────────────
if [ "$CMD" = quota-update ]; then
    PRINT=0
    while [ $# -gt 0 ]; do
        case $1 in
            --print) PRINT=1 ;;
            *) usage ;;
        esac
        shift
    done
    RAW=$(cat 2> /dev/null || true)
    [ -n "$RAW" ] || exit 0
    PARSED=$(printf '%s' "$RAW" | awk '
        function extract_block(s, key,   p, i, n, d, c, st) {
            p = index(s, "\"" key "\"")
            if (p == 0) return ""
            s = substr(s, p + length(key) + 2)
            p = index(s, "{")
            if (p == 0) return ""
            n = length(s); d = 0; st = p
            for (i = p; i <= n; i++) {
                c = substr(s, i, 1)
                if (c == "{") d++
                else if (c == "}") { d--; if (d == 0) return substr(s, st, i - st + 1) }
            }
            return ""
        }
        function num_field(b, k,   r) {
            if (b == "") return -1
            if (match(b, "\"" k "\"[ \t]*:[ \t]*[0-9]+(\\.[0-9]+)?")) {
                r = substr(b, RSTART, RLENGTH)
                sub(/^[^:]*:[ \t]*/, "", r)
                return int(r + 0.5)
            }
            return -1
        }
        function str_field(s, k,   r) {
            if (match(s, "\"" k "\"[ \t]*:[ \t]*\"[^\"]*\"")) {
                r = substr(s, RSTART, RLENGTH)
                sub(/^[^:]*:[ \t]*"/, "", r)
                sub(/"$/, "", r)
                return r
            }
            return ""
        }
        { all = all $0 " " }
        END {
            rl = extract_block(all, "rate_limits")
            b5 = extract_block(rl, "five_hour")
            b7 = extract_block(rl, "seven_day")
            p5 = num_field(b5, "used_percentage")
            r5 = num_field(b5, "resets_at")
            p7 = num_field(b7, "used_percentage")
            r7 = num_field(b7, "resets_at")
            cwd = str_field(all, "cwd")
            printf "%d\t%d\t%d\t%d\t%s\n", p5, r5, p7, r7, cwd
        }')
    IFS='	' read -r P5 R5 P7 R7 QCWD <<EOF
$PARSED
EOF
    if [ "${P5:-"-1"}" -ge 0 ] 2> /dev/null || [ "${P7:-"-1"}" -ge 0 ] 2> /dev/null; then
        NOW=$(date +%s 2> /dev/null || printf '0')
        LINE="$NOW $P5 $R5 $P7 $R7"
        QFILE=${CLAUDE_QUOTA_STATE:-${HOME:-/tmp}/.claude/ai-protocol-quota}
        QDIR=${QFILE%/*}
        [ -d "$QDIR" ] || mkdir -p "$QDIR" 2> /dev/null || true
        printf '%s\n' "$LINE" > "$QFILE" 2> /dev/null || true
        if [ -n "${QCWD:-}" ] && resolve_rt "$QCWD"; then
            mkdir -p "$RT" 2> /dev/null || true
            printf '%s\n' "$LINE" > "$RT/quota-state" 2> /dev/null || true
        elif resolve_rt "$ROOT"; then
            mkdir -p "$RT" 2> /dev/null || true
            printf '%s\n' "$LINE" > "$RT/quota-state" 2> /dev/null || true
        fi
        if [ "$PRINT" = 1 ]; then
            OUT=''
            [ "$P5" -ge 0 ] 2> /dev/null && OUT="5h:${P5}%"
            [ "$P7" -ge 0 ] 2> /dev/null && OUT="${OUT:+$OUT }7d:${P7}%"
            printf '%s\n' "$OUT"
        fi
    fi
    exit 0
fi

resolve_rt "$ROOT" || { echo '✗ resume-state: no es un repositorio git' >&2; exit 1; }
RF="$RT/resume.md"

case $CMD in
    save)
        WF=''; ARGS=''; REASON='manual'; RESET='—'; STEP=''; NOTES=''; NEXT=''; SOURCE='agent'; TRANSCRIPT=''
        while [ $# -gt 0 ]; do
            case $1 in
                --workflow)   [ $# -ge 2 ] || usage; WF=$2; shift ;;
                --args)       [ $# -ge 2 ] || usage; ARGS=$2; shift ;;
                --reason)     [ $# -ge 2 ] || usage; REASON=$2; shift ;;
                --reset)      [ $# -ge 2 ] || usage; RESET=$2; shift ;;
                --step)       [ $# -ge 2 ] || usage; STEP=$2; shift ;;
                --notes)      [ $# -ge 2 ] || usage; NOTES=$2; shift ;;
                --next)       [ $# -ge 2 ] || usage; NEXT=$2; shift ;;
                --source)     [ $# -ge 2 ] || usage; SOURCE=$2; shift ;;
                --transcript) [ $# -ge 2 ] || usage; TRANSCRIPT=$2; shift ;;
                *) usage ;;
            esac
            shift
        done
        BR=$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2> /dev/null || printf '?')
        HEAD_H=$(git -C "$ROOT" rev-parse --short HEAD 2> /dev/null || printf '(sin commits)')
        DIRTY=$(git -C "$ROOT" status --short 2> /dev/null | head -n 30)
        COMMITS=$(git -C "$ROOT" log -n 5 --format='  - %h %s' 2> /dev/null || true)
        PTR=$(state_ptr)
        if [ -z "$WF" ]; then
            INF=$(infer_workflow "$BR" "$DIRTY")
            IFS='	' read -r IWF IARGS <<EOF
$INF
EOF
            WF=${IWF:-unknown}
            [ -n "$ARGS" ] || ARGS=${IARGS:-}
        fi
        NOW_ISO=$(date -u +%Y-%m-%dT%H:%M:%SZ 2> /dev/null || printf '?')
        NOW_EP=$(date +%s 2> /dev/null || printf '0')
        mkdir -p "$RT" 2> /dev/null || { echo '✗ resume-state: no pude crear .git/phase-runtime' >&2; exit 1; }
        TMP="$RF.tmp.$$"
        if {
            printf '# Estado de pausa (ai-protocol)\n\n'
            printf -- '- **source:** %s\n' "$SOURCE"
            printf -- '- **saved_at:** %s\n' "$NOW_ISO"
            printf -- '- **saved_epoch:** %s\n' "$NOW_EP"
            printf -- '- **workflow:** %s\n' "$WF"
            printf -- '- **args:** %s\n' "${ARGS:-—}"
            printf -- '- **reason:** %s\n' "$REASON"
            printf -- '- **reset:** %s\n' "${RESET:-—}"
            printf -- '- **branch:** %s\n' "$BR"
            printf -- '- **head:** %s\n' "$HEAD_H"
            printf -- '- **state_pointer:** %s\n' "$PTR"
            [ -z "$TRANSCRIPT" ] || printf -- '- **transcript:** %s\n' "$TRANSCRIPT"
            printf '\n## Paso exacto\n\n%s\n' "${STEP:-Sin detalle semántico (inspeccionar git y, si existe, la cola del transcript).}"
            printf '\n## Notas y decisiones de la sesión\n\n%s\n' "${NOTES:-Ninguna anotada.}"
            printf '\n## Siguiente acción\n\n%s\n' "${NEXT:-Verificar estado real del repo y retomar el workflow correspondiente.}"
            printf '\n## Árbol al pausar (git status --short)\n\n'
            if [ -n "$DIRTY" ]; then
                # shellcheck disable=SC2016  # comillas invertidas literales de Markdown
                printf '```\n%s\n```\n' "$DIRTY"
            else
                printf 'Limpio.\n'
            fi
            printf '\n## Últimos commits\n\n'
            if [ -n "$COMMITS" ]; then
                printf '%s\n' "$COMMITS"
            else
                printf '  - (ninguno)\n'
            fi
        } > "$TMP" && mv "$TMP" "$RF"; then
            :
        else
            rm -f "$TMP" 2> /dev/null
            echo '✗ resume-state: no pude escribir resume.md' >&2
            exit 1
        fi
        printf '✓ resume-state: guardado en .git/phase-runtime/resume.md (%s · %s)\n' "$WF" "$REASON"
        ;;

    show)
        BR=$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2> /dev/null || printf '?')
        HEAD_H=$(git -C "$ROOT" rev-parse --short HEAD 2> /dev/null || printf '(sin commits)')
        DIRTY=$(git -C "$ROOT" status --short 2> /dev/null | head -n 30)
        PTR=$(state_ptr)
        if [ -f "$RF" ]; then
            cat "$RF"
            printf '\n## Contraste en vivo\n\n'
            printf -- '- **branch_actual:** %s\n' "$BR"
            printf -- '- **head_actual:** %s\n' "$HEAD_H"
            printf -- '- **state_pointer_actual:** %s\n' "$PTR"
            if [ -n "$DIRTY" ]; then
                printf -- '- **arbol_actual:** sucio (%d líneas)\n' "$(printf '%s\n' "$DIRTY" | wc -l | tr -d ' ')"
            else
                printf -- '- **arbol_actual:** limpio\n'
            fi
        else
            INF=$(infer_workflow "$BR" "$DIRTY")
            IFS='	' read -r IWF IARGS <<EOF
$INF
EOF
            COMMITS=$(git -C "$ROOT" log -n 5 --format='  - %h %s' 2> /dev/null || true)
            printf '# Estado detectado (sin resume.md)\n\n'
            printf -- '- **source:** autodetect\n'
            printf -- '- **workflow_sugerido:** %s\n' "${IWF:-unknown}"
            printf -- '- **args_sugeridos:** %s\n' "${IARGS:-—}"
            printf -- '- **branch:** %s\n' "$BR"
            printf -- '- **head:** %s\n' "$HEAD_H"
            printf -- '- **state_pointer:** %s\n' "$PTR"
            printf '\n## Árbol actual (git status --short)\n\n'
            if [ -n "$DIRTY" ]; then
                # shellcheck disable=SC2016  # comillas invertidas literales de Markdown
                printf '```\n%s\n```\n' "$DIRTY"
            else
                printf 'Limpio.\n'
            fi
            printf '\n## Últimos commits\n\n'
            if [ -n "$COMMITS" ]; then
                printf '%s\n' "$COMMITS"
            else
                printf '  - (ninguno)\n'
            fi
        fi
        ;;

    clear)
        rm -f "$RF" 2> /dev/null || true
        echo '✓ resume-state: limpiado'
        ;;

    *)
        usage
        ;;
esac
exit 0
