#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# subagent-stop.sh — hook SubagentStop (.claude/settings.json): anota en el log de desempeño (bin/perf-log.sh) un evento
# «agent» por subagente que termina: agent_type, modelo y «duración s/tokens de salida», leídos del transcript del
# subagente (agent_transcript_path): el primer y el último «timestamp» y la suma de «output_tokens» de sus últimos
# 1 MB; lo que falta se anota «?». Sólo en ramas de trabajo (phase/<épica>/<fase> y epic/<slug> de /run-epic) y con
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
AT=$(json_str agent_type); [ -n "$AT" ] || AT='?'
case $AT in *[!A-Za-z0-9_:/.-]*) AT='?' ;; esac
TP=$(json_str agent_transcript_path)
MODEL='?'; DUR='?'; TOK='?'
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
        END { printf "%s %s %s\n", (model == "" ? "?" : model), (first == "" ? "?" : last - first), (seen ? out : "?") }')
    set -f
    # shellcheck disable=SC2086  # tres palabras sin espacios
    set -- $R
    set +f
    [ $# -eq 3 ] && { MODEL=$1; DUR=$2; TOK=$3; }
    case $MODEL in *[!A-Za-z0-9._:/-]*) MODEL='?' ;; esac
fi
perf_emit agent "$SID" "$AT" "$MODEL" "$DUR/$TOK"
exit 0
