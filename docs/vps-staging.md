# Servidor de desarrollo y staging

> Para quien opera el VPS o quiere montar otro igual: por qué está hecho así, cómo encaja cada pieza, qué se hizo en el
> VPS de SysanTech (registro), qué trampas aparecieron y qué falta. Los procedimientos, paso a paso, viven en
> [`docs/modos.md`](modos.md) §VPS; aquí se enlazan, no se repiten. Si algo de aquí contradice a `modos.md`, gana
> `modos.md`.
>
> **Última actualización:** 2026-10-23.

## Contenido

1. [Qué se quería](#1-qué-se-quería)
2. [Decisiones](#2-decisiones)
3. [Arquitectura](#3-arquitectura)
4. [Las piezas del kit](#4-las-piezas-del-kit)
5. [Registro del VPS de SysanTech](#5-registro-del-vps-de-sysantech)
6. [Trampas encontradas](#6-trampas-encontradas)
7. [Pendiente](#7-pendiente)
8. [Operación](#8-operación)

## 1. Qué se quería

Un solo servidor barato que sirva a la vez de dos cosas, sin producción de por medio:

- **Servidor de desarrollo.** Las sesiones de Claude Code corren allí, con la suscripción de claude.ai (Remote Control,
  sin API keys), siguen trabajando aunque se apague el portátil y se manejan desde la app del móvil. Cada fase termina
  en una rama `phase/…` y un PR.
- **Servidor de staging.** Lo que se fusiona en `main` se despliega solo y se puede probar en una URL pública con
  HTTPS.
- **Muchas aplicaciones desde cero con la misma pila** (Laravel + Next.js + PostgreSQL), con los pasos mínimos para
  dar de alta cada una.

## 2. Decisiones

| Tema | Elegido | Descartado y por qué |
|---|---|---|
| Cómo se instala el stack | **Nativo, sin Docker**, compartido por todas las apps (nginx, PHP-FPM, PostgreSQL, Redis, Node) | **Coolify**: panel con privilegios de root sobre Docker, aún en beta y con un historial de fallos críticos de seguridad en 2025-2026; gasta, según mi estimación, 1 a 1,5 GB de los 8 GB. **Docker + script propio**: viable, pero obliga a escribir proxy, certificados y despliegue, y el agente que lo use necesitaría el socket de Docker (equivale a root sobre staging). Nativo es además lo que ya hacía el runbook de producción. |
| Servidores | **Uno solo** para desarrollo y staging, aislados por usuarios | Dos VPS aíslan mejor y evitan que los builds compitan con las sesiones, pero duplican el trabajo; el script de arranque lo haría barato si hiciera falta |
| Proveedor | **Contabo, Cloud VPS 4**: 4 vCPU, 8 GB de RAM, 100 GB SSD, Ubuntu 24.04, unos 5,50 €/mes a 1 mes | Los plazos de 12 y 24 meses ahorran poco (4,68 y 4,40 €) y atan a una máquina que quizá se cambie |
| Dominio | `stg.sysantech.net`, con un registro `A` comodín `*.stg` y **un certificado comodín** de Let's Encrypt (DNS-01 con la API de DigitalOcean) | Un certificado por app: más piezas y límites de emisión |
| Nombres de las apps | `<app>.stg.…` (web) y `<app>-api.stg.…` (API) | `api.<app>.stg.…`: un comodín cubre un solo nivel |
| Acceso al staging | Público | Privado con Tailscale o contraseña: no hacía falta |
| Datos del staging | **Sin semilla**: la persona se registra desde la web | El seeder de `base-api` crea `test@example.com` con la contraseña `password` y el staging es público |
| Quién despliega | **La CI, no los agentes** | Los agentes empujan `phase/*` y abren el PR; no tienen acceso a staging |

## 3. Arquitectura

```
                      Internet
                         │ 80/443 (ufw: sólo SSH, 80 y 443)
                      ┌──┴──┐   *.stg.sysantech.net → certificado comodín (certbot, renovación sola)
                      │nginx│   host desconocido → sin respuesta (444)
                      └──┬──┘
        ┌────────────────┼──────────────────┐
   <app>-api.stg…     <app>.stg…          (otras apps)
        │                │
   PHP-FPM (un pool    Next.js (puerto local   ← unidades de systemd del usuario «staging»
   por app, socket)    4101, 4102…)               web · worker de colas · scheduler
        └──────┬─────────┘
          PostgreSQL 17 + PostGIS · Redis      (sólo en 127.0.0.1; una base y un rol por app)
```

**Usuarios** (`agentes` y `staging` no tienen `sudo`; el administrador entra por SSH con clave, nunca como root):

| Usuario | Para qué | Qué ve |
|---|---|---|
| `agentes` | Sesiones de Claude, clones de desarrollo, tests (`testing`, `base_api`…) | `/home/agentes`; **no** puede leer `/srv/staging` ni conectarse a las bases de las apps |
| `staging` | Corre las apps desplegadas y sus procesos (unidades de systemd *de usuario*, con `linger`) | `/srv/staging/<app>/{api,web}`, sus `.env` con permisos 600 |

nginx (`www-data`) va en el grupo `staging` para llegar a `public/` de cada API; los `.env` siguen siendo 600.

**Dos flujos:**

1. **Desarrollo.** Móvil o claude.ai/code → servidor de Remote Control (un servicio de systemd por carpeta de
   `agentes`, cada sesión en la carpeta del repo) → rama `phase/…` → PR → `verify` firmado con `sh bin/signoff.sh` desde el
   propio VPS → la persona fusiona.
2. **Despliegue.** Push a `main` → workflow `deploy-staging.yml` → SSH a `staging@VPS` con una clave **fijada a una app y
   a una sola orden** (`command="staging-deploy <app>",restrict`) → `git reset --hard origin/main`, dependencias,
   migraciones o `next build`, reinicio. Un despliegue a la vez (`flock`), también entre la API y la web.

## 4. Las piezas del kit

Todas en `docs/vps/`; el procedimiento de cada una, en [`modos.md`](modos.md).

| Pieza | Qué hace |
|---|---|
| `bootstrap.sh` | Una vez por VPS y repetible: herramientas, usuarios, PostgreSQL, certificado comodín, nginx, ufw, fail2ban, swap, y los scripts de abajo. Volver a lanzarlo los actualiza |
| `dev-setup.sh` | Prepara un repo clonado en el home de `agentes`: `.claude/worktrees/` ignorado y, en Laravel, base de desarrollo, `.env`, dependencias, migraciones y `.worktreeinclude` |
| `remote-control@.service` | Un servidor de Remote Control por carpeta, en tmux; `/etc/remote-control/<nombre>.env` fija la carpeta y, si hace falta, el modo (`same-dir` por omisión, o `worktree`) |
| `staging-newapp.sh` | Alta de una app: base de datos, claves de despliegue, clones, `.env`, pool de FPM, nginx, unidades, primer despliegue y clave de CI |
| `staging-deploy.sh` | Despliega una app; lo lanza la CI (clave restringida) o la persona |
| `staging-rmapp.sh` | Quita una app, con su base de datos (con `--yes`) |
| `admin-setup.sh` | Un administrador que no es root, y SSH cerrado a root y a las contraseñas, en dos fases para no dejar fuera a nadie |
| `doctor.sh` | Dice qué falta en el VPS para ejecutar fases |
| `templates/` | nginx, pool de PHP-FPM, unidades de systemd y el workflow `deploy-staging.yml` |

## 5. Registro del VPS de SysanTech

**Datos** (sin secretos: el token de DigitalOcean y las claves privadas no están en ningún archivo del repo):

| | |
|---|---|
| VPS | Contabo Cloud VPS 4, Ubuntu 24.04.5, IP `157.173.103.129` |
| Acceso | `ssh wilcar@157.173.103.129`, sólo con la clave `wilcarjose@gmail.com`; `sudo` sin contraseña. **Root y las contraseñas están cerrados** (`/etc/ssh/sshd_config.d/00-hardening.conf`) |
| Dominio | `stg.sysantech.net`, DNS en DigitalOcean; certificado comodín hasta 2027-01-21 |
| Identidad de los commits del VPS | `Wilcar José Angulo (VPS) <9940614+wilcarjose@users.noreply.github.com>` |
| Clones de desarrollo (`/home/agentes`) | `ai-protocol`, `base`, `base/base-api`, `base/base-web` |
| Remote Control | `remote-control@ai-protocol`, `@base-api`, `@base-web` y `@base` (donde se planifica), todos en `same-dir` (2026-10-28; antes, todos en `worktree` salvo `@base`) |
| Staging | App `base`: `https://base.stg.sysantech.net` y `https://base-api.stg.sysantech.net` |

**Cronología:**

1. **Análisis y decisión** (2026-10-21): Coolify, Docker con script propio y nativo; se elige nativo y un solo VPS.
2. **Kit** (PR #148): `bootstrap.sh`, `staging-newapp`, `staging-deploy`, `staging-rmapp`, plantillas, documentación
   y pruebas. Antes de tocar el VPS se probó entero en un contenedor Ubuntu 24.04 con systemd, contra `base-api` y
   `base-web` reales; la prueba encontró cuatro fallos (ver §6) que se corrigieron.
3. **VPS** (2026-10-23): alta en Contabo, registro DNS comodín, token de DigitalOcean (alcance `domain`), `scp` de
   `docs/vps` y `bootstrap.sh` en dos pasadas (la primera con `--skip-cert`, para avanzar mientras se dejaba el token
   en el servidor; la segunda con `--do-token-file`). Token borrado del disco; certbot guarda una copia para renovar.
   Renovación comprobada con `certbot renew --dry-run`.
4. **Sesiones de `agentes`:** `gh auth login` (código en <https://github.com/login/device>, porque el VPS no tiene
   navegador), `claude auth login` con la cuenta de claude.ai, identidad de git, `doctor.sh` en verde.
5. **Clones de desarrollo** en `/home/agentes`, con la estructura de la carpeta de proyecto.
6. **Remote Control como servicio** (PR #164): la unidad pasó a tomar carpeta y modo por servicio. Arranque a mano una
   vez por carpeta (la confianza del directorio es interactiva), luego `systemctl enable --now`. Probado desde la app
   del móvil: el entorno aparece, el worktree se crea y `composer install` funciona.
7. **Primera app de staging** (`base`): claves de despliegue de solo lectura en `base-api` y `base-web`,
   `staging-newapp base --api … --web …` (sin `--seed`). Comprobado desde fuera: HTTPS con certificado válido, `/up`
   200, login con credenciales falsas `422 INVALID_CREDENTIALS` (la API llega a su base de datos), `/.env` 403.
8. **Despliegue automático:** secret `STAGING_SSH_KEY` y variables `STAGING_HOST` y `STAGING_HOST_KEY` en los dos
   repos; PR con `deploy-staging.yml` en `base-api` (#57) y `base-web` (#124), con `verify` firmado desde el VPS. El
   primer despliegue automático se prueba al fusionarlos.
9. **`dev-setup`** (PR #165): automatiza lo que costó dos rojos en la firma (ver §6). Los dos PR de despliegue se
   fusionaron y el primer despliegue automático salió bien en los dos repos.
10. **Administrador que no es root** (`admin-setup.sh`): `wilcar` con `sudo`, creado en dos fases. Root tenía 5 claves
    y se conservó sólo `wilcarjose@gmail.com`: entre ellas estaba la clave de CI de Kiniela, que habría heredado `sudo`.
    Comprobado con conexiones nuevas antes y después de cerrar SSH: `wilcar` entra, `root` recibe
    `Permission denied (publickey)`, SSH ya no ofrece contraseñas y la clave de CI del staging sigue entrando como
    `staging` y rechaza cualquier orden que no sea `staging-deploy`.

## 6. Trampas encontradas

| Qué pasó | Causa | Arreglo |
|---|---|---|
| PHP-FPM no arrancaba tras `bootstrap.sh` | Sin ningún pool no arranca, y se había quitado el pool `www` | El bootstrap lo deja parado hasta que `staging-newapp` crea el primero; `staging-rmapp` hace lo mismo con el último |
| La API daba «File not found» tras nginx | `www-data` no podía recorrer `/srv/staging` (750) | `www-data` va en el grupo `staging` |
| La web daba 500 detrás de nginx | `next start -H 127.0.0.1` falla en Next.js 16 cuando llega `X-Forwarded-Proto: https` | Sin `-H`; los puertos locales los protege ufw |
| `npm ci` fallaba en `base-api` | No trae `package-lock.json` | `staging-deploy` usa `npm install` si no hay lockfile |
| `db:seed` fallaba con `--no-dev` | Faker es una dependencia de desarrollo | `--dev-deps` en `staging-newapp` |
| El token de DigitalOcean «no tenía DNS» | En DigitalOcean el permiso se llama `domain` | Alcance `domain`: `create`, `read`, `delete` |
| `gh auth login` no abre el navegador | El VPS no tiene | Abrir <https://github.com/login/device> en el propio navegador y escribir el código de la terminal |
| `doctor.sh` fallaba a mano con «no me conecto» | El rol de la base de tests es `agentes`, no `postgres`; sólo la unidad de systemd lo inyecta | `DB_USERNAME=agentes DB_PASSWORD=agentes` delante |
| El gate «contrato» fallaba en el `verify` del VPS | Sin `.env`, Laravel usa SQLite y no existe: `scramble:export` lee el esquema con la conexión de `.env` | `dev-setup`: base de desarrollo, `.env`, migraciones y `.worktreeinclude` |
| El `build` de la web fallaba en la firma | `npm` se saltó el binario opcional de SWC (descarga fallida) sin avisar | `rm -rf node_modules && npm ci` |
| Todo SSH dejó de responder justo después de cerrar root | Probar `ssh root@…` con varias claves en el agente: cada clave rechazada cuenta como un fallo y a los pocos **fail2ban baneó mi IP 10 minutos** (confirmado en `/var/log/fail2ban.log`: Ban a las 00:55:01, Unban a las 01:05:01) | Probar con una sola clave: `ssh -o IdentitiesOnly=yes -i ~/.ssh/<clave> root@<vps> true`; o desde el propio VPS, que fail2ban ignora |
| Root tenía claves de más | Una de CI de Kiniela y otras de trabajo; copiarlas todas al administrador les daba `sudo` | `admin-setup.sh <usuario> --key <comentario>` copia sólo las que coinciden |
| Los E2E de `base-web` fallaban en el VPS, también sobre `main` | `staging-newapp` repartía puertos desde el 3001, el mismo del servidor `broken-api` del E2E, que reutilizó el staging | Los puertos de staging empiezan en el **4101** (`STAGING_PORT_BASE`); la app `base` se migró cambiando `PORT=` y repitiendo `staging-newapp` |
| `gh pr edit --body-file` fallaba («Projects (classic) is being deprecated») | El VPS tenía `gh 2.45`, el del repositorio de Ubuntu | `bootstrap.sh` instala `gh` del repositorio oficial de GitHub (2.103 al migrar) |
| `nc` daba abiertos el 5432 y el 6379 | Falso positivo: la red local aceptaba cualquier puerto (también el 9999) | Comprobar en el servidor: `ss -ltnp` (todo en `127.0.0.1`) y `ufw status` |

## 7. Pendiente

| | |
|---|---|
| Backup de Contabo (Auto Backup, 1,65 €/mes) y un snapshot | Sin backups ahora mismo |
| Token de GitHub de alcance limitado | El login del navegador deja en el VPS un token con `repo` sobre todos los repos |
| Mover el portal al VPS | Estaba bloqueado por el VPS |
| Playwright y navegadores | Una fase que ejecute E2E en local podría necesitar Chromium y sus librerías, que el bootstrap no instala; sin comprobar |

## 8. Operación

```bash
# Estado de los servidores de Remote Control (root); su terminal, como agentes: tmux -L <nombre> attach
systemctl status remote-control@base-api
sudo -iu agentes tmux -L base-api attach          # Ctrl+b d para salir

# Logs y reinicio de una app de staging (como root; son unidades de systemd del usuario staging).
# systemctl --user necesita XDG_RUNTIME_DIR; journalctl no.
sudo -iu staging journalctl --user -u staging-<app>-web -f
sudo -u staging env XDG_RUNTIME_DIR=/run/user/$(id -u staging) systemctl --user restart staging-<app>-web

# Desplegar a mano, con el mismo script que la CI
sudo -u staging staging-deploy <app> [api|web|all]

# Certificado: se renueva solo
certbot renew --dry-run

# Actualizar los scripts del VPS tras un cambio en el kit (git pull del kit y volver a lanzar)
sudo sh ai-protocol/docs/vps/bootstrap.sh --domain stg.sysantech.net

# Qué commits salen del VPS
git log --author='(VPS)'
```
