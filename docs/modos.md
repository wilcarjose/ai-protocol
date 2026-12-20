# Modos de ejecución

> Para quien prepara un proyecto que usa el kit: dónde puede correr la sesión que ejecuta una fase y qué hace falta
> en cada sitio. Por defecto, en un VPS propio que se maneja desde el teléfono; la nube queda de respaldo y el local,
> como opción. Lo que no cambia nunca es cómo termina la fase.

## La regla: toda fase termina igual

Corra donde corra, una fase acaba en el mismo sitio (`.claude/skills/phase/cierre.md §Entrega`):

1. `bash bin/verify.sh` completo en verde y `/review` sin bloqueantes, en la propia sesión.
2. Las fricciones del protocolo, enviadas al kit, y el commit de cierre; después, un solo push de su rama, `phase/<NN-slug>/<FF>`. Nunca a `main` ni forzado.
3. `sh bin/signoff.sh`: `bin/verify.sh` completo sobre lo empujado, publicado como el check `verify` de ese commit.
   Si no puede publicarlo (sin `gh` o el proxy de la nube), lanza `.github/workflows/verify.yml` sobre la rama, que
   deja el mismo check.
4. Un PR con la plantilla `.github/pull_request_template.md`, contra `epic/<NN-slug>` si la épica declara rama base o
   contra `main` si no. En borrador si la fase cerró `BLOQUEADA` o `VERIFICACION_ROJA`.
5. La CI del PR sólo corre lo que no corre en local (los E2E de un workflow del proyecto, si los hay).
   `.github/workflows/verify.yml` corre cada lunes sobre `main` en un runner limpio: lo que sólo pasa fuera de la
   máquina que firma sale ahí. Repetir el verify en cada push gastaba la mayor parte de los minutos de Actions.
6. La persona revisa y fusiona. La fase nunca fusiona su PR.

La prueba a mano de una épica cerrada (`/test-epic <NN-slug>`) también termina en su PR, en una rama
`phase/<NN-slug>/test-<fecha>`.

### Proteger `main` en GitHub

`.claude/settings.json` sólo deja empujar ramas `phase/*` y bloquea el push a `main`, el forzado y el borrado de
ramas. Pero una regla de permisos de Claude Code cubre la orden tal como la escribe el agente, no cualquier forma
de lanzarla, y en la nube el proxy de GitHub no limita a qué rama se empuja. La barrera de verdad está en GitHub:
un *ruleset* sobre `main` (y sobre `epic/*`, si se usan) que exija PR, exija el check `verify` en verde y bloquee
el push forzado y el borrado.

El check `verify` lo publica `bin/signoff.sh` como un *commit status*, no un job de Actions: en el ruleset, el
check va **sin origen fijo** («any source»). Atado a GitHub Actions, el status no cuenta y ningún PR se puede
fusionar. Un status lo puede publicar cualquiera con permiso de escritura: la firma es de fiar porque el agente sólo
puede publicarlo a través del script, que antes corre el verify (`.claude/settings.json` deniega `gh api` sobre
`statuses`), y porque el verify semanal sobre `main` lo contrasta.

## VPS

El modo por defecto. Un servidor propio con Claude Code en modo servidor de Remote Control (`claude remote-control --spawn same-dir`).
Desde la app de Claude abres una sesión en el VPS: corre allí, en la carpeta del repo como en local, y sigue trabajando
aunque cierres la app. El visto bueno del Paso A, los STOP & ASK y la pregunta del cierre llegan como avisos al
teléfono. Las órdenes son de Ubuntu 24.04; en otra distribución cambian los paquetes, no los pasos.

### Preparación

Una vez por VPS. Cuando haya que dar una orden como root, va con `sudo`; el resto, como el usuario de los agentes
(`sudo -iu agentes`).

**Con el script, lo normal.** [`docs/vps/bootstrap.sh`](vps/bootstrap.sh) hace los pasos 1 a 3 de abajo y deja listo el
staging de este mismo VPS (§Staging en el mismo VPS). Se lanza desde una copia del kit y se puede repetir: lo que ya
está no se toca, y volver a lanzarlo actualiza los scripts de staging.

