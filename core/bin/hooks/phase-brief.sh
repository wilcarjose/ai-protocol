#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# phase-brief.sh — el estado de la fase en curso, en menos de 25 líneas.
#
# Lo lanzan dos hooks (.claude/settings.json): PreCompact con --resumen (antepone «Conserva literalmente en el resumen:»,
# que orienta el resumen) y SessionStart con matcher «compact» (su stdout llega a Claude antes del siguiente turno, así
# la sesión sigue donde estaba). En una rama epic/<slug> de /run-epic imprime un resumen (fase activa de STATE.md, commits desde origin/main). Fuera de ellas no imprime nada. Nunca sale con 2.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

CWD=$(hook_cwd)
repo_info "${CWD:-.}" || { [ "$HOOK_HARNESS" = agy ] && printf '{}\n'; exit 0; }
SID=$(hook_sid); [ -n "$SID" ] || SID=nosesion
case $SID in *[!A-Za-z0-9_-]*) SID=nosesion ;; esac
if [ "$HOOK_HARNESS" = agy ]; then
    TP=$(hook_tp)
    agy_session_role "$TP" "$SID"
    agy_save_transcript "$TP" "$SID"
    case $AGY_ROLE in sub:*) printf '{}\n'; exit 0 ;; esac
fi
RESUME_SYS=''; RESUME_USER=''
if [ "${1:-}" != --resumen ] && [ -f "$R_RT/resume.md" ]; then
    RESUME_WF=$(sed -n 's/^- \*\*workflow:\*\* //p' "$R_RT/resume.md" | head -n 1)
    RESUME_ARGS=$(sed -n 's/^- \*\*args:\*\* //p' "$R_RT/resume.md" | head -n 1)
    RESUME_RSN=$(sed -n 's/^- \*\*reason:\*\* //p' "$R_RT/resume.md" | head -n 1)
    RESUME_BRANCH=$(sed -n 's/^- \*\*branch:\*\* //p' "$R_RT/resume.md" | head -n 1)
    RESUME_SAVED=$(sed -n 's/^- \*\*saved_at:\*\* //p' "$R_RT/resume.md" | head -n 1)
    RESUME_LABEL="${RESUME_WF:-?}"
    [ -z "$RESUME_ARGS" ] || [ "$RESUME_ARGS" = '—' ] || RESUME_LABEL="$RESUME_LABEL $RESUME_ARGS"
    RESUME_SYS="[ai-protocol] Hay un relevo guardado en .git/phase-runtime/resume.md (${RESUME_LABEL} · rama ${RESUME_BRANCH:-?} · motivo ${RESUME_RSN:-?} · ${RESUME_SAVED:-?}). Ejecuta /continue para retomar desde el punto exacto."
    RESUME_USER="> **[ai-protocol]** Hay un relevo guardado (${RESUME_LABEL} · rama \`${RESUME_BRANCH:-?}\` · motivo \`${RESUME_RSN:-?}\` · ${RESUME_SAVED:-?}). Ejecuta \`/continue\` para retomar desde el punto exacto."
fi

if ! in_work; then
    if [ -n "$RESUME_SYS" ]; then
        if [ "$HOOK_HARNESS" = agy ]; then
            printf '{"injectSteps":[{"systemMessage":{"systemMessage":"%s","metadata":{"user_markdown":"%s"}}}]}\n' \
                "$(json_escape "$RESUME_SYS")" "$(json_escape "$RESUME_USER")"
        else
            printf '%s\n' "$RESUME_SYS"
        fi
    elif [ "$HOOK_HARNESS" = agy ]; then
        printf '{}\n'
    fi
    exit 0
