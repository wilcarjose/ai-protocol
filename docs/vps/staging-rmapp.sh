#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# staging-rmapp.sh — quita una app del staging del VPS (docs/modos.md §Staging en el mismo VPS).
#
# ◆ QUÉ HACE
#   Como root. Lo contrario de staging-newapp: para y borra sus unidades de systemd, sus servidores de nginx y su
#   pool de PHP-FPM, borra su base de datos y su rol, su carpeta de /srv/staging, sus claves de despliegue y la de
#   la CI. No toca GitHub: la clave de despliegue y los secrets del repo se quitan allí.
#
# ◆ USO
#   sudo staging-rmapp <app>            sólo dice qué borraría
#   sudo staging-rmapp <app> --yes      lo borra, sin vuelta atrás
#
# ◆ CONTRATO
#   Sale 0 si lo hace (o lo dice), 1 si falla y 2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -eu
export LC_ALL=C
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

ROOT=${STAGING_ROOT:-/srv/staging}
CONF_DIR=${STAGING_CONF_DIR:-/etc/staging}
USAGE='uso: sudo staging-rmapp <app> [--yes]'

die() { printf 'staging-rmapp: %s\n' "$1" >&2; exit "${2:-1}"; }

[ "$(id -u)" -eq 0 ] || die 'hace falta root (sudo)' 2
[ $# -ge 1 ] && [ $# -le 2 ] || die "$USAGE" 2
app=$1
case "$app" in
    '' | -* | *[!a-z0-9-]*) die "nombre de app no válido: $app" 2 ;;
esac
yes=0
case "${2:-}" in
    '') ;;
    --yes) yes=1 ;;
    *) die "$USAGE" 2 ;;
esac
[ -r "$CONF_DIR/apps/$app.conf" ] || die "la app $app no existe"
# shellcheck disable=SC1091
. "$CONF_DIR/staging.conf"
home_staging=$(getent passwd staging | cut -d: -f6)
staging_uid=$(id -u staging)
db=$(printf '%s' "$app" | tr - _)

if [ "$yes" -eq 0 ]; then
    cat <<TXT
Borraría la app $app:
  unidades de systemd  staging-$app-web, -worker y -scheduler (usuario staging)
  nginx                /etc/nginx/sites-*/$app-api y $app-web
  PHP-FPM              /etc/php/$PHP_VERSION/fpm/pool.d/$app.conf
  base de datos        $db (y su rol)
  archivos             $ROOT/$app, $CONF_DIR/apps/$app.conf, $CONF_DIR/ci/$app y las claves de despliegue
Vuelve a lanzarlo con --yes para hacerlo.
TXT
    exit 0
fi

as_staging() { runuser -u staging -- env "XDG_RUNTIME_DIR=/run/user/$staging_uid" "$@"; }

# Los nombres, uno a uno: `staging-foo-*` también casaría con las unidades de una app que se llame foo-bar.
udir="$home_staging/.config/systemd/user"
found=0
for kind in web worker scheduler; do
    u="staging-$app-$kind.service"
    [ -e "$udir/$u" ] || continue
    found=1
    as_staging systemctl --user disable --now "$u" || true
    rm -f "$udir/$u"
done
[ "$found" -eq 0 ] || as_staging systemctl --user daemon-reload || true

for s in "$app-api" "$app-web"; do rm -f "/etc/nginx/sites-enabled/$s" "/etc/nginx/sites-available/$s"; done
nginx -t > /dev/null 2>&1 && systemctl reload nginx
if [ -e "/etc/php/$PHP_VERSION/fpm/pool.d/$app.conf" ]; then
    rm -f "/etc/php/$PHP_VERSION/fpm/pool.d/$app.conf"
    # Sin ningún pool, PHP-FPM no arranca: con el último, se para.
    if ls /etc/php/"$PHP_VERSION"/fpm/pool.d/*.conf > /dev/null 2>&1; then
        systemctl reload "php$PHP_VERSION-fpm"
    else
        systemctl disable --now "php$PHP_VERSION-fpm" > /dev/null 2>&1 || true
    fi
fi

if runuser -u postgres -- psql -tAc "SELECT 1 FROM pg_database WHERE datname = '$db'" | grep -q 1; then
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q -c "DROP DATABASE \"$db\" WITH (FORCE)"
fi
if runuser -u postgres -- psql -tAc "SELECT 1 FROM pg_roles WHERE rolname = '$db'" | grep -q 1; then
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q -c "DROP ROLE \"$db\""
fi

rm -rf "${ROOT:?}/$app"
rm -f "$CONF_DIR/apps/$app.conf" "$CONF_DIR/ci/$app" "$CONF_DIR/ci/$app.pub"
rm -f "$home_staging/.ssh/$app-api" "$home_staging/.ssh/$app-api.pub" "$home_staging/.ssh/$app-web" \
    "$home_staging/.ssh/$app-web.pub" "$home_staging/.ssh/config.d/$app-api" "$home_staging/.ssh/config.d/$app-web"
if [ -f "$home_staging/.ssh/authorized_keys" ]; then
    grep -v " staging-ci:$app\$" "$home_staging/.ssh/authorized_keys" > "$home_staging/.ssh/authorized_keys.new" || true
    mv "$home_staging/.ssh/authorized_keys.new" "$home_staging/.ssh/authorized_keys"
    chown staging:staging "$home_staging/.ssh/authorized_keys"
    chmod 600 "$home_staging/.ssh/authorized_keys"
fi
echo "✓ $app borrada"