```bash
# el token, en un archivo y sin que quede en el historial ni en la lista de procesos
umask 077; read -rs -p 'Token DO: ' T; printf '%s' "$T" > ~/do-token; unset T; echo
sudo sh ~/ai-protocol/docs/vps/bootstrap.sh --domain stg.ejemplo.com --email yo@ejemplo.com --do-token-file ~/do-token
shred -u ~/do-token        # certbot guarda su propia copia, para renovar
```

Antes, un registro DNS `A` de `*.stg.ejemplo.com` hacia la IP del VPS. El token es de DigitalOcean, con alcances
personalizados (*Custom scopes*) y el permiso **`domain`** (`create`, `read` y `delete`; ahí no hay ninguno llamado
«DNS»): sólo lo usa Let's Encrypt para validar el certificado comodín. `DO_TOKEN=<token>` delante del `sh` también
vale, pero el token queda en el historial. Sin staging o sin dominio, sigue los pasos de abajo a mano. Quedan los
pasos 4 y 5, que piden tu cuenta.

Lo que hace el script, por si prefieres hacerlo a mano:

1. **Un usuario propio para los agentes**, sin `sudo`: `sudo adduser agentes`.
2. **Las herramientas, sin Docker:** git, tmux, gh, PHP 8.4 con Composer, Node 22, PostgreSQL 17 con PostGIS y
   gitleaks. PostgreSQL 17 es la versión de la CI del stack de Laravel (`postgis/postgis:17-3.5`); Ubuntu 24.04 trae
   la 16, así que se instala desde el repositorio oficial de PostgreSQL.

   ```bash
   sudo apt-get update && sudo apt-get install -y git tmux gh unzip postgresql-common software-properties-common
   sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y && sudo apt-get install -y postgresql-17-postgis-3
   sudo add-apt-repository -y ppa:ondrej/php
   sudo apt-get install -y php8.4-cli php8.4-mbstring php8.4-xml php8.4-curl php8.4-zip php8.4-intl php8.4-bcmath \
       php8.4-pgsql php8.4-sqlite3
   curl -fsSL https://getcomposer.org/installer | sudo php -- --install-dir=/usr/local/bin --filename=composer
   curl -fsSL https://deb.nodesource.com/setup_22.x | sudo bash - && sudo apt-get install -y nodejs
   curl -sSfL https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz \
       | sudo tar xz -C /usr/local/bin gitleaks
   ```

3. **La base de datos de los tests**, con un rol que no es superusuario y que sólo es dueño de ella
   (§Aislamiento con staging). PostGIS se crea una vez como `postgres`, porque el rol no puede crearlo; después, la
   migración que lo pide (`CREATE EXTENSION IF NOT EXISTS postgis`) lo encuentra y sigue.

   ```bash
   sudo -u postgres psql -c "CREATE ROLE agentes LOGIN PASSWORD 'agentes'"
   sudo -u postgres createdb -O agentes testing
   sudo -u postgres psql -d testing -c 'CREATE EXTENSION postgis'
   ```

   `.env.testing` dice `postgres`; la unidad de systemd pone `DB_USERNAME` y `DB_PASSWORD`, que ganan a ese archivo.
   Con más de un proyecto Laravel en el VPS, una base por proyecto y su `DB_DATABASE` en la unidad.
4. **Las sesiones**, como `agentes`:
   - `curl -fsSL https://claude.ai/install.sh | bash` y `claude auth login` con la cuenta de claude.ai. Remote
     Control no acepta API keys: nada de `ANTHROPIC_API_KEY` en el entorno.
   - `gh auth login`, con una cuenta que pueda empujar ramas y abrir PRs en el repo.
   - La identidad de git: `git config --global user.name "…"` y `git config --global user.email "…"`.
   - El repo, en su home: `git clone <url> ~/mi-proyecto`.
5. **Comprueba**, como `agentes`, con una copia de este kit: `sh ai-protocol/docs/vps/doctor.sh`, y con
   `--env <ruta>` si hay staging. Repite hasta que no falte nada. Con `DB_USERNAME=agentes DB_PASSWORD=agentes`
   delante si lo lanzas a mano: el rol de la base de los tests es `agentes`, no `postgres`, y esas variables sólo
   las inyecta la unidad de systemd.

