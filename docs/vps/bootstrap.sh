#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# bootstrap.sh — deja un VPS Ubuntu 24.04 listo para desarrollo y staging (docs/modos.md §VPS).
#
# ◆ QUÉ HACE
#   Como root, una vez por VPS, y repetible: lo que ya está no se toca, y volver a lanzarlo actualiza los scripts.
#   - Las herramientas, sin Docker: git, tmux, gh, nginx, PHP 8.4-FPM, Composer, Node 22, PostgreSQL 17 con PostGIS,
#     Redis y gitleaks.
#   - Dos usuarios sin sudo: `agentes` (las sesiones de Claude y sus tests, con la base `testing`) y `staging` (las
#     apps desplegadas). `agentes` no lee nada de /srv/staging.
#   - Un certificado comodín de Let's Encrypt para *.<dominio>, con DNS de DigitalOcean, y un nginx que no responde a
#     lo que no es una app.
#   - ufw (SSH, 80 y 443), fail2ban y 4 GB de swap.
#   - La unidad de systemd de Remote Control, `staging-newapp`, `staging-deploy`, `staging-rmapp` y `dev-setup`.
#   No hace el login de Claude ni el de GitHub: son interactivos y lo dice al terminar.
#
# ◆ USO
#   sudo sh bootstrap.sh --domain stg.ejemplo.com --email yo@ejemplo.com --do-token-file <archivo con el token>
#   (o DO_TOKEN=<token> delante del sh, que deja el token en el historial)
#     --domain       el dominio de staging: cada app es <app>.<dominio> y <app>-api.<dominio>. Necesita un
#                    registro A `*.<dominio>` hacia este VPS.
#     --email        el correo de los avisos de Let's Encrypt.
#     --do-token-file <ruta>   el token de DigitalOcean (alcance `domain`: create, read, delete), si no va en DO_TOKEN.
#     --skip-cert    no pide el certificado ahora (staging-newapp no funcionará hasta que exista).
#     --container    no toca ufw, fail2ban ni la swap: para probarlo en un contenedor.
#
# ◆ CONTRATO
#   Sale 0 si termina y 1 si falla; 2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -eu
export LC_ALL=C
export DEBIAN_FRONTEND=noninteractive
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

PHP_VERSION=8.4
GITLEAKS_VERSION=8.30.1
USAGE='uso: sudo DO_TOKEN=… sh bootstrap.sh --domain <dominio> --email <correo> [--do-token-file <ruta>] [--skip-cert] [--container]'

die()  { printf 'bootstrap: %s\n' "$1" >&2; exit "${2:-1}"; }
step() { printf '◆ %s\n' "$1"; }
has()  { command -v "$1" > /dev/null 2>&1; }

domain=''; email=''; token_file=''; skip_cert=0; container=0
while [ $# -gt 0 ]; do
    case "$1" in
        --domain)         [ $# -ge 2 ] || die "$USAGE" 2; domain=$2; shift 2 ;;
        --email)          [ $# -ge 2 ] || die "$USAGE" 2; email=$2; shift 2 ;;
        --do-token-file)  [ $# -ge 2 ] || die "$USAGE" 2; token_file=$2; shift 2 ;;
        --skip-cert)      skip_cert=1; shift ;;
        --container)      container=1; shift ;;
        *)                die "$USAGE" 2 ;;
    esac
done
[ "$(id -u)" -eq 0 ] || die 'hace falta root (sudo)' 2
[ -n "$domain" ] || die "falta --domain. $USAGE" 2
case "$domain" in
    *[!a-z0-9.-]* | .* | *. | *..* ) die "dominio no válido: $domain" 2 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)
for f in staging-newapp.sh staging-deploy.sh staging-rmapp.sh dev-setup.sh rc-reaper.sh rc-reaper.service rc-reaper.timer remote-control@.service templates/nginx-default.conf; do
    [ -r "$here/$f" ] || die "falta $here/$f: lanza el script desde una copia completa del kit"
done

# shellcheck disable=SC1091
. /etc/os-release
[ "${ID:-}" = ubuntu ] && [ "${VERSION_ID:-}" = 24.04 ] || die "pensado para Ubuntu 24.04 (esto es ${PRETTY_NAME:-desconocido})"

cert="/etc/letsencrypt/live/$domain/fullchain.pem"
if [ "$skip_cert" -eq 0 ] && [ ! -e "$cert" ]; then
    [ -n "$email" ] || die "falta --email (o --skip-cert). $USAGE" 2
    if [ -n "$token_file" ]; then
        [ -r "$token_file" ] || die "no leo $token_file" 2
        DO_TOKEN=$(cat "$token_file")
    fi
    [ -n "${DO_TOKEN:-}" ] || [ -e /etc/letsencrypt/digitalocean.ini ] \
        || die 'falta el token de DigitalOcean para el certificado comodín: DO_TOKEN=… o --do-token-file (o --skip-cert)' 2
