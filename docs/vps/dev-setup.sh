#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# dev-setup.sh — deja un repo clonado en el home de los agentes listo para ejecutar fases (docs/modos.md §Un repo de
# desarrollo en el VPS).
#
# ◆ QUÉ HACE
#   Como root, y repetible, sobre cada carpeta de repo que se le pase:
#   - En cualquier repo: ignora `.claude/worktrees/` en su `.git/info/exclude`, para que las sesiones de Remote Control
#     no ensucien su estado de git.
#   - En un repo de Laravel (tiene `artisan`):
#       · una base de desarrollo propia, dueña `agentes`, con PostGIS. Es distinta de `testing`, la de los tests: el
#         gate «contrato» (scramble:export) lee el esquema de los modelos con la conexión de `.env`. Su nombre es el
#         de DB_DATABASE en `.env` o `.env.example`;
#       · el `.env` (de `.env.example`) con esa base y el rol `agentes`; `composer install` si falta `vendor/`, la
#         APP_KEY y las migraciones;
#       · un `.worktreeinclude` con `.env`, para que cada worktree de una fase lo herede (un worktree es un checkout
#         nuevo y sin `.env`). Si el repo ya lleva su `.worktreeinclude`, lo respeta.
#     Las fases comparten esa base: una fase a la vez por proyecto, como con `testing`.
#
# ◆ USO
#   sudo dev-setup [--db <nombre>] <carpeta> [<carpeta>…]
#   --db   el nombre de la base, en vez del de .env; sólo con una carpeta.
#
# ◆ CONTRATO
#   Sale 0 si deja todo listo, 1 si falla y 2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -eu
export LC_ALL=C
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

AGENT_HOME=${DEV_HOME:-/home/agentes}
USAGE='uso: sudo dev-setup [--db <nombre>] <carpeta> [<carpeta>…]'

die()  { printf 'dev-setup: %s\n' "$1" >&2; exit "${2:-1}"; }
step() { printf '  ◆ %s\n' "$1"; }

db_name=''
repos=''
while [ $# -gt 0 ]; do
    case "$1" in
        --db) [ $# -ge 2 ] || die "$USAGE" 2; db_name=$2; shift 2 ;;
        -*)   die "$USAGE" 2 ;;
        *)    repos="$repos
$1"; shift ;;
    esac
done
[ -n "$repos" ] || die "$USAGE" 2
if [ -n "$db_name" ]; then
    [ "$(printf '%s\n' "$repos" | grep -c .)" -eq 1 ] || die '--db sólo vale con una carpeta' 2
    case "$db_name" in *[!a-z0-9_]* | '') die "nombre de base no válido: $db_name (minúsculas, números y _)" 2 ;; esac
fi
[ "$(id -u)" -eq 0 ] || die 'hace falta root (sudo)' 2

as_agentes() { runuser -u agentes -- env "HOME=$AGENT_HOME" "$@"; }

# ensure_line <archivo> <línea>: la añade, como agentes, si no está.
ensure_line() {
    # shellcheck disable=SC2016  # el script va entre comillas simples a propósito: lo expande el sh de agentes
    as_agentes sh -c 'grep -qxF "$1" "$2" 2> /dev/null || printf "%s\n" "$1" >> "$2"' sh "$2" "$1"
}

# set_env <archivo> <CLAVE> <valor>: cambia la línea CLAVE=… o la añade.
set_env() {
    esc=$(printf '%s' "$3" | sed -e 's/[\\|&]/\\&/g')
    if grep -q "^$2=" "$1"; then sed -i "s|^$2=.*|$2=$esc|" "$1"; else printf '%s=%s\n' "$2" "$3" >> "$1"; fi
}

setup_laravel() {
    name=$db_name
    [ -n "$name" ] || name=$(sed -n 's/^DB_DATABASE=//p' .env 2> /dev/null | head -1)
    [ -n "$name" ] || name=$(sed -n 's/^DB_DATABASE=//p' .env.example 2> /dev/null | head -1)
    [ -n "$name" ] || name=$(basename "$PWD" | tr - _)
    case "$name" in *[!a-z0-9_]* | '') die "$PWD: la base «$name» no es un nombre válido (--db <nombre>)" ;; esac
    [ "$name" != testing ] || die "$PWD: la base de desarrollo no puede ser testing, que es la de los tests (--db <nombre>)" 2

    step "base de datos $name"
    runuser -u postgres -- env PGOPTIONS='-c client_min_messages=warning' psql -v ON_ERROR_STOP=1 -q > /dev/null <<SQL
\set db '$name'
SELECT format('CREATE DATABASE %I OWNER agentes', :'db') WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'db') \gexec
SQL
    runuser -u postgres -- env PGOPTIONS='-c client_min_messages=warning' psql -v ON_ERROR_STOP=1 -q -d "$name" -c 'CREATE EXTENSION IF NOT EXISTS postgis' > /dev/null

    step '.env'
    if [ ! -f .env ]; then
        [ -f .env.example ] || die "$PWD: ni .env ni .env.example"
        as_agentes cp .env.example .env
    fi
    set_env .env DB_CONNECTION pgsql
    set_env .env DB_HOST 127.0.0.1
    set_env .env DB_PORT 5432
    set_env .env DB_DATABASE "$name"
    set_env .env DB_USERNAME agentes
    set_env .env DB_PASSWORD agentes
    chown agentes:agentes .env
    chmod 600 .env

    if [ ! -d vendor ]; then
        step 'composer install'
        as_agentes composer install --no-interaction --no-progress --quiet
    fi
    if ! grep -q '^APP_KEY=.' .env; then
        step 'APP_KEY'
        as_agentes php artisan key:generate --no-interaction > /dev/null
    fi
    step 'migraciones'
    as_agentes php artisan migrate --force --no-interaction > /dev/null

    if [ -e .worktreeinclude ]; then
        grep -qxF .env .worktreeinclude || printf '  aviso: %s/.worktreeinclude existe y no lista .env: añádelo, o los worktrees nacerán sin él\n' "$PWD" >&2
    else
        step '.worktreeinclude'
        as_agentes sh -c 'printf ".env\n" > .worktreeinclude'
        ensure_line .git/info/exclude .worktreeinclude
    fi
    ensure_line .git/info/exclude .env
}

for dir in $repos; do
    [ -d "$dir" ] || die "no existe la carpeta $dir" 2
    dir=$(cd "$dir" && pwd)
    case "$dir" in "$AGENT_HOME"/*) ;; *) die "$dir no está en $AGENT_HOME" 2 ;; esac
    [ -d "$dir/.git" ] || die "$dir no es la raíz de un repo de git" 2
    printf '◆ %s\n' "$dir"
    cd "$dir"
    ensure_line .git/info/exclude '.claude/worktrees/'
    if [ -f artisan ]; then setup_laravel; else step 'sin artisan: no hay base de datos que preparar'; fi
    printf '  ✓ listo\n'
done