### Un administrador que no es root

Un VPS recién creado se entra como root, y SSH acepta contraseñas: en el log de un VPS de pocos días ya aparecen
intentos contra `root` y `ubuntu`. [`docs/vps/admin-setup.sh`](vps/admin-setup.sh) lo cierra en dos fases, para que no
pueda dejarte fuera. Un administrador sin contraseña y con `sudo` sin contraseña (`NOPASSWD`) no es menos seguro que
root con clave: la barrera sigue siendo la clave SSH. La diferencia es que root deja de poder entrar, y que la
contraseña ya no vale para nada.

```bash
# 1. como root: crea el usuario con las claves de root que contengan ese texto (su comentario)
sudo sh docs/vps/admin-setup.sh wilcar --key tu@correo.com
# 2. desde OTRA terminal: tiene que entrar y poder usar sudo
ssh wilcar@<vps> sudo -n true && echo funciona
# 3. sólo entonces: SSH deja de aceptar a root y las contraseñas
ssh wilcar@<vps> sudo sh /root/vps/admin-setup.sh --harden wilcar
```

Sin `--key`, el usuario recibe todas las claves de root, también las que no deberían tener `sudo` (una de CI de otro
proyecto, por ejemplo). La fase 2 se niega si el usuario no existe, no está en `sudo` o no tiene claves. Los usuarios
`agentes` y `staging` no cambian: `agentes` nunca entra por SSH y `staging` lo hace sólo con la clave de la CI.

**Cuidado al probar que root ya no entra:** con varias claves en el agente de SSH, un solo `ssh root@<vps>` las ofrece
todas, cada una cuenta como un fallo, y a los 5 fallos **fail2ban banea tu IP durante 10 minutos** (todo SSH se
queda sin respuesta). Pruébalo con una sola clave: `ssh -o IdentitiesOnly=yes -i ~/.ssh/<clave> root@<vps> true`.

### Un repo de desarrollo en el VPS

Un repo en el que `agentes` ejecuta fases se clona en su home, con HTTPS (las credenciales de `gh`), y se prepara una
vez con `dev-setup`. Una carpeta de proyecto con repos dentro se clona como es en local:

```bash
# como agentes
git clone https://github.com/<org>/base.git ~/base
git clone https://github.com/<org>/base-api.git ~/base/base-api
git clone https://github.com/<org>/base-web.git ~/base/base-web
# como administrador
sudo dev-setup ~/base/base-api ~/base/base-web
```

**La identidad de los commits.** Para reconocer lo que sale del VPS, `agentes` firma con un nombre que lo dice y con el
correo `noreply` de GitHub, que sigue atribuyéndolo a tu cuenta y no publica tu correo:
`git config --global user.name "Tu Nombre (VPS)"` y `git config --global user.email "<id>+<usuario>@users.noreply.github.com"`.
Se filtran con `git log --author='(VPS)'`. Lo que escribe Claude lleva además su `Co-Authored-By`.

**Lo que hace `dev-setup`**, repetible y sobre cada carpeta que se le pase (`docs/vps/dev-setup.sh` dice los detalles):

- En todo repo: ignora `.claude/worktrees/` en `.git/info/exclude` (el del clon, sin tocar el repo), por si un servidor
  se lanza en modo `worktree`.
- En un repo de Laravel, además: una **base de desarrollo propia** (dueña `agentes`, con PostGIS) distinta de `testing`, el
  `.env` apuntando a ella, `composer install`, la `APP_KEY`, las migraciones y un `.worktreeinclude` con `.env` (sólo
  lo usa el modo `worktree`).

**Por qué hace falta eso en Laravel.** El gate «contrato» de `bin/verify.sh` (`scramble:export`) lee el esquema de los
modelos con la conexión de `.env`: sin `.env`, Laravel usa SQLite, que no existe, y el gate falla («Database file at
path … does not exist»). En la CI de la API esa base es una distinta de la de los tests, creada y migrada; aquí es
`dev-setup` quien la prepara. Las fases de un proyecto comparten esa base, igual que `testing`: una fase a la vez.

