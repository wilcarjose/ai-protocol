#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# staging-newapp.sh — da de alta una app en el staging del VPS (docs/modos.md §Staging en el mismo VPS).
#
# ◆ QUÉ HACE
#   Como root, y repetible: si se corta, se vuelve a lanzar y sigue donde se quedó.
#   1. La base de datos de la app en PostgreSQL (rol y base propios, con PostGIS) y su contraseña.
#   2. Una clave de despliegue de GitHub por repo (sólo lectura) y el clon, como `staging`, en /srv/staging/<app>/.
#   3. El `.env` de la API (partiendo de su .env.example) y el .env.production.local de la web, con permisos 600.
#   4. El pool de PHP-FPM y los servidores de nginx: <app>-api.<dominio> y <app>.<dominio>.
#   5. Las unidades de systemd del usuario `staging`: web, worker de colas y scheduler.
#   6. El primer despliegue, y la clave con la que la CI de cada repo lo repite.
#
# ◆ USO
#   sudo staging-newapp <app> --api <repo> [--web <repo>] [--branch main] [--seed] [--dev-deps] [--no-worker]
#   --seed       corre `php artisan db:seed` tras el primer despliegue.
#   --dev-deps   instala también las dependencias de desarrollo de Composer: las semillas con factories necesitan
#                Faker. Como el resto de opciones, sólo cuenta al dar de alta la app.
#   <repo> es `org/repo`, `git@github.com:org/repo.git` o `https://github.com/org/repo`.
#   <app> son minúsculas, números y guiones: es el subdominio. Con sólo --web, la app no tiene API.
#
# ◆ CONTRATO
#   Sale 0 si la app queda en marcha, 3 si falta añadir una clave de despliegue en GitHub (lo dice) y 1 si falla;
#   2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
# shellcheck disable=SC2153  # PORT, BRANCH y WORKER salen del registro de la app, que se carga con `.`
set -eu
export LC_ALL=C
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

ROOT=${STAGING_ROOT:-/srv/staging}
CONF_DIR=${STAGING_CONF_DIR:-/etc/staging}
LIB=${STAGING_LIB:-/usr/local/lib/staging}
BIN=${STAGING_BIN:-/usr/local/bin}
USAGE='uso: sudo staging-newapp <app> --api <repo> [--web <repo>] [--branch main] [--seed] [--dev-deps] [--no-worker]'

die()  { printf 'staging-newapp: %s\n' "$1" >&2; exit "${2:-1}"; }
step() { printf '◆ %s\n' "$1"; }

[ "$(id -u)" -eq 0 ] || die 'hace falta root (sudo)' 2
[ $# -ge 1 ] || die "$USAGE" 2
app=$1
shift
case "$app" in
    '' | -* | *- | *[!a-z0-9-]*) die "nombre de app no válido: $app (minúsculas, números y guiones; sin guión al principio ni al final)" 2 ;;
esac
[ "${#app}" -le 30 ] || die 'el nombre de la app tiene como mucho 30 caracteres' 2

api_repo=''; web_repo=''; branch=main; seed=0; worker=1; dev_deps=0
while [ $# -gt 0 ]; do
    case "$1" in
        --api)       [ $# -ge 2 ] || die "$USAGE" 2; api_repo=$2; shift 2 ;;
        --web)       [ $# -ge 2 ] || die "$USAGE" 2; web_repo=$2; shift 2 ;;
        --branch)    [ $# -ge 2 ] || die "$USAGE" 2; branch=$2; shift 2 ;;
        --seed)      seed=1; shift ;;
        --dev-deps)  dev_deps=1; shift ;;
        --no-worker) worker=0; shift ;;
        *)           die "$USAGE" 2 ;;
    esac
done
[ -n "$api_repo" ] || [ -n "$web_repo" ] || die "hace falta --api, --web o los dos. $USAGE" 2

[ -r "$CONF_DIR/staging.conf" ] || die "falta $CONF_DIR/staging.conf: ¿se ejecutó bootstrap.sh?"
# shellcheck disable=SC1091
. "$CONF_DIR/staging.conf"
: "${STAGING_DOMAIN:?}" "${PHP_VERSION:?}"
[ -r "/etc/letsencrypt/live/$STAGING_DOMAIN/fullchain.pem" ] \
    || die "falta el certificado de $STAGING_DOMAIN: sin él nginx no arranca los servidores (bootstrap.sh --help)"