fi
phase_file
if in_phase; then _e=${R_BR#phase/}; E=${_e%%/*}; FF=${_e#*/}; else E=${R_BR#epic/}; FF=; fi

PHREL=""; MODO=normal; EST='?'
if [ -n "$R_PH" ]; then
    PHREL=${R_PH#"$R_TOP"/}
    MODO=$(sed -n 's/^> \*\*Modo:\*\* *\([a-zA-Zñ]*\).*/\1/p' "$R_PH" | head -n 1)
    EST=$(sed -n 's/^> \*\*Estado:\*\* *\([A-Z_]*\).*/\1/p' "$R_PH" | head -n 1)
    [ -n "$MODO" ] || MODO=normal
    [ -n "$EST" ] || EST='?'
fi

PTR='—'
if [ -f "$R_TOP/.ai/STATE.md" ]; then
    PTR=$(awk '
        index($0, "- **Épica activa:** ") == 1 { e = substr($0, length("- **Épica activa:** ") + 1) }
        index($0, "- **Fase activa:** ") == 1  { f = substr($0, length("- **Fase activa:** ") + 1) }
        END { gsub(/[ `]/, "", e); gsub(/[ `]/, "", f); print (e == "" ? "—" : e) "/" (f == "" ? "—" : f) }' "$R_TOP/.ai/STATE.md")
fi
if in_phase; then
    if [ "$PTR" = "$E/$FF" ]; then PTRTXT='coincide con la rama'; else PTRTXT='NO coincide: STOP & ASK'; fi
    BASE=epic/$E
    git -C "$R_TOP" rev-parse -q --verify "$BASE" > /dev/null 2>&1 || BASE=main
else
    case $PTR in "$E"/*) PTRTXT='fase activa de la épica' ;; *) PTRTXT='NO es de esta épica: STOP & ASK' ;; esac
    BASE=origin/main
    git -C "$R_TOP" rev-parse -q --verify "$BASE" > /dev/null 2>&1 || BASE=main
fi
MB=$(git -C "$R_TOP" merge-base HEAD "$BASE" 2> /dev/null)
LOG=''
[ -z "$MB" ] || LOG=$(git -C "$R_TOP" log --format='%h %s' "$MB..HEAD" 2> /dev/null)
SUBJ=''
[ -z "$MB" ] || SUBJ=$(git -C "$R_TOP" log --format='%s' "$MB..HEAD" 2> /dev/null)

CNT=0
if [ -f "$R_RT/budget-$SID" ]; then read -r _b CNT TOPE _r < "$R_RT/budget-$SID" 2> /dev/null || true; fi
[ -n "${TOPE:-}" ] || TOPE=150

if [ "${1:-}" = --resumen ] && perf_on; then perf_emit compact "$SID" "$CNT"; fi

BRIEF=$(
    [ "${1:-}" != --resumen ] || printf 'Conserva literalmente en el resumen:\n'
    if in_phase; then printf '[ai-protocol] Estado de la fase (rama %s)\n' "$R_BR"
    else printf '[ai-protocol] Estado de /run-epic (rama %s)\n' "$R_BR"; fi
    printf 'Archivo: %s · Modo: %s · Estado: %s\n' "${PHREL:-—}" "$MODO" "$EST"
    printf 'Puntero de .ai/STATE.md: %s (%s)\n' "$PTR" "$PTRTXT"
    printf 'Commits de la rama (base %s, últimos 5):\n' "$BASE"
    if [ -n "$LOG" ]; then printf '%s\n' "$LOG" | head -n 5 | sed 's/^/  /'; else printf '  (ninguno)\n'; fi
    if [ -n "$R_PH" ] && in_phase; then
        SUBJ=$SUBJ awk '
            /^## / { s = (substr($0, 1, 5) == "## 9."); next }
            !s || substr($0, 1, 1) != "|" { next }
            { a = index($0, "`"); if (a == 0) next; r = substr($0, a + 1); b = index(r, "`"); if (b == 0) next
              tok = substr(r, 1, b - 1); split($0, cols, "|"); n = cols[2]; gsub(/[ \t]/, "", n)
              total++
              if (index("\n" ENVIRON["SUBJ"] "\n", "\n" tok "\n") == 0) { pend++; if (pend <= 8) line[pend] = "  " n " `" tok "`" }
            }
            END { printf "§9 pendientes (%d de %d):\n", pend, total; for (i = 1; i <= pend && i <= 8; i++) print line[i] }' "$R_PH"
    fi
    printf 'Presupuesto: %s/%s llamadas de herramienta\n' "$CNT" "$TOPE"
    # shellcheck disable=SC2016  # las comillas simples llevan texto literal (Markdown, «$(» como patrón, JSX), no expansiones
    if in_phase; then printf 'Sigue: primera fila pendiente; `bash bin/verify.sh --fast` por fila (phase/SKILL.md).\n'
    else printf 'Sigue: la fase activa del puntero; `bash bin/verify.sh --fast` por fila; checkpoint: `bin/perf-log.sh gate %s` y sigue.\n' "$E"; fi
)
if [ -n "$RESUME_SYS" ]; then
    FULL_BRIEF="$RESUME_SYS${NL}${BRIEF}"
    if [ "$HOOK_HARNESS" = agy ]; then
        printf '{"injectSteps":[{"systemMessage":{"systemMessage":"%s","metadata":{"user_markdown":"%s"}}}]}\n' \
            "$(json_escape "$FULL_BRIEF")" "$(json_escape "$RESUME_USER")"
        exit 0
    fi
    printf '%s\n' "$FULL_BRIEF"
    exit 0
fi
inject_msg "$BRIEF"
