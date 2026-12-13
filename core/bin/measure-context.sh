#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# measure-context.sh — cuánto lee cada sesión antes de empezar a trabajar.
#
# ◆ QUÉ MIDE
#   Los caracteres de los archivos del protocolo que carga cada tipo de sesión
#   al arrancar:
#     cualquiera    CLAUDE.md
#     ejecutor      CLAUDE.md, la skill /phase, STATE, la salida de
#                   bin/phase-context.sh (project/README, lo de DOMAIN y
#                   BACKLOG que le toca y la fase anterior), RULES y WORKFLOW
#     cierre        lo que el ejecutor añade en el Paso C: phase/cierre.md y
#                   la skill /review
#     plan-epica    CLAUDE.md, STATE, bin/phase-context.sh, RULES, WORKFLOW,
#                   la skill /plan-epic, PROTOCOL, el formato de los paquetes
#                   (stages/README) y la plantilla de épica
#     plan-fase     CLAUDE.md, STATE, bin/phase-context.sh, RULES, WORKFLOW,
#                   la skill /plan-phase, PROTOCOL y la plantilla de fase
#     revisor       el subagente reviewer, RULES, WORKFLOW y lo que lee de
#                   .ai/project/ (ARCHITECTURE, CONTRACT, SENSITIVE-ZONES y
#                   DECISIONS); empieza sin CLAUDE.md ni la conversación
#     rescate       CLAUDE.md, la skill /close, phase/cierre.md, STATE,
#                   WORKFLOW y la plantilla de fase
#   Las sesiones que empiezan por CLAUDE.md suman además cada .claude/rules/**/*.md
#   sin «paths:» en su frontmatter: Claude Code las carga al arrancar. Las que
#   llevan «paths:» (los puentes del kit) no entran: se cargan al tocar un
#   archivo de su ámbito. El kit no trae ninguna sin «paths:».
#   Un elemento «@<script>» es lo que imprime bin/<script>.sh sin argumentos
#   (la fase activa, o «sin fase activa»): en un proyecto con historia es lo
#   que de verdad entra. No cuenta lo que la fase cita aparte (los temas de
#   .ai/rules/), ni la fase o el paquete con que se trabaja, ni el diff que lee
#   el revisor, ni .ai/archive/, que no se lee en frío. Es la línea base para
#   reducir el contexto: si un cambio del protocolo mueve qué lee una sesión,
#   la lista de abajo se cambia con él, y la del kit en
#   tests/context-baseline.txt.
#
# ◆ CÓMO CUENTA
#   Caracteres UTF-8, no bytes, y sin depender del locale: cuenta los bytes que
#   no son de continuación (10xxxxxx). Da lo mismo que `wc -m` con un locale
#   UTF-8.
#
# ◆ USO
#   sh bin/measure-context.sh [--detail] [<dir>]
#     <dir>      otra instalación (por defecto, la de este script)
#     --detail   además, una línea por archivo; la de @phase-context dice lo
#                que miden enteros DOMAIN.md, BACKLOG.md y project/README.md,
#                lo que se leía antes: es el ahorro en un proyecto con historia
#
# ◆ CONTRATO
#   Sale 0 e imprime una línea por sesión; != 0 si falta algún archivo. Sólo lee.
# ─────────────────────────────────────────────────────────────────────────────
set -u

DETAIL=0
[ "${1:-}" = --detail ] && { DETAIL=1; shift; }
ROOT=${1:-"$(dirname "$0")/.."}
cd "$ROOT" || exit 1