fi

# ── Paquetes ────────────────────────────────────────────────────────────────
step 'paquetes base'
apt-get update -qq
apt-get install -y -qq git tmux unzip curl ca-certificates openssl nginx redis-server certbot \
    python3-certbot-dns-digitalocean postgresql-common software-properties-common > /dev/null

# gh del repositorio oficial, no el de Ubuntu: el 24.04 trae la 2.45, y con ella `gh pr edit --body-file` falla
# («Projects (classic) is being deprecated»), que es lo que pide la entrega de una fase.
if [ ! -e /etc/apt/sources.list.d/github-cli.list ]; then
    step 'GitHub CLI (repositorio oficial)'
    install -d -m 755 /etc/apt/keyrings
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
    chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
    printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
        "$(dpkg --print-architecture)" > /etc/apt/sources.list.d/github-cli.list
    apt-get update -qq
fi
apt-get install -y -qq gh > /dev/null

if ! dpkg -s postgresql-17-postgis-3 > /dev/null 2>&1; then
    step 'PostgreSQL 17 con PostGIS'
    /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y > /dev/null
    apt-get install -y -qq postgresql-17-postgis-3 > /dev/null
fi

if ! dpkg -s "php$PHP_VERSION-fpm" > /dev/null 2>&1; then
    step "PHP $PHP_VERSION"
    add-apt-repository -y ppa:ondrej/php > /dev/null 2>&1
    apt-get update -qq
    apt-get install -y -qq "php$PHP_VERSION-cli" "php$PHP_VERSION-fpm" "php$PHP_VERSION-mbstring" "php$PHP_VERSION-xml" \
        "php$PHP_VERSION-curl" "php$PHP_VERSION-zip" "php$PHP_VERSION-intl" "php$PHP_VERSION-bcmath" "php$PHP_VERSION-gd" \
        "php$PHP_VERSION-pgsql" "php$PHP_VERSION-sqlite3" "php$PHP_VERSION-redis" > /dev/null
fi
printf 'upload_max_filesize = 40M\npost_max_size = 40M\nmemory_limit = 256M\n' > "/etc/php/$PHP_VERSION/fpm/conf.d/99-staging.ini"
# El pool `www` que trae el paquete no lo usa nadie: cada app tiene el suyo. Sin ningún pool PHP-FPM no arranca, así que
# se queda parado hasta que staging-newapp crea el primero.
if [ -e "/etc/php/$PHP_VERSION/fpm/pool.d/www.conf" ]; then
    mv "/etc/php/$PHP_VERSION/fpm/pool.d/www.conf" "/etc/php/$PHP_VERSION/fpm/pool.d/www.conf.disabled"
    systemctl disable --now "php$PHP_VERSION-fpm" > /dev/null 2>&1 || true
fi

if ! has composer; then
    step 'Composer'
    curl -fsSL https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer > /dev/null
fi
if ! node --version 2> /dev/null | grep -q '^v22\.'; then
    step 'Node 22'
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - > /dev/null
    apt-get install -y -qq nodejs > /dev/null
fi
if ! has gitleaks; then
    step 'gitleaks'
    curl -sSfL "https://github.com/gitleaks/gitleaks/releases/download/v$GITLEAKS_VERSION/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" \
        | tar xz -C /usr/local/bin gitleaks
fi

# ── Usuarios ────────────────────────────────────────────────────────────────
step 'usuarios agentes y staging'
for u in agentes staging; do
    id "$u" > /dev/null 2>&1 || adduser --disabled-password --gecos '' "$u" > /dev/null
done
# Sus servicios de systemd siguen en marcha sin sesión abierta, y los reinicia sin sudo.
loginctl enable-linger staging
install -d -m 750 -o staging -g staging /srv/staging
# nginx (www-data) tiene que llegar hasta public/ de cada API: va en el grupo de staging, que lee el código pero no
# los .env (600). `agentes`, que no está en él, no entra en /srv/staging.
usermod -aG staging www-data
if [ ! -x /home/agentes/.local/bin/claude ]; then
    runuser -u agentes -- sh -c 'curl -fsSL https://claude.ai/install.sh | bash' > /dev/null 2>&1 \
        || printf 'aviso: no se instaló Claude Code; como agentes: curl -fsSL https://claude.ai/install.sh | bash\n' >&2
fi

# ── PostgreSQL: la base de los tests de los agentes ─────────────────────────
step 'base de datos de los tests'
systemctl enable --now postgresql redis-server > /dev/null 2>&1 || true
runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q > /dev/null <<'SQL'
SELECT 'CREATE ROLE agentes LOGIN PASSWORD ''agentes''' WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'agentes') \gexec
SELECT 'CREATE DATABASE testing OWNER agentes' WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'testing') \gexec
SQL
runuser -u postgres -- psql -v ON_ERROR_STOP=1 -q -d testing -c 'CREATE EXTENSION IF NOT EXISTS postgis' > /dev/null