Las sesiones trabajan en el clon de `dev-setup`, así que encuentran su `.env`, `vendor/` y `node_modules/`. Sólo si el
`composer.lock` o el `package-lock.json` cambió con lo fusionado hace falta `composer install` o `npm ci` antes de la
fase (`/phase; antes, composer install`).

### Arranque

La primera vez, a mano, para aceptar la confianza en el directorio y la confirmación de Remote Control:

```bash
cd ~/mi-proyecto && claude remote-control --spawn same-dir    # «y» a las dos preguntas; después, Ctrl+C
```

Después, como servicio de systemd: [`docs/vps/remote-control@.service`](vps/remote-control@.service) lo lanza dentro
de tmux, porque el servidor necesita un terminal, y lo reinicia si se cierra. Las órdenes están en su cabecera. Sin
systemd, vale `tmux new -s mi-proyecto 'claude remote-control --spawn same-dir'`, pero tendrás que relanzarlo tú si
el VPS se reinicia.

**Una carpeta de proyecto con repos dentro** (`~/base/base-api`, `~/base/base-web`) tiene un servicio por carpeta donde
se ejecutan fases, más uno para la propia carpeta de proyecto, donde se planifica. Cada servicio declara su carpeta en
`/etc/remote-control/<nombre>.env` (el nombre del servicio es libre: sin ese archivo, es `/home/agentes/<nombre>` y
`same-dir`):

```bash
printf 'DIR=/home/agentes/base/base-api\n' | sudo tee /etc/remote-control/base-api.env
printf 'DIR=/home/agentes/base\n'          | sudo tee /etc/remote-control/base.env
sudo systemctl enable --now remote-control@base-api remote-control@base
```

El arranque a mano de arriba, una vez por carpeta.

**Las sesiones terminadas.** Cada sesión abierta desde claude.ai deja un proceso (~150 MB) que no termina al dejar de
usarse. `bootstrap.sh` instala `rc-reaper.timer` (cada 10 minutos, `docs/vps/rc-reaper.sh`), que cierra la sesión que
lanzó `/end-session` (lo hace `/sync-main` al terminar) en cuanto su turno acaba, y una sin marca tras 72 h de
inactividad (24 h si queda menos de 1 GB de RAM). Nunca cierra una con procesos hijos. `sh rc-reaper.sh --dry-run`
lista lo que cerraría; `doctor.sh` avisa si el timer no corre.

**El modo `worktree`** (`SPAWN=worktree` en ese archivo) da a cada sesión su propio worktree de git en
`.claude/worktrees/<nombre>`, para tener varias a la vez en la misma carpeta. Cada worktree es un checkout nuevo, sin
dependencias (y sin `.env`, salvo por el `.worktreeinclude`), y en la carpeta de proyecto no lleva dentro los repos
que su `.gitignore` ignora. Por eso no es el modo por omisión.

**Los avisos push:** en el teléfono, la app de Claude con la misma cuenta, con permiso para notificar. En el VPS,
`claude`, `/config` y activa **Push when actions required** (permisos y preguntas, como el visto bueno del Paso A) y
**Push when Claude decides**.

### El día a día desde el teléfono

1. En la app de Claude, *Code*: el servidor del VPS sale con un icono de ordenador y un punto verde. Abre una sesión
   nueva en él. Trabaja en la carpeta del repo, en la rama que haya sacada.
2. Escribe `/phase`: trae el remoto y crea la rama de la fase desde `origin/main`, con el árbol limpio. Si lo
   fusionado cambió las dependencias, `/phase; antes, composer install` (o `npm ci`).
3. Responde el Paso A y los STOP & ASK cuando llegue el aviso.
4. Al cierre, la fase te pregunta qué mejorarías del protocolo, empuja su rama y abre el PR. Revísalo y fusiónalo
   desde GitHub.
5. La fase siguiente, en otra sesión nueva: una sesión por fase.

Tres reglas:

- **Una sesión a la vez por carpeta.** Todas comparten el árbol y la rama sacada: si dos trabajan a la vez, una cambia
  de rama o pisa archivos bajo la otra. Antes de abrir otra, la anterior ha cerrado (o archívala).