home_staging=$(getent passwd staging | cut -d: -f6)
[ -n "$home_staging" ] || die 'no existe el usuario staging (bootstrap.sh)'
staging_uid=$(id -u staging)
as_staging() { runuser -u staging -- env "XDG_RUNTIME_DIR=/run/user/$staging_uid" "$@"; }

db=$(printf '%s' "$app" | tr - _)
api_host="$app-api.$STAGING_DOMAIN"
web_host="$app.$STAGING_DOMAIN"
mkdir -p "$CONF_DIR/apps" "$CONF_DIR/ci"

# repo_path <repo>: «org/repo» de cualquiera de las formas de la URL.
repo_path() {
    printf '%s\n' "$1" | sed -e 's#^git@[^:]*:##' -e 's#^[a-z+]*://[^/]*/##' -e 's#\.git$##' -e 's#/$##'
}

# render <plantilla> <destino>: sustituye @@APP@@, @@DOMAIN@@, @@PORT@@ y @@PHP@@.
render() {
    sed -e "s#@@APP@@#$app#g" -e "s#@@DOMAIN@@#$STAGING_DOMAIN#g" -e "s#@@PORT@@#$port#g" \
        -e "s#@@PHP@@#$PHP_VERSION#g" "$LIB/templates/$1" > "$2"
}

# set_env <archivo> <CLAVE> <valor>: cambia la línea CLAVE=… o la añade.
set_env() {
    esc=$(printf '%s' "$3" | sed -e 's/[\\|&]/\\&/g')
    if grep -q "^$2=" "$1"; then sed -i "s|^$2=.*|$2=$esc|" "$1"; else printf '%s=%s\n' "$2" "$3" >> "$1"; fi
}

# ── 0. El registro de la app y su puerto ────────────────────────────────────
conf="$CONF_DIR/apps/$app.conf"
if [ -r "$conf" ]; then
    # shellcheck disable=SC1090,SC2153
    old=$(. "$conf" && printf '%s|%s' "$API_REPO" "$WEB_REPO")
    [ "$old" = "$api_repo|$web_repo" ] \
        || die "$app ya existe con otros repos (staging-rmapp $app --yes, o usa otro nombre)"