SESSIONS='cualquiera:CLAUDE.md
ejecutor:CLAUDE.md .claude/skills/phase/SKILL.md .ai/STATE.md @phase-context .ai/RULES.md .ai/WORKFLOW.md
cierre:.claude/skills/phase/cierre.md .claude/skills/review/SKILL.md
plan-epica:CLAUDE.md .ai/STATE.md @phase-context .ai/RULES.md .ai/WORKFLOW.md .claude/skills/plan-epic/SKILL.md .ai/PROTOCOL.md .ai/stages/README.md .ai/templates/epic-plan.template.md
plan-fase:CLAUDE.md .ai/STATE.md @phase-context .ai/RULES.md .ai/WORKFLOW.md .claude/skills/plan-phase/SKILL.md .ai/PROTOCOL.md .ai/templates/phase.template.md
revisor:.claude/agents/reviewer.md .ai/RULES.md .ai/WORKFLOW.md .ai/project/ARCHITECTURE.md .ai/project/CONTRACT.md .ai/project/SENSITIVE-ZONES.md .ai/project/DECISIONS.md
rescate:CLAUDE.md .claude/skills/close/SKILL.md .claude/skills/phase/cierre.md .ai/STATE.md .ai/WORKFLOW.md .ai/templates/phase.template.md'

chars() { LC_ALL=C tr -d '\200-\277' < "$1" | wc -c | tr -d ' '; }

# Las reglas de .claude/rules/ sin «paths:» y de .agents/rules/ con «trigger: always_on» (o sin «trigger:»), una por línea.
UNSCOPED=''
if [ -d .claude/rules ]; then
    UNSCOPED=$(find .claude/rules -type f -name '*.md' | sort | while read -r r; do
        # Con «paths:» en el frontmatter (entre las dos «---» del principio) es una regla por ruta: no entra.
        awk 'NR == 1 { if ($0 != "---") exit 1; next }
             $0 == "---" { exit 1 }
             /^paths[ \t]*:/ { f = 1; exit 0 }
             END { exit !f }' "$r" || printf '%s\n' "$r"
    done)
fi
if [ -d .agents/rules ]; then
    AGY_UNSCOPED=$(find .agents/rules -type f -name '*.md' | sort | while read -r r; do
        # Sólo entran al arranque las reglas sin «trigger: glob|model_decision|manual».
        awk 'NR == 1 { if ($0 != "---") exit 1; next }
             $0 == "---" { exit 1 }
             /^trigger[ \t]*:[ \t]*(glob|model_decision|manual)[ \t]*$/ { f = 1; exit 0 }
             END { exit !f }' "$r" || printf '%s\n' "$r"
    done)
    [ -z "$AGY_UNSCOPED" ] || UNSCOPED="${UNSCOPED:+$UNSCOPED
}$AGY_UNSCOPED"
fi

# La salida de bin/phase-context.sh, una vez: la leen varias sesiones.
PC=''
if [ -f bin/phase-context.sh ]; then
    PC=$(sh bin/phase-context.sh 2> /dev/null | LC_ALL=C tr -d '\200-\277' | wc -c | tr -d ' ')
fi

FAIL=0
printf 'Sesión         Caracteres  Archivos\n'    # literal: printf rellena por bytes y «ó» ocupa dos
printf '%s\n' "$SESSIONS" | while IFS=: read -r name files; do
    total=0; detail=''
    case $files in CLAUDE.md*) files="$files $(printf '%s' "$UNSCOPED" | tr '\n' ' ')" ;; esac
    for f in $files; do
        case $f in
            @phase-context)
                [ -n "$PC" ] || { printf '✗ %s: falta bin/phase-context.sh\n' "$name" >&2; exit 1; }
                n=$PC
                old=0
                for o in .ai/DOMAIN.md .ai/BACKLOG.md .ai/project/README.md; do [ -f "$o" ] && old=$((old + $(chars "$o"))); done
                note="  (enteros, DOMAIN.md + BACKLOG.md + project/README.md: $old)" ;;
            *)  [ -f "$f" ] || { printf '✗ %s: falta %s\n' "$name" "$f" >&2; exit 1; }
                n=$(chars "$f"); note='' ;;
        esac
        total=$((total + n))
        detail="$detail$(printf '    %8s  %s%s' "$n" "$f" "$note")
"
    done
    printf '%-13s %10s  %s\n' "$name" "$total" "$(printf '%s' "$files" | wc -w | tr -d ' ')"
    [ "$DETAIL" -eq 0 ] || printf '%s' "$detail"
done || FAIL=1
exit "$FAIL"
