#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# subagent-stop.sh — hook SubagentStop (.claude/settings.json): anota en el log de desempeño (bin/perf-log.sh) un evento
# «agent» por subagente que termina: agent_type, modelo y «duración s/tokens de salida/contexto máximo», leídos del transcript del
# subagente (agent_transcript_path): el primer y el último «timestamp» y la suma de «output_tokens» de sus últimos
# 1 MB (el contexto máximo es el mayor input + cache_read + cache_creation de una usage); lo que falta se anota «?».
# Sin agent_type (agentes internos de Claude Code) no anota nada. Sólo en ramas de trabajo (phase/<épica>/<fase> y epic/<slug> de /run-epic) y con
# PERF_LOG distinto de 0. No imprime nada ni bloquea: siempre sale 0.
# ─────────────────────────────────────────────────────────────────────────────
HERE=$(cd "$(dirname "$0")" 2> /dev/null && pwd) || exit 0
# shellcheck source=lib.sh disable=SC1091  # shellcheck corre sin -x
. "$HERE/lib.sh" 2> /dev/null || exit 0

CWD=$(json_str cwd)
repo_info "${CWD:-.}" || exit 0
case $R_BR in phase/*/*|epic/?*) ;; *) exit 0 ;; esac
in_work || exit 0
perf_on || exit 0

SID=$(json_str session_id); [ -n "$SID" ] || SID=${CLAUDE_CODE_SESSION_ID:-nosesion}
case $SID in *[!A-Za-z0-9_-]*) SID=nosesion ;; esac
# Sin agent_type no se anota nada: son los agentes internos de Claude Code (sugerencias de prompt, /btw…), que llegan sin
# tipo ni transcript (docs de hooks: agent_type vacío «cuando la sesión corre sin uno»). Eran las filas «?» del reporte.
AT=$(json_str agent_type); [ -n "$AT" ] || exit 0
case $AT in *[!A-Za-z0-9_:/.-]*) AT='?' ;; esac
TP=$(json_str agent_transcript_path)
MODEL='?'; DUR='?'; TOK='?'; CTX='?'
if [ -n "$TP" ] && [ -f "$TP" ]; then
    R=$({ head -n 1 "$TP"; tail -c 1048576 "$TP"; } 2> /dev/null | awk '
        # epoch de «2026-12-02T10:11:12.345Z» (días civiles desde 1970, sin date)
        function ep(ts,   y, m, d, h, mi, s, a, z) {
            if (ts !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/) return -1
            y = substr(ts, 1, 4) + 0; m = substr(ts, 6, 2) + 0; d = substr(ts, 9, 2) + 0
            h = substr(ts, 12, 2) + 0; mi = substr(ts, 15, 2) + 0; s = substr(ts, 18, 2) + 0
            if (m <= 2) { y--; m += 12 }
            a = int(y / 400); z = y - a * 400
            days = a * 146097 + z * 365 + int(z / 4) - int(z / 100) + int((153 * (m - 3) + 2) / 5) + d - 1 - 719468
            return days * 86400 + h * 3600 + mi * 60 + s
        }
        match($0, /"timestamp": *"[^"]*"/) { t = substr($0, RSTART, RLENGTH); sub(/^[^:]*: *"/, "", t); sub(/"$/, "", t)
            e = ep(t); if (e >= 0) { if (first == "") first = e; last = e } }
        model == "" && match($0, /"model": *"[^"]*"/) { m = substr($0, RSTART, RLENGTH); sub(/^[^:]*: *"/, "", m); sub(/"$/, "", m); model = m }
        match($0, /"output_tokens": *[0-9]+/) { o = substr($0, RSTART, RLENGTH); sub(/^[^:]*: */, "", o); out += o; seen = 1 }
        # ctx: el mayor «input + cache_read + cache_creation» de una usage (una línea del transcript)
        /"input_tokens": *[0-9]+/ { c = 0
            if (match($0, /"input_tokens": *[0-9]+/)) { o = substr($0, RSTART, RLENGTH); sub(/^[^:]*: */, "", o); c += o }
            if (match($0, /"cache_read_input_tokens": *[0-9]+/)) { o = substr($0, RSTART, RLENGTH); sub(/^[^:]*: */, "", o); c += o }
            if (match($0, /"cache_creation_input_tokens": *[0-9]+/)) { o = substr($0, RSTART, RLENGTH); sub(/^[^:]*: */, "", o); c += o }
            if (c > cmax) cmax = c; cseen = 1 }
        END { printf "%s %s %s %s\n", (model == "" ? "?" : model), (first == "" ? "?" : last - first), (seen ? out : "?"), (cseen ? cmax : "?") }')
    set -f
    # shellcheck disable=SC2086  # tres palabras sin espacios
    set -- $R
    set +f
    [ $# -eq 4 ] && { MODEL=$1; DUR=$2; TOK=$3; CTX=$4; }
    case $MODEL in *[!A-Za-z0-9._:/-]*) MODEL='?' ;; esac
fi
perf_emit agent "$SID" "$AT" "$MODEL" "$DUR/$TOK/$CTX"
exit 0
