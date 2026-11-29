#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# session-tokens.sh — los tokens que gastó la sesión actual, y qué los gastó.
#
# ◆ QUÉ HACE
#   Lee el transcript de la sesión (~/.claude/projects/<proyecto>/<session-id>.jsonl)
#   y los de sus subagentes (<session-id>/subagents/agent-*.jsonl), suma
#   message.usage por mensaje único (el transcript repite cada mensaje del
#   asistente: se deduplica por message.id) e imprime: el total con su desglose
#   (input, output, cache_creation, cache_read), el desglose por modelo y por
#   origen (sesión principal y cada subagente) y los 5 turnos más caros con la
#   herramienta que los provocó. Es la pista de dónde optimizar.
#   Sólo cuenta la sesión actual (docs/plan-1g.md): una fase, que se planifica y
#   se ejecuta en sesiones distintas, no se suma.
#
# ◆ USO
#   sh bin/session-tokens.sh [transcript.jsonl]
#   Sin argumento, el .jsonl más reciente del directorio del proyecto. Se puede
#   fijar el directorio con CLAUDE_PROJECT_DIR_TRANSCRIPTS.
#   El cierre de una fase guarda la salida en
#   .ai/epics/<NN-slug>/evidence/<FF>-tokens.txt.
#
# ◆ CONTRATO
#   Sale 0 siempre que no sea un error de uso: sin transcript imprime «sin
#   transcript» y no rompe el cierre. Sólo lee; sin dependencias (sh + python3).
# ─────────────────────────────────────────────────────────────────────────────
set -u
export LC_ALL=C

[ $# -le 1 ] || { echo 'uso: sh bin/session-tokens.sh [transcript.jsonl]' >&2; exit 2; }

if [ $# -eq 1 ]; then
    t=$1
else
    ROOT=$(cd "$(dirname "$0")/.." && pwd)
    # Claude Code nombra el directorio con la ruta del proyecto, cada «/» y «.» como «-».
    d=${CLAUDE_PROJECT_DIR_TRANSCRIPTS:-$HOME/.claude/projects/$(printf '%s' "$ROOT" | sed 's|[/.]|-|g')}
    # shellcheck disable=SC2012  # el más reciente; los nombres son UUID
    t=$(ls -t "$d"/*.jsonl 2>/dev/null | head -n 1)
fi
if [ -z "$t" ] || [ ! -f "$t" ]; then
    echo 'sin transcript: no se encontró el de la sesión; no hay total de tokens.'
    exit 0
fi
command -v python3 > /dev/null 2>&1 || { echo 'sin transcript: falta python3; no hay total de tokens.'; exit 0; }

exec python3 -I - "$t" <<'PY'
import glob, json, os, sys

main = sys.argv[1]
base = main[:-6] if main.endswith('.jsonl') else main
files = [('sesión', main)] + [
    (os.path.basename(p)[:-6], p) for p in sorted(glob.glob(os.path.join(base, 'subagents', 'agent-*.jsonl')))
]
KEYS = ('input_tokens', 'output_tokens', 'cache_creation_input_tokens', 'cache_read_input_tokens')
NAMES = ('input', 'output', 'cache_creation', 'cache_read')

msgs = {}  # id -> (origen, modelo, usage, herramientas)
for origin, path in files:
    try:
        fh = open(path, encoding='utf-8', errors='replace')
    except OSError:
        continue
    with fh:
        for line in fh:
            try:
                m = json.loads(line).get('message')
            except ValueError:
                continue
            if not isinstance(m, dict) or m.get('role') != 'assistant' or not m.get('id'):
                continue
            u = m.get('usage')
            if not isinstance(u, dict):
                continue
            tools = [c.get('name', '?') for c in m.get('content') or [] if isinstance(c, dict) and c.get('type') == 'tool_use']
            prev = msgs.get(m['id'])
            # Un mismo mensaje se repite por bloque de contenido: la última copia trae el usage final.
            msgs[m['id']] = (origin, m.get('model') or '?', u, tools + (prev[3] if prev else []))

def vec(u):
    return [int(u.get(k) or 0) for k in KEYS]

def add(acc, v):
    for i, x in enumerate(v):
        acc[i] += x

total = [0] * 4
by_model, by_origin = {}, {}
turns = []
for mid, (origin, model, u, tools) in msgs.items():
    v = vec(u)
    add(total, v)
    add(by_model.setdefault(model, [0] * 4), v)
    add(by_origin.setdefault(origin, [0] * 4), v)
    turns.append((sum(v), origin, model, sorted(set(tools)), v))

def fmt(v):
    return '%s  (%s)' % (format(sum(v), ','), ', '.join('%s %s' % (n, format(x, ',')) for n, x in zip(NAMES, v)))

print('Tokens de la sesión: %s' % format(sum(total), ','))
print('  mensajes únicos: %d · orígenes: %d (sesión + %d subagentes)' % (len(msgs), len(files), len(files) - 1))
print('  ' + fmt(total))
print()
print('Por modelo:')
for k, v in sorted(by_model.items(), key=lambda kv: -sum(kv[1])):
    print('  %-28s %s' % (k, fmt(v)))
print()
print('Por origen:')
for k, v in sorted(by_origin.items(), key=lambda kv: -sum(kv[1])):
    print('  %-28s %s' % (k, fmt(v)))
print()
print('Los 5 turnos más caros:')
for tot, origin, model, tools, v in sorted(turns, key=lambda t: -t[0])[:5]:
    print('  %s  %s · %s · %s' % (format(tot, ','), origin, model, ', '.join(tools) or 'sin herramienta'))
    print('      ' + fmt(v))
PY