- **Una fase a la vez por proyecto:** todas comparten la base `testing`.
- **El árbol, limpio entre sesiones.** Una fase deja su rama empujada y sin cambios sueltos. Si una sesión se cortó a
  medias, `/close` la rescata antes de empezar otra; `/sync-main` vuelve a `main` al día tras el merge.

### Aislamiento con staging

Si el mismo VPS sirve staging (sin Docker, como producción), los agentes no deben poder tocarlo:

- **Usuarios distintos.** Staging corre con su propio usuario, `staging`; `agentes` no está en su grupo ni tiene
  `sudo`. `bootstrap.sh` los crea así.
- **El `.env` de staging, ilegible para los agentes:** del usuario de staging y con `chmod 600`.
  `doctor.sh --env /srv/staging/<app>/api/.env` lo comprueba. Las reglas `deny` de `.claude/settings.json` frenan al
  agente, pero la barrera de verdad son los permisos del sistema.
- **La base de datos de staging, con su propio rol.** El de los agentes no es superusuario y sólo es dueño de
  `testing`; si lo fuera, llegaría a la de staging (`doctor.sh` lo avisa). `staging-newapp` además quita el `CONNECT`
  de `PUBLIC` en la base de cada app.
- **Ningún secreto de producción en el VPS**: ni sus claves, ni sus copias de seguridad, ni su `.env`. Staging usa
  datos ficticios y las credenciales de prueba de cada servicio externo.
- **Los agentes no despliegan.** Empujan su rama `phase/*` y abren el PR; lo que llega a `main` lo despliega la CI.

### Staging en el mismo VPS

Cada app (una API de Laravel, una web de Next.js, o las dos) se sirve desde este mismo VPS, sin Docker. Todas
comparten nginx, PHP-FPM 8.4, PostgreSQL 17 y Redis; cada una tiene su base de datos, su `.env`, su pool de PHP-FPM y
sus procesos. Dar de alta una es una orden, y lo que se fusiona en `main` se despliega solo.

```
<app>.stg.ejemplo.com         la web  (nginx → Next.js en un puerto local que asigna staging-newapp)
<app>-api.stg.ejemplo.com     la API  (nginx → PHP-FPM; worker de colas y scheduler como servicios)
/srv/staging/<app>/{api,web}  los clones; el .env de la API, y el .env.production.local de la web, con permisos 600
```

Los nombres son `<app>.<dominio>` y `<app>-api.<dominio>`, y no `api.<app>.<dominio>`, porque un certificado comodín
cubre un solo nivel. Es un certificado, `*.<dominio>`, que renueva `certbot` solo y recarga nginx.

**Dar de alta una app**, como administrador:

```bash
sudo staging-newapp mi-proyecto --api org/mi-proyecto-api --web org/mi-proyecto-web [--seed [--dev-deps]] [--no-worker] [--branch main]
```

Hace, y es repetible si se corta: la base de datos con PostGIS y su contraseña, una clave de despliegue de GitHub por
repo, los clones, los `.env` (partiendo del `.env.example` de la API; la web recibe `API_URL`, `SITE_URL` y
`CLIENT_IP_HEADER=x-real-ip`), el pool de PHP-FPM, los servidores de nginx, las unidades de systemd, el primer
despliegue y la clave de la CI. Si GitHub aún no tiene la clave de despliegue de un repo, la orden sale con código 3 y
dice cuál es y cómo añadirla (sólo lectura); se vuelve a lanzar y sigue. `--seed` corre `php artisan db:seed` tras el
primer despliegue; si las semillas usan factories, hace falta también `--dev-deps`, porque Faker es una dependencia
de desarrollo y por omisión se instala `composer install --no-dev`. Las opciones sólo cuentan al dar de alta la app.

**El despliegue.** Cada repo lleva el workflow [`docs/vps/templates/deploy-staging.yml`](vps/templates/deploy-staging.yml)
(`STAGING_SCOPE: api` o `web`): en cada push a `main`, entra por SSH como `staging` y corre `staging-deploy`. La clave
de la CI sólo puede lanzar esa orden, con la app fijada (`command=` en `authorized_keys`); `staging-newapp` imprime
las órdenes `gh` que dejan la clave y el host en el repo. `staging-deploy <app> [api|web|all]` también se puede lanzar
a mano, como `staging`. Hace `git fetch` y `reset --hard` a `origin/<rama>`, `composer install` y `migrate --force` (la
API) o `npm ci` y `next build` (la web), y reinicia los procesos. Un despliegue a la vez: los demás esperan, porque un
build de Next.js necesita la memoria del VPS.