else
    # Desde el 4101, no desde el 3001: el 3000 a 3999 es del desarrollo (el servidor de Next.js, los E2E de base-web en el
    # 3001 y el 3101), y un E2E que encuentra ocupado su puerto reutiliza el staging que escucha ahí.
    port=${STAGING_PORT_BASE:-4101}
    if [ -n "$web_repo" ]; then
        used=$(cat "$CONF_DIR"/apps/*.conf 2> /dev/null | sed -n 's/^PORT=//p')
        while printf '%s\n' "$used" | grep -qx "$port"; do port=$((port + 1)); done
    else
        port=0
    fi
    printf 'PORT=%s\nAPI_REPO=%s\nWEB_REPO=%s\nBRANCH=%s\nWORKER=%s\nDEV_DEPS=%s\n' "$port" "$api_repo" "$web_repo" "$branch" "$worker" "$dev_deps" > "$conf"
fi
# shellcheck disable=SC1090
. "$conf"
port=$PORT

# ── 1. La base de datos ─────────────────────────────────────────────────────
# La contraseña nueva cuenta sólo si la API aún no tiene .env: si lo tiene, se queda la suya. Va por la entrada de
# psql, no por su línea de órdenes, donde la vería cualquier usuario del VPS.
db_pw=''
if [ -n "$api_repo" ]; then
    step "base de datos $db"
    if [ -r "$ROOT/$app/api/.env" ] && grep -q '^DB_PASSWORD=.' "$ROOT/$app/api/.env"; then
        db_pw=$(sed -n 's/^DB_PASSWORD=//p' "$ROOT/$app/api/.env")
    else
        db_pw=$(openssl rand -hex 24)
    fi
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q > /dev/null <<SQL
\set db '$db'
\set pw '$db_pw'
SELECT format('CREATE ROLE %I LOGIN', :'db') WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'db') \gexec
SELECT format('CREATE DATABASE %I OWNER %I', :'db', :'db') WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'db') \gexec
SELECT format('REVOKE CONNECT ON DATABASE %I FROM PUBLIC', :'db') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L', :'db', :'pw') \gexec
SQL
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q -d "$db" -c 'CREATE EXTENSION IF NOT EXISTS postgis' > /dev/null
fi

# ── 2. Las claves de despliegue y los clones ────────────────────────────────
install -d -m 700 -o staging -g staging "$home_staging/.ssh" "$home_staging/.ssh/config.d"
touch "$home_staging/.ssh/config" "$home_staging/.ssh/authorized_keys"
if ! grep -q '^Include config.d/\*' "$home_staging/.ssh/config"; then
    { echo 'Include config.d/*'; cat "$home_staging/.ssh/config"; } > "$home_staging/.ssh/config.new"
    mv "$home_staging/.ssh/config.new" "$home_staging/.ssh/config"
fi
chown staging:staging "$home_staging/.ssh/config" "$home_staging/.ssh/authorized_keys"
chmod 600 "$home_staging/.ssh/config" "$home_staging/.ssh/authorized_keys"
install -d -m 750 -o staging -g staging "$ROOT/$app"

# clone <api|web> <repo>: la clave de despliegue del repo y su clon. Si GitHub aún no tiene la clave, lo dice y sigue.
missing_key=0
clone() {
    kind=$1
    repo=$2
    key="$home_staging/.ssh/$app-$kind"
    alias_host="github-$app-$kind"
    [ -f "$key" ] || as_staging ssh-keygen -q -t ed25519 -N '' -C "staging:$app-$kind" -f "$key"
    printf 'Host %s\n    HostName github.com\n    User git\n    IdentityFile %s\n    IdentitiesOnly yes\n    StrictHostKeyChecking accept-new\n' \
        "$alias_host" "$key" > "$home_staging/.ssh/config.d/$app-$kind"
    chown staging:staging "$home_staging/.ssh/config.d/$app-$kind"
    path=$(repo_path "$repo")
    url="git@$alias_host:$path.git"
    [ ! -d "$ROOT/$app/$kind/.git" ] || return 0
    step "clon de $path"
    if ! as_staging git ls-remote --exit-code "$url" HEAD > /dev/null 2>&1; then
        printf 'No llego a %s con la clave de despliegue. Añádela en GitHub (sólo lectura) y vuelve a lanzar esta orden:\n' "$path" >&2
        printf '  %s\n' "$(cat "$key.pub")" >&2
        printf '  gh repo deploy-key add %s.pub -R %s -t staging-%s\n' "$key" "$path" "$app" >&2
        missing_key=1
        return 0
    fi
    as_staging git clone --quiet --branch "$BRANCH" "$url" "$ROOT/$app/$kind"
}
[ -z "$api_repo" ] || clone api "$api_repo"
[ -z "$web_repo" ] || clone web "$web_repo"
[ "$missing_key" -eq 0 ] || exit 3

# ── 3. Los .env ─────────────────────────────────────────────────────────────
# Se escriben aparte y se renombran al final: un .env a medias haría que otra pasada diera por buena su contraseña.
if [ -n "$api_repo" ] && [ ! -f "$ROOT/$app/api/.env" ]; then
    step '.env de la API'
    f="$ROOT/$app/api/.env.new"
    cp "$ROOT/$app/api/.env.example" "$f"
    set_env "$f" APP_KEY "base64:$(openssl rand -base64 32)"
    set_env "$f" APP_ENV staging
    set_env "$f" APP_DEBUG false
    set_env "$f" APP_URL "https://$api_host"
    set_env "$f" FRONTEND_URL "https://$web_host"
    set_env "$f" TRUSTED_PROXIES 127.0.0.1
    set_env "$f" DB_CONNECTION pgsql
    set_env "$f" DB_HOST 127.0.0.1
    set_env "$f" DB_PORT 5432
    set_env "$f" DB_DATABASE "$db"
    set_env "$f" DB_USERNAME "$db"
    set_env "$f" DB_PASSWORD "$db_pw"
    set_env "$f" CACHE_PREFIX "${db}_"
    set_env "$f" REDIS_PREFIX "${db}_"
    chown staging:staging "$f"
    chmod 600 "$f"
    mv "$f" "$ROOT/$app/api/.env"
fi
if [ -n "$web_repo" ] && [ ! -f "$ROOT/$app/web/.env.production.local" ]; then
    step '.env de la web'
    f="$ROOT/$app/web/.env.production.local.new"
    {
        [ -z "$api_repo" ] || printf 'API_URL=https://%s/api\n' "$api_host"
        printf 'SITE_URL=https://%s\nCLIENT_IP_HEADER=x-real-ip\nLOG_LEVEL=info\n' "$web_host"
    } > "$f"
    chown staging:staging "$f"
    chmod 600 "$f"
    mv "$f" "$ROOT/$app/web/.env.production.local"
fi

# ── 4. PHP-FPM y nginx ──────────────────────────────────────────────────────
step 'PHP-FPM y nginx'
if [ -n "$api_repo" ]; then
    render fpm-pool.conf "/etc/php/$PHP_VERSION/fpm/pool.d/$app.conf"
    "php-fpm$PHP_VERSION" -t > /dev/null 2>&1 || die "la configuración de PHP-FPM no es válida (php-fpm$PHP_VERSION -t)"
    systemctl enable "php$PHP_VERSION-fpm" > /dev/null 2>&1
    systemctl reload-or-restart "php$PHP_VERSION-fpm"
    render nginx-api.conf "/etc/nginx/sites-available/$app-api"
    ln -sf "/etc/nginx/sites-available/$app-api" "/etc/nginx/sites-enabled/$app-api"
fi
if [ -n "$web_repo" ]; then
    render nginx-web.conf "/etc/nginx/sites-available/$app-web"
    ln -sf "/etc/nginx/sites-available/$app-web" "/etc/nginx/sites-enabled/$app-web"
fi
nginx -t > /dev/null 2>&1 || { nginx -t >&2; die 'la configuración de nginx no es válida'; }
systemctl reload nginx

# ── 5. Las unidades de systemd del usuario staging ──────────────────────────
step 'unidades de systemd'
units="$home_staging/.config/systemd/user"
install -d -o staging -g staging "$home_staging/.config" "$home_staging/.config/systemd" "$units"
enable=''
if [ -n "$web_repo" ]; then
    render unit-web.service "$units/staging-$app-web.service"
    enable="$enable staging-$app-web.service"
fi
if [ -n "$api_repo" ] && [ "$WORKER" = 1 ]; then
    render unit-worker.service "$units/staging-$app-worker.service"
    render unit-scheduler.service "$units/staging-$app-scheduler.service"
    enable="$enable staging-$app-worker.service staging-$app-scheduler.service"
fi
[ -z "$enable" ] || chown staging:staging "$units"/staging-"$app"-*.service
as_staging systemctl --user daemon-reload

# ── 6. El primer despliegue ─────────────────────────────────────────────────
step 'primer despliegue'
as_staging "$BIN/staging-deploy" "$app" all
if [ "$seed" -eq 1 ] && [ -n "$api_repo" ]; then
    step 'semilla de la base de datos'
    (cd "$ROOT/$app/api" && as_staging php artisan db:seed --force)
fi
# shellcheck disable=SC2086
[ -z "$enable" ] || as_staging systemctl --user enable --now $enable

# ── 7. La clave con la que la CI despliega ──────────────────────────────────
ci_key="$CONF_DIR/ci/$app"
[ -f "$ci_key" ] || ssh-keygen -q -t ed25519 -N '' -C "staging-ci:$app" -f "$ci_key"
grep -v " staging-ci:$app\$" "$home_staging/.ssh/authorized_keys" > "$home_staging/.ssh/authorized_keys.new" || true
printf 'command="%s/staging-deploy %s",restrict %s\n' "$BIN" "$app" "$(cat "$ci_key.pub")" >> "$home_staging/.ssh/authorized_keys.new"
mv "$home_staging/.ssh/authorized_keys.new" "$home_staging/.ssh/authorized_keys"
chown staging:staging "$home_staging/.ssh/authorized_keys"
chmod 600 "$home_staging/.ssh/authorized_keys"

printf '\n✓ %s en marcha\n' "$app"
[ -z "$api_repo" ] || printf '  API  https://%s\n' "$api_host"
[ -z "$web_repo" ] || printf '  Web  https://%s\n' "$web_host"
cat <<TXT

Para que cada push a main se despliegue solo, en cada repo (desde tu equipo, con gh):
  ssh <admin>@<vps> sudo cat $ci_key | gh secret set STAGING_SSH_KEY -R <org/repo>
  gh variable set STAGING_HOST -R <org/repo> --body <vps>
  gh variable set STAGING_HOST_KEY -R <org/repo> --body "\$(ssh-keyscan -t ed25519 <vps> 2>/dev/null | grep -v '^#')"
y copia docs/vps/templates/deploy-staging.yml del kit a .github/workflows/ (STAGING_SCOPE: api en la API, web en la web).
TXT
