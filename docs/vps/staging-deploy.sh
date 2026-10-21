#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# staging-deploy.sh — despliega una app de staging (docs/modos.md §Staging en el mismo VPS).
#
# ◆ QUÉ HACE
#   Como el usuario `staging`, sin sudo: trae el código nuevo de la rama de la app y lo deja en marcha.
#   - api: composer install, la compilación de assets si package.json la tiene, migrate, optimize:clear y reinicio
#          del worker y del scheduler.
#   - web: npm ci (npm install si no hay package-lock.json), npm run build y reinicio del proceso de Next.js.
#   Sólo corre un despliegue a la vez: los demás esperan (un build de Next.js necesita la memoria del VPS).
#
# ◆ USO
#   staging-deploy <app> [api|web|all]       (all por omisión)
#   La CI entra por SSH con la clave de la app, que sólo puede lanzar esta orden con la app fijada
#   (`command="staging-deploy <app>"` en authorized_keys). El ámbito sale de lo que escribe el cliente
#   (`ssh staging@host api`) y se valida aquí.
#
# ◆ CONTRATO
#   Sale 0 si despliega, 1 si falla y 2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -eu
export LC_ALL=C
PATH=/usr/local/bin:/usr/bin:/bin
export PATH

ROOT=${STAGING_ROOT:-/srv/staging}
CONF_DIR=${STAGING_CONF_DIR:-/etc/staging}

die()  { printf 'staging-deploy: %s\n' "$1" >&2; exit "${2:-1}"; }
step() { printf '[deploy %s] %s\n' "$app" "$1"; }

[ $# -ge 1 ] || die 'uso: staging-deploy <app> [api|web|all]' 2
app=$1
case "$app" in
    '' | -* | *[!a-z0-9-]*) die "nombre de app no válido: $app" 2 ;;
esac
scope=${2:-${SSH_ORIGINAL_COMMAND:-all}}
case "$scope" in
    api | web | all) ;;
    *) die "ámbito no válido: $scope (api, web o all)" 2 ;;
esac
[ -r "$CONF_DIR/apps/$app.conf" ] || die "la app $app no existe (staging-newapp)"
# shellcheck disable=SC1090
. "$CONF_DIR/apps/$app.conf"
BRANCH=${BRANCH:-main}
DEV_DEPS=${DEV_DEPS:-0}

# Las órdenes `systemctl --user` necesitan el bus del usuario, que una sesión de SSH sin terminal no siempre exporta.
XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
export XDG_RUNTIME_DIR

exec 9> "$ROOT/.deploy.lock"
flock 9

# update_repo <carpeta>: la carpeta queda igual que origin/<rama>, sin conservar nada local.
update_repo() {
    git -C "$1" fetch --quiet origin "$BRANCH"
    git -C "$1" reset --hard --quiet FETCH_HEAD
    git -C "$1" log -1 --format='  %h %s'
}

# npm_deps: `npm ci` si el repo tiene package-lock.json; `npm install` si no (base-api, por ejemplo, no lo trae).
npm_deps() {
    if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi
}

if [ "$scope" = api ] || [ "$scope" = all ]; then
    if [ -d "$ROOT/$app/api" ]; then
        cd "$ROOT/$app/api"
        step 'api: código'
        update_repo .
        step 'api: composer install'
        if [ "$DEV_DEPS" = 1 ]; then
            composer install --optimize-autoloader --no-interaction --no-progress
        else
            composer install --no-dev --optimize-autoloader --no-interaction --no-progress
        fi
        if [ -f package.json ] && grep -q '"build"' package.json; then
            step 'api: assets'
            npm_deps
            npm run build
        fi
        step 'api: migraciones'
        php artisan migrate --force
        php artisan optimize:clear
        php artisan queue:restart || true
        systemctl --user try-restart "staging-$app-scheduler.service" || true
    elif [ "$scope" = api ]; then
        die "la app $app no tiene api"
    fi
fi

if [ "$scope" = web ] || [ "$scope" = all ]; then
    if [ -d "$ROOT/$app/web" ]; then
        cd "$ROOT/$app/web"
        step 'web: código'
        update_repo .
        step 'web: dependencias'
        npm_deps
        step 'web: next build'
        NODE_OPTIONS=--max-old-space-size=3072 npm run build
        systemctl --user try-restart "staging-$app-web.service" || true
    elif [ "$scope" = web ]; then
        die "la app $app no tiene web"
    fi
fi

step 'hecho'
