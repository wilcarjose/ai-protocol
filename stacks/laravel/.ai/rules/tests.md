# Reglas de tests — backend Laravel

> Dónde va cada test y contra qué corre. Es un tema de `.ai/RULES.md §Reglas por tema`: tan innegociable como el
> núcleo, del kit `ai-protocol` y actualizado por `install.sh --upgrade`.

---

## 1. Tests

- **Pest**, nunca clases de PHPUnit. **Test antes que implementación** para toda Action, excepción, Value Object o
  contrato nuevos: el test se ve fallar por la causa correcta, se implementa, se ve pasar. En el mismo commit.
- Dónde va cada uno:
  - `tests/Unit/` — Actions y Value Objects, sin base de datos cuando se pueda.
  - `tests/Feature/` — lo que necesita base de datos o el framework arrancado.
  - `tests/Feature/Contract/` — el contrato HTTP: status y forma exactos (`assertExactJsonStructure`).
  - `tests/Architecture/` — reglas sobre el código con el plugin de arquitectura de Pest; corre sin base de datos,
    en su gate de `bin/verify.sh` y no en las suites de `phpunit.xml`.
- **La suite corre contra el mismo motor de base de datos que producción**, PostgreSQL, no contra SQLite en memoria:
  SQLite convierte un identificador entrecomillado que no existe en un literal de cadena, y una consulta rota
  devuelve cero filas en vez de fallar. La conexión sale de `.env.testing` (que sustituye a `.env`, no se mezcla)
  contra una base de datos **distinta** de la de desarrollo:
  - `phpunit.xml` no fija `DB_CONNECTION` ni `DB_DATABASE` (el del esqueleto de Laravel lo hace, con SQLite): el gate
    «suite» de `bin/verify.sh` falla si los encuentra.
  - `APP_KEY` de `.env.testing` sólo sirve a los tests: se genera una vez con `php artisan key:generate --env=testing`.
  - En la CI (`.github/workflows/verify.yml`, cada semana sobre `main` y a mano), el servicio `postgis/postgis`; en
    local, un PostgreSQL (en la nube lo instala el script de preparación del kit) o un servicio más de Docker
    Compose.
  - PostGIS es opcional. La imagen de la CI lo trae; el proyecto que lo necesita lo activa con una migración
    (`CREATE EXTENSION IF NOT EXISTS postgis`) y lo instala también en local.
- **Cuando un test falla por una diferencia de motor:** prohibido cambiar el código de producción para que pase y
  prohibido mockear la base de datos. Si el fallo es del test (tipos, orden de `NULL`, colación), se arregla el test
  sin relajar la aserción. Si destapa un bug de producción, va a `.ai/BACKLOG.md` (`CLAUDE.md §Alcance`).
- **Fakes:** cada contrato tiene su Fake, que permite aserciones (`assertSent()`, `assertNothingSent()`,
  `respondWith()`). Viven en `tests/Fakes/` y se enlazan en el entorno de test. Si un test necesita `Http::fake()`,
  falta un contrato.
- Ningún test llama a la red real: `Http::preventStrayRequests()` en el `setUp()` de `tests/TestCase.php`.
- **El cliente de test pone cabeceras por defecto.** `getJson()` y compañía crean la petición con
  `Request::create()`, que fija `Accept-Language: en-us,en;q=0.5`, `Accept`, `User-Agent` y `REMOTE_ADDR=127.0.0.1`
  en toda petición que no los da. Un test cuyo comportamiento depende de una cabecera o de la IP la fija él mismo, o
  `tests/TestCase.php` la vacía para todos; quien planifica una fase así cuenta ese archivo en sus «Archivos».
- **El cliente de test también conserva el usuario autenticado** entre peticiones: el guard que resolvió
  `withToken(...)` en la primera sigue puesto en la segunda. Un test con dos usuarios en peticiones sucesivas llama
  a `auth()->forgetGuards()` entre ellas; si no, la segunda petición se cuenta con el primer usuario (por ejemplo,
  un 429 de límite de tasa donde se esperaba un 201).
- **La evidencia de Pest**, legible: `PAO_DISABLE=1 ./vendor/bin/pest <filtro> --colors=never`. laravel/pao, que
  trae el esqueleto, cambia la salida por JSON cuando la ejecuta un agente, y un criterio que pide la salida entera
  no se cumple con ese JSON. `bin/verify.sh` ya lo desactiva.
- **Sin funciones, constantes globales sin espacio de nombres ni clases declaradas en archivos `*Test.php`:** las
  funciones y constantes globales arriesgan colisiones cuando la suite carga varios archivos en el mismo proceso, y una
  clase declarada en un `*Test.php` rompe otros tests bajo `Pest --parallel` (el orden de carga no está garantizado).
  Si el auxiliar sólo sirve a ese archivo, usa un *closure* local (`$helper = static function (...) { ... };`) o una
  clase anónima (`new class { ... }`); cualquier clase o auxiliar compartido entre archivos de test va con espacio de
  nombres a `tests/Support/`.

---

### Worktree de una sesión nueva sin `vendor/`

Un worktree no trae `vendor/` y `./vendor/bin/pest` falla con «No such file or directory». **No lo enlaces** con
`ln -s` al del checkout principal: el autoload cargaría las clases de *ese* checkout y los tests fallarían con
«A facade root has not been set». Cópialo y regenera el autoload, cada orden suelta:
`cp -r <checkout principal>/vendor vendor` y `composer dump-autoload`.

## 2. Exploración local

1. **Nunca imprimas volcados masivos.** Consultas a la base de datos con `LIMIT 3` o `take(3)`.
2. **Tinker antes que SQL**: `php artisan tinker` con Eloquent respeta scopes y casts.
3. `curl` sólo contra `localhost`, con `-s` y filtrado con `jq`, para comparar la salida de un endpoint con su
   contrato.
4. **No destruyas el estado**: nada de `DELETE` ni `UPDATE` masivos a mano. Si hace falta estado limpio, pídeselo al
   Tech Lead.

## 3. Prueba manual con `/test-epic` en local

- **Cabecera `X-Tenant-Id` en recetas de `curl`:** en APIs multi-tenant o con espacios, toda receta `curl` que opere sobre un
  espacio debe incluir `X-Tenant-Id` (obteniendo el `id` desde el endpoint de espacios/tenants del usuario, p. ej.
  `GET /v1/tenants`). Sin ella, la API suele usar el espacio personal y responder `403 FORBIDDEN` aunque el usuario sea
  propietario.
- **Colas y correo local antes de probar:** antes de pedir probar invitaciones, notificaciones o flujos con correos o
  trabajos en segundo plano, comprueba o recuerda que `php artisan queue:work` está en marcha (o que `QUEUE_CONNECTION` es
  síncrono) y cuál es el transporte local de correo configurado (p. ej. Mailpit o Mailtrap).
- **Red local desde otro dispositivo:** cuando la prueba se haga desde un teléfono u otro equipo de la red contra la API
  local, levántala escuchando en todas las interfaces (`php artisan serve --host=0.0.0.0`).
