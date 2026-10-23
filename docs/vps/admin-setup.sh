#!/bin/sh
# ─────────────────────────────────────────────────────────────────────────────
# admin-setup.sh — un administrador que no es root, y SSH cerrado a root y a las contraseñas (docs/modos.md §VPS).
#
# ◆ QUÉ HACE, EN DOS FASES (así no puede dejarte fuera)
#   1. sudo sh admin-setup.sh <usuario> [--key <texto>]
#        Crea el usuario (sin contraseña), lo mete en `sudo` con `NOPASSWD` y le copia las claves SSH de root. Con
#        `--key`, sólo las claves cuya línea contiene ese texto (su comentario, por ejemplo `tu@correo.com`), y el
#        archivo del usuario se reescribe con ellas: es lo que conviene cuando root tiene claves de más (una de CI de
#        otro proyecto, por ejemplo), que así no heredan `sudo`. No toca la configuración de SSH. Después, desde otra
#        terminal, se comprueba que entra: ssh <usuario>@<vps> sudo -n true
#   2. sudo sh admin-setup.sh --harden <usuario>
#        Sólo si el usuario existe, está en `sudo` y tiene claves: SSH deja de aceptar a root y las contraseñas
#        (/etc/ssh/sshd_config.d/00-hardening.conf). La sesión abierta no se cierra. Los usuarios `agentes` y `staging`
#        no cambian: `agentes` nunca entra por SSH y `staging` lo hace sólo con la clave de la CI.
#
#   `NOPASSWD`: el usuario no tiene contraseña, así que `sudo` no la pide; la barrera es la clave SSH, la misma que ya
#   daba root. Con una contraseña propia (`sudo passwd <usuario>`) se puede quitar `NOPASSWD` de /etc/sudoers.d/.
#
# ◆ CONTRATO
#   Sale 0 si lo hace, 1 si falla y 2 si se usa mal. POSIX sh.
# ─────────────────────────────────────────────────────────────────────────────
set -eu
export LC_ALL=C
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

ROOT_HOME=${ADMIN_ROOT_HOME:-/root}
SSHD_DROPIN=${ADMIN_SSHD_DROPIN:-/etc/ssh/sshd_config.d/00-hardening.conf}
USAGE='uso: sudo sh admin-setup.sh <usuario> [--key <texto>]  |  sudo sh admin-setup.sh --harden <usuario>'

die()  { printf 'admin-setup: %s\n' "$1" >&2; exit "${2:-1}"; }
step() { printf '◆ %s\n' "$1"; }

harden=0
case "${1:-}" in
    --harden) harden=1; shift ;;
esac
key_filter=''
if [ "$harden" -eq 0 ] && [ $# -eq 3 ] && [ "$2" = --key ]; then
    key_filter=$3
    [ -n "$key_filter" ] || die "$USAGE" 2
    set -- "$1"
fi
[ $# -eq 1 ] || die "$USAGE" 2
user=$1
case "$user" in
    '' | -* | [0-9]* | *[!a-z0-9_-]*) die "nombre de usuario no válido: $user (minúsculas, números, - y _)" 2 ;;
esac
[ "${#user}" -le 31 ] || die 'el nombre del usuario tiene como mucho 31 caracteres' 2
case "$user" in root | agentes | staging) die "$user ya tiene otro papel en este VPS" 2 ;; esac
[ "$(id -u)" -eq 0 ] || die 'hace falta root (sudo)' 2

user_home() { getent passwd "$user" | cut -d: -f6; }