**El día a día:**

- Los logs de los procesos: `sudo -iu staging journalctl --user -u staging-<app>-web -f` (o `-worker`, `-scheduler`).
  Los de la API, en `/srv/staging/<app>/api/storage/logs/`; los de nginx, en `/var/log/nginx/`.
- Quitar una app: `sudo staging-rmapp <app>` dice qué borraría; con `--yes` lo borra, base de datos incluida. En GitHub
  quedan la clave de despliegue y los secrets del repo.
- Actualizar los scripts: `git pull` del kit y `sudo sh docs/vps/bootstrap.sh …` otra vez.

**Los puertos de Next.js.** Cada web escucha en un puerto local (4101, 4102…) en todas las interfaces, no sólo en
`127.0.0.1`: con `next start -H 127.0.0.1` Next.js 16 falla (500) cuando nginx le manda `X-Forwarded-Proto: https`. Los
protege ufw, que sólo deja pasar SSH, 80 y 443; no abras otros puertos. Empiezan en el **4101** (`STAGING_PORT_BASE`) y no
en el 3001: el 3000 a 3999 es del desarrollo (el servidor de Next.js y los E2E de `base-web`, en el 3001 y el 3101), y un
E2E que encuentra ocupado su puerto reutiliza el staging que escucha ahí. Para mover una app ya creada a otro puerto,
cambia `PORT=` en `/etc/staging/apps/<app>.conf` y repite el mismo `staging-newapp <app> --api … --web …`: vuelve a
escribir el servidor de nginx y la unidad, y la despliega.

**Lo que no hay:** previews por PR (un solo staging por app, el de `main`), rollback automático (se vuelve atrás con un
`revert` y otro despliegue) ni aislamiento entre apps de staging (todas corren como `staging`; la barrera es la de los
agentes con staging, arriba). Un cambio de versión de PHP, de PostgreSQL o de Node afecta a todas.

## Nube