# ── Certificado comodín ─────────────────────────────────────────────────────
if [ "$skip_cert" -eq 0 ] && [ ! -e "$cert" ]; then
    step "certificado de *.$domain"
    if [ -n "${DO_TOKEN:-}" ]; then
        umask 077
        printf 'dns_digitalocean_token = %s\n' "$DO_TOKEN" > /etc/letsencrypt/digitalocean.ini
        umask 022
    fi
    chmod 600 /etc/letsencrypt/digitalocean.ini
    certbot certonly --non-interactive --agree-tos -m "$email" --cert-name "$domain" \
        --dns-digitalocean --dns-digitalocean-credentials /etc/letsencrypt/digitalocean.ini \
        --dns-digitalocean-propagation-seconds 60 -d "$domain" -d "*.$domain" \
        --deploy-hook 'systemctl reload nginx'
fi

# ── nginx ───────────────────────────────────────────────────────────────────
step 'nginx'
rm -f /etc/nginx/sites-enabled/default
printf 'server_tokens off;\nssl_protocols TLSv1.2 TLSv1.3;\nssl_session_cache shared:SSL:10m;\n' > /etc/nginx/conf.d/staging.conf
cp "$here/templates/nginx-default.conf" /etc/nginx/sites-available/00-default
[ ! -e "$cert" ] || sed "s#@@DOMAIN@@#$domain#g" "$here/templates/nginx-default-ssl.conf" >> /etc/nginx/sites-available/00-default
ln -sf /etc/nginx/sites-available/00-default /etc/nginx/sites-enabled/00-default
nginx -t > /dev/null 2>&1 || { nginx -t >&2; die 'la configuración de nginx no es válida'; }
systemctl enable --now nginx > /dev/null 2>&1 || true
# restart y no reload: un grupo nuevo de www-data sólo lo toma el proceso maestro al arrancar.
systemctl restart nginx

# ── Cortafuegos, fail2ban y swap ────────────────────────────────────────────
if [ "$container" -eq 0 ]; then
    step 'ufw, fail2ban y swap'
    apt-get install -y -qq ufw fail2ban > /dev/null
    # El puerto de SSH sale de la configuración de sshd, no se supone: con otro, ufw cerraría la sesión.
    for p in $(sshd -T | sed -n 's/^port //p'); do ufw allow "$p/tcp" > /dev/null; done
    ufw allow 80/tcp > /dev/null
    ufw allow 443/tcp > /dev/null
    ufw --force enable > /dev/null
    systemctl enable --now fail2ban > /dev/null 2>&1
    if [ -z "$(swapon --show --noheadings)" ]; then
        fallocate -l 4G /swapfile
        chmod 600 /swapfile
        mkswap /swapfile > /dev/null
        swapon /swapfile
        grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
    fi
fi

# ── Los scripts del kit ─────────────────────────────────────────────────────
step 'staging-newapp, staging-deploy, staging-rmapp, dev-setup y rc-reaper'
install -d /usr/local/lib/staging/templates /etc/staging /etc/staging/apps /etc/remote-control
for t in "$here"/templates/*; do install -m 644 "$t" /usr/local/lib/staging/templates/; done
for s in newapp deploy rmapp; do install -m 755 "$here/staging-$s.sh" "/usr/local/bin/staging-$s"; done
install -m 755 "$here/dev-setup.sh" /usr/local/bin/dev-setup
printf 'STAGING_DOMAIN=%s\nPHP_VERSION=%s\n' "$domain" "$PHP_VERSION" > /etc/staging/staging.conf
install -m 644 "$here/remote-control@.service" /etc/systemd/system/remote-control@.service
install -m 755 "$here/rc-reaper.sh" /usr/local/bin/rc-reaper
install -m 644 "$here/rc-reaper.service" "$here/rc-reaper.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now rc-reaper.timer

cat <<TXT

✓ VPS preparado. Lo que queda, a mano:
  1. DNS (DigitalOcean): un registro A  *.$domain  hacia la IP de este VPS.
  2. Como agentes (sudo -iu agentes): claude auth login (cuenta de claude.ai), gh auth login, la identidad de git
     (git config --global user.name/user.email) y el clon del proyecto. Después, sh <kit>/docs/vps/doctor.sh.
  3. Cada repo de desarrollo (clonado en el home de agentes): sudo dev-setup <carpeta>, y su Remote Control:
     docs/modos.md §Un repo de desarrollo en el VPS y §Arranque.
  4. Cada app de staging: sudo staging-newapp <app> --api <org/repo> --web <org/repo>
TXT