if [ "$harden" -eq 0 ]; then
    [ -s "$ROOT_HOME/.ssh/authorized_keys" ] || die "root no tiene claves en $ROOT_HOME/.ssh/authorized_keys: sin ellas, $user no podría entrar"

    if id "$user" > /dev/null 2>&1; then
        step "el usuario $user ya existe"
    else
        step "usuario $user"
        adduser --disabled-password --gecos '' "$user" > /dev/null
    fi
    usermod -aG sudo "$user"

    step "sudo sin contraseña para $user"
    tmp=$(mktemp)
    printf '%s ALL=(ALL) NOPASSWD:ALL\n' "$user" > "$tmp"
    visudo -cf "$tmp" > /dev/null || { rm -f "$tmp"; die 'el archivo de sudoers no es válido' ; }
    install -m 440 -o root -g root "$tmp" "/etc/sudoers.d/90-$user"
    rm -f "$tmp"

    home=$(user_home)
    install -d -m 700 -o "$user" -g "$user" "$home/.ssh"
    if [ -n "$key_filter" ]; then
        step "claves SSH de root que contienen «$key_filter», para $user"
        grep -F -- "$key_filter" "$ROOT_HOME/.ssh/authorized_keys" > "$home/.ssh/authorized_keys.new" || true
        [ -s "$home/.ssh/authorized_keys.new" ] || { rm -f "$home/.ssh/authorized_keys.new"; die "ninguna clave de root contiene «$key_filter»"; }
        mv "$home/.ssh/authorized_keys.new" "$home/.ssh/authorized_keys"
    else
        step "claves SSH de root para $user"
        touch "$home/.ssh/authorized_keys"
        while IFS= read -r line; do
            [ -n "$line" ] || continue
            grep -qxF "$line" "$home/.ssh/authorized_keys" || printf '%s\n' "$line" >> "$home/.ssh/authorized_keys"
        done < "$ROOT_HOME/.ssh/authorized_keys"
    fi
    chown "$user:$user" "$home/.ssh/authorized_keys"
    chmod 600 "$home/.ssh/authorized_keys"

    printf '\n✓ %s creado. SSH sigue como estaba. Antes de cerrarlo, desde OTRA terminal:\n' "$user"
    printf '    ssh %s@<vps> sudo -n true && echo funciona\n' "$user"
    printf '  y si funciona:  sudo sh admin-setup.sh --harden %s\n' "$user"
    exit 0
fi

# ── fase 2 ──────────────────────────────────────────────────────────────────
id "$user" > /dev/null 2>&1 || die "el usuario $user no existe: primero sudo sh admin-setup.sh $user"
id -nG "$user" | tr ' ' '\n' | grep -qx sudo || die "$user no está en el grupo sudo"
home=$(user_home)
[ -s "$home/.ssh/authorized_keys" ] || die "$user no tiene claves en $home/.ssh/authorized_keys: cerrar SSH te dejaría fuera"
[ -f "/etc/sudoers.d/90-$user" ] || die "falta /etc/sudoers.d/90-$user"

step 'cerrando SSH a root y a las contraseñas'
if [ -e "$SSHD_DROPIN" ]; then cp "$SSHD_DROPIN" "$SSHD_DROPIN.bak"; fi
# 00-: el primer valor que lee sshd gana, y otros archivos de sshd_config.d (cloud-init) pueden pedir lo contrario.
printf 'PermitRootLogin no\nPasswordAuthentication no\nKbdInteractiveAuthentication no\n' > "$SSHD_DROPIN"
if ! sshd -t 2> /dev/null; then
    if [ -e "$SSHD_DROPIN.bak" ]; then mv "$SSHD_DROPIN.bak" "$SSHD_DROPIN"; else rm -f "$SSHD_DROPIN"; fi
    die 'sshd -t rechaza la configuración: no se ha cambiado nada'
fi
rm -f "$SSHD_DROPIN.bak"
systemctl reload ssh

eff=$(sshd -T 2> /dev/null | grep -E '^(permitrootlogin|passwordauthentication|kbdinteractiveauthentication) ' | sort | paste -sd' ')
printf '  sshd -T: %s\n' "$eff"
case "$eff" in
    *'kbdinteractiveauthentication no'*'passwordauthentication no'*'permitrootlogin no'*) ;;
    *) die 'la configuración efectiva no es la esperada: otro archivo de sshd_config.d la pisa (míralo con sshd -T)' ;;
esac
printf '\n✓ SSH cerrado. La sesión abierta sigue; comprueba, desde otra terminal:\n'
printf '    ssh %s@<vps> true     debe entrar\n    ssh root@<vps> true   debe fallar con «Permission denied»\n' "$user"