El respaldo. Claude Code en la nube: [claude.ai/code](https://claude.ai/code), la pestaña *Code* de la app de Claude o
`claude --cloud "…"` desde la terminal. Cada sesión es una VM nueva de Ubuntu 24.04 con el repo clonado, que sigue
trabajando aunque cierres el portátil; el visto bueno del Paso A se da desde cualquier dispositivo. Sirve cuando el
VPS no está disponible o todavía no se ha preparado.

**Una vez por cuenta:**

1. Conecta GitHub con la GitHub App de Claude o con `/web-setup` desde la terminal.
2. Crea un entorno de nube con acceso de red **Trusted** (la lista por defecto ya incluye Packagist, npm, Docker Hub,
   los repositorios de Ubuntu y `proxy.golang.org`) y pega en «Setup script» el script de abajo.

**Lo que trae la imagen:** PHP 8.3 con Composer, Node 20–22, PostgreSQL 16, Docker con Compose, `git` y `gh`. `gh`
funciona sin token propio: el proxy de GitHub pone las credenciales.

**Lo que añade el script:** PostGIS con la base de datos de los tests, gitleaks y, si el proyecto lo pide, PHP 8.4. Corre como root antes de que
arranque Claude Code; si termina en unos cinco minutos, la VM se guarda en caché y las sesiones siguientes no lo
repiten (se reconstruye al cambiar el script, la red, o cada siete días). Tiene que salir con 0: lo que no es
imprescindible lleva `|| true`.

```bash
#!/bin/bash
# ai-protocol: preparación del entorno de nube (Ubuntu 24.04, como root).
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq || true

# PostGIS para el PostgreSQL 16 que trae la imagen, y la base de datos de los tests con los datos de la semilla
# .env.testing del stack de Laravel (testing, usuario y contraseña postgres). Queda en el disco, que sí se guarda.
apt-get install -y -qq postgresql-16-postgis-3 > /dev/null || true
{ service postgresql start > /dev/null \
  && su postgres -c "psql -qc \"ALTER USER postgres PASSWORD 'postgres'\"" \
  && { su postgres -c 'createdb testing' 2> /dev/null || true; }; } || true

# gitleaks, para el gate «secretos» de bin/verify.sh. Con go install, porque las releases de GitHub de un repo que
# no está en la sesión responden 403; GOTOOLCHAIN=auto baja el Go que pide gitleaks si el de la imagen es anterior.
GOTOOLCHAIN=auto GOBIN=/usr/local/bin go install github.com/zricethezav/gitleaks/v8@v8.30.1 || true

# PHP 8.4, si el proyecto lo pide (la imagen trae 8.3). Necesita ppa.launchpadcontent.net y api.launchpad.net en
# los dominios permitidos del entorno: acceso «Custom», con la lista por defecto incluida.
if ! php -v 2>/dev/null | grep -q '^PHP 8\.4'; then
    { add-apt-repository -y ppa:ondrej/php > /dev/null 2>&1 \
      && apt-get update -qq \
      && apt-get install -y -qq php8.4-cli php8.4-mbstring php8.4-xml php8.4-curl php8.4-zip php8.4-intl \
           php8.4-bcmath php8.4-pgsql php8.4-sqlite3 > /dev/null \
      && update-alternatives --set php /usr/bin/php8.4; } \
    || echo 'aviso: no se instaló PHP 8.4; usa la Docker Compose del proyecto o permite el PPA' >&2
fi
exit 0
```

**Lo que no guarda la caché:** los servicios en marcha y las dependencias del proyecto. Al empezar cada sesión
hacen falta `service postgresql start` y `composer install` o `npm ci`: pídelo en el mensaje que lanza la fase
(«/phase; antes, arranca PostgreSQL e instala dependencias»). También vale un hook `SessionStart` que sólo actúe
si `CLAUDE_CODE_REMOTE` es `true`, pero vive en `.claude/settings.json`, que es del kit: añadirlo es un commit
`chore(protocol): …` que `install.sh --upgrade` enseñará después como conflicto.

**Lanzar una fase:** abre una sesión sobre el repo, en la rama base (`main` o `epic/<NN-slug>`), y escribe
`/phase`. La skill crea o retoma `phase/<NN-slug>/<FF>` en su Paso 0, se para en el Paso A a esperar tu visto bueno
y, al cerrar, empuja la rama y abre el PR.

## Local

La sesión corre en tu máquina, con tus herramientas: `git`, `gh` con `gh auth login`, gitleaks y lo del stack (PHP
con Composer o Node). Termina igual que en el VPS: push de la rama de la fase y PR.

- **Con Docker Compose.** Pon el servicio de PHP en `VERIFY_SERVICE`, en `.ai/project/verify.conf`: desde el host,
  `bin/verify.sh` se relanza dentro del contenedor. Ese contenedor ve el repo entero, `.git` incluido, y necesita
  `git` y `gitleaks`; en una imagen Alpine, por ejemplo, `apk add git` y
  `COPY --from=zricethezav/gitleaks:v8.30.1 /usr/bin/gitleaks /usr/local/bin/gitleaks`. La base de datos de los
  tests (PostgreSQL con PostGIS) va como otro servicio de la misma Compose. En el VPS, `VERIFY_SERVICE` se queda
  vacío.
- **Con Remote Control.** Una sesión local que se sigue y se dirige desde el móvil o desde claude.ai:
  `claude --remote-control`, o `/remote-control` dentro de una sesión abierta. Sirve para dar el visto bueno del
  Paso A o responder un STOP & ASK lejos del ordenador. La sesión sigue en tu máquina: si la apagas, se para.

## Qué elegir

| | VPS | Nube | Local con Docker Compose | Local con Remote Control |
|---|---|---|---|---|
| Dónde corre | Tu servidor, en la carpeta del repo | VM de Anthropic, nueva en cada sesión | Tu máquina y tus contenedores | Tu máquina |
| Sigue si apagas el ordenador | Sí | Sí | No | No |
| Entorno | El del VPS, sin Docker, como staging | Imagen común + script de preparación | El de la Compose del proyecto | El de tu máquina |
| Credenciales de GitHub | Las de `agentes` en el VPS (`gh auth login`) | El proxy; nunca entran en la VM | Las tuyas | Las tuyas |
| Se maneja desde | La app de Claude | La app o claude.ai | El ordenador | El ordenador, la app o claude.ai |
| Final | Rama `phase/…`, PR, CI | Igual | Igual | Igual |

El VPS es el modo por defecto: está siempre encendido, su entorno es el mismo para todas las fases y se parece al de
staging, y lo manejas desde el teléfono. La nube es el respaldo cuando el VPS no está disponible. El local conviene
para depurar a mano con el agente al lado.

### Elección de modelo en Google Antigravity (Google AI Pro)

Según mediciones reales con el kit en Antigravity (pool nativo de Gemini ~90 M tokens/ventana frente a cuota separada de terceros para Claude ~7.5 M tokens/ventana):

- `/run-epic` de correcciones o fases bien acotadas → `Gemini 4 Hydrogen (Medium)`.
- `/run-epic` estructural o complejo → `Gemini 4 Neon (Medium)` (o `Orchestrator`), pasando `Model: "flash"` en `phase-runner` para fases ligeras.
- `/plan-epic` y `/review-epic` → `Gemini 4 Neon (Medium)` o `Claude Sonnet 5.5` (sesión única de ~4–6 M tokens con ~96 % de caché, sin pausas > 5 min por subagentes).
- **Evitar `/run-epic` completo sobre Claude en Google AI Pro:** la cuota de terceros es reducida (~7.5 M tokens por ventana de 5 h), `phase-runner` hereda el modelo del orquestador y las esperas > 5 min de cada fase vencen el TTL de caché de 5 min de Anthropic.

### Pausa por cuota (5 h / semanal) y reanudación con `/continue`

El protocolo distingue el **tope de contexto de la sesión** (que vigila `budget-tracker.sh`) de la **cuota de cuenta (ventana de 5 h y semanal)**:

- **Pausa manual o ante `429` en subagente:** `/pause` asegura lo ya hecho (checkpoint y `git push` en ramas de trabajo, o inventario de borradores y decisiones en planificación) y guarda el relevo efímero en `.git/phase-runtime/resume.md` (`sh bin/resume-state.sh save`), fuera del árbol versionado.
- **Corte abrupto (0 tokens):** el hook `Stop` (`bin/hooks/on-quota-stop.sh`, activo en Claude Code y Antigravity) detecta cierres por `429` / `RESOURCE_EXHAUSTED` / `rate limit` o tope de presupuesto y vuelca automáticamente `resume.md` (sin pisar uno recién escrito por la IA) con la ruta del transcript.
- **Aviso preventivo en Claude Code (`statusLine`):** en cuentas de suscripción (Pro/Max), Claude Code envía `rate_limits` (`five_hour` y `seven_day`) al `statusLine`. Encadenar `sh bin/resume-state.sh quota-update --print` dentro de `~/.claude/statusline.sh` actualiza la caché local para que `budget-tracker.sh` avise antes del corte al cruzar `QUOTA_PAUSE_5H` (defecto `90`) o `QUOTA_PAUSE_7D` (defecto `95`), incluso durante `/plan-epic` en `main`.
- **Google Antigravity:** el aviso preventivo al 90 % (`budget-tracker.sh` + `statusLine`) solo existe en Claude Code; en Antigravity no hay API de cuota previa y la protección automática es el hook `Stop` silencioso (`on-quota-stop.sh`) al ocurrir el `429` (verificable con `sh bin/resume-state.sh show`). Además, si se quiere ejecutar `/pause` manualmente mientras hay subagentes corriendo, hay que detener/cancelar el turno primero para que `/pause` no quede encolado (y solo funciona si aún queda cuota; si ya saltó `429`, basta abrir sesión nueva y ejecutar `/continue`).
- **Reanudación:** al restablecerse la cuota, abre una sesión nueva y ejecuta `/continue`: contrasta `.git/phase-runtime/resume.md` contra `git` y `.ai/STATE.md` (o autodetecta si no hay archivo) y continúa exactamente en el paso interrumpido.
