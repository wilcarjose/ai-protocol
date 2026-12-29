# Reglas de tests — frontend Next.js

> Qué se prueba, con qué y contra qué. Es un tema de `.ai/RULES.md §Reglas por tema`: tan innegociable como el
> núcleo, del kit `ai-protocol` y actualizado por `install.sh --upgrade`.

---

## 1. Tests

- **Unitarios con Vitest** en `tests/` o junto al código (`*.test.ts`). Sin red real: el cliente se sustituye por
  fixtures. Vitest se instala o se sube en su **último parche publicado** (`npm view vitest version`): sus peers
  opcionales traen `@vitest/browser` en su última versión, que exige esa misma de `vitest`, y con una anterior npm 10
  revienta con `Cannot read properties of null (reading 'edgesOut')`. Un paquete que importa `next/server` o
  `next/navigation` sin extensión (next-intl) va en `test.server.deps.inline` de `vitest.config.mts`: fuera del bundle
  de Vite, Node no lo resuelve (`Cannot find module '…/next/server'`).
- **Una fase que borra tests** cuenta los casos que salen y los que entran al planificar. Con neto negativo, el
  conteo cae por debajo de `MIN_TESTS` y `bin/verify.sh` sale ROJO: la fase lista `.ai/project/verify.conf` en sus
  «Archivos» con la baja autorizada. Una que borró 3 y añadió 2 paró en el cierre (966 < 967) por no hacerlo.
- **Contrato:** cada snapshot de `tests/contract-snapshots/` se importa en un test tipado con su tipo generado
  (`satisfies components["schemas"]["…"]`), así que `tsc` lo comprueba contra la copia del OpenAPI
  (`.ai/rules/contrato.md`). El cliente y sus errores problem+json tienen su test en `tests/shared/api/`.
- **E2E con Playwright** en `e2e/` (`playwright.config.ts`): sólo `getByTestId()` (la interfaz cambia de idioma, los
  testids no), salvo `page.locator("html")` y `page.locator("body")` sólo para leer el documento: sus atributos, sus
  clases y sus estilos calculados (`lang`, `dir`, la clase del modo oscuro, el color de fondo), nunca para pulsar,
  escribir o esperar a algo; cero esperas por tiempo (`waitForTimeout`), aserciones con reintento automático. Un
  recorrido con el teclado parte de un elemento enfocado con `focus()` y no de la carga de la página, que deja el foco
  en la interfaz del navegador (decenas de Tab para volver al documento), y se reintenta entero con
  `expect(…).toPass()`, porque antes de hidratar el foco puede caer en el `body`. La fase que crea o cambia un caso
  E2E lo corre con `--repeat-each=5` antes de cerrar y pega el recuento en su «Verificación»; un fallo es un
  intermitente que se arregla en la fase, no una fila del backlog. **Una fase corre sólo los specs que crea o
  cambia** (`npx playwright test <spec>`); **la suite entera va en el criterio de cierre de la épica y en
  `/review-epic`**, que cuesta minutos y no aporta señal en cada fase. Necesitan el backend
  levantado, así que `bin/verify.sh` sólo comprueba que cargan: se corren con `npx playwright test` si la fase lo
  pide. Lo que necesitan del entorno (la URL de la API…) lo fija el proyecto en un solo sitio que la orden lee sola,
  `webServer.env` de `playwright.config.ts`, y no delante de la orden: así `npx playwright test` es la misma en el
  §5 de una fase y en el criterio de cierre de su épica, y encaja con su permiso. Cuando una fase mueve una variable
  ahí desde un `.env*`, el criterio que lo comprueba se corre sin los `.env*` locales que la definen (Next los carga
  en `build` y en `start`, así que el criterio pasaría aunque `webServer.env` no pusiera la variable). La persona los
  aparta mientras dura, porque la IA no puede leerlos; o la fase dice en su §6 que ese criterio no lo distingue. Si Playwright pide otro navegador
  tras subir `@playwright/test`, se instala con `npx playwright install chromium`.
- **E2E en móvil**, opt-in: con `E2E_MOBILE=1`, `playwright.config.ts` añade un proyecto `mobile` (`devices["Pixel 7"]`)
  que corre los mismos specs en un viewport de teléfono (`E2E_MOBILE=1 npx playwright test --project=mobile`). Sin la
  variable no existe y no cuesta nada: una fase lo pide cuando toca una pantalla que cambia en móvil.
- **Los servicios de un E2E** (el servidor de desarrollo del repo hermano, un buzón de correo de pruebas en un
  contenedor) los levanta y los para quien ejecuta la fase, sólo con `sh bin/e2e-services.sh up` y
  `sh bin/e2e-services.sh down`, sueltas; arrancar la fase las cubre. El script es del proyecto, y lo crea
  (en su §4) la fase que trae el primer E2E: es el único punto de entrada, con las órdenes exactas (los contenedores
  y el servidor del hermano en segundo plano, con su pid y su log fuera de ese repo), y su permiso es el único que
  hace falta. Fuera de él, la IA no arranca contenedores ni procesos del hermano. Lo que cambia el repo hermano
  (migrar, editar su `.env`) es de la persona (`CLAUDE.md §El otro repositorio`).
  - **`up` fija por variable de entorno todo lo que el E2E da por hecho** de la configuración de cada servicio (el
    idioma por defecto, el correo, las URL), sin depender de su `.env`, que no se puede leer y pudo quedarse viejo.
    En un hermano Laravel lanza `php artisan serve --no-reload`: sin esa opción y con un `.env` presente,
    `ServeCommand` quita del `php -S` hijo cada variable de `$_ENV` que no está en su lista de pasadas
    (`$passthroughVariables`), y las que `up` fija no llegan al servidor o llegan según el `variables_order`. Con
    ella, además, un `.env` editado no reinicia el servidor.
  - **`sh bin/e2e-services.sh check`, antes de cada `npx playwright test`**, sólo lee: la salud de cada servicio
    (`curl -s`) y la configuración efectiva que el E2E da por hecha, y, si aplica, que sus migraciones están al día.
    Falla con lo que no cuadra, para que un entorno mal configurado se vea como tal y no como un test en rojo. La
    configuración efectiva se lee **de lo que el servidor responde** (en un hermano Laravel, el idioma de un mensaje
    de error sin `Accept-Language`) y se comprueba que el proceso es el que arrancó `up`; no con una orden que relee
    el `.env` en un proceso nuevo, como `php artisan config:show app.locale`, que puede dar otro valor que el del
    servidor levantado.
  - **Sin Docker** (un VPS, por ejemplo): el buzón de correo no tiene que ser un contenedor. El script admite un
    Mailpit que ya corre como binario: `E2E_MAILPIT_URL` (por omisión `http://localhost:8025`) apunta a su API y
    `E2E_MAILPIT_SMTP_HOST` y `E2E_MAILPIT_SMTP_PORT` a su SMTP (por omisión `127.0.0.1:1025`). Con `E2E_MAILPIT_URL`
    puesta, `up`, `check` y `down` no tocan ningún contenedor, y no hace falta `docker`.
- **Los puertos de un E2E.** Los servidores que levanta además del de la app (una API rota que sirve el mismo build,
  por ejemplo) no se fijan en un puerto corriente: el puerto sale de una variable (`E2E_BROKEN_API_PORT`) con un valor
  poco habitual (`3101`), y su `webServer` lleva `reuseExistingServer: false`. Lo que escuche en un puerto fijo y
  corriente puede ser otro proyecto, o el staging de un host que comparte desarrollo y staging, y un E2E que lo
  reutiliza falla, o lo toca. El Paso A de la fase que trae el E2E dice qué puertos usa y comprueba que están libres
  (`ss -ltnp`), con quién los ocupa si no.
- **Rendimiento con Lighthouse CI**: el paso `lighthouse` de `.github/workflows/verify.yml` mide el build que deja
  `bin/verify.sh` contra `.ai/project/lighthouse.json`, que es del proyecto: las URL y los presupuestos de
  `.ai/project/CROSS-CUTTING.md §Rendimiento`. Un presupuesto sólo se relaja con una decisión en `.ai/DOMAIN.md`.
  Ese workflow corre cada lunes sobre `main` y a mano, no en cada PR: el check `verify` del PR lo firma
  `bin/signoff.sh`. Una fase que toca el rendimiento lo mide en la sesión, tras `npx next build`, con
  `npx --yes @lhci/cli@0.15.1 autorun --config=.ai/project/lighthouse.json`.
- **El e2e en la CI de un workflow propio del proyecto (un `e2e.yml`) no corre en cada PR.** La fase ya corrió
  `npx playwright test` en su sesión (§5 y el criterio de cierre de su épica), y repetirlo en cada push de cada PR de
  fase costaba 5-12 min: unos 50 min una épica de seis fases. Corre cada lunes sobre `main` (`schedule`), a mano
  (`workflow_dispatch`) y en un PR sólo si lleva la etiqueta `e2e` (`pull_request` con `types: [opened, synchronize,
  reopened, labeled]` y, en el job, `if: github.event_name != 'pull_request' || contains(github.event.pull_request.labels.*.name, 'e2e')`);
  sin la etiqueta el job se salta y no gasta minutos. La etiqueta la pone el Tech Lead cuando el PR toca lo que el e2e
  cubre y la sesión no pudo probarlo (la autenticación, el enrutado, el contrato con la API, `playwright.config.ts`).
  Un e2e en rojo el lunes es un arreglo para el BACKLOG, no un bloqueo. Sin filtro de documentos, ni job `changes` ni
  paso de `git diff`: el PR sin etiqueta no entra, y el resto corre siempre. Lo que descarga en cada run (los
  navegadores de Playwright, las dependencias de un hermano) va con caché, y el job con `timeout-minutes`.
- **No se modifica un test existente para que pase un cambio**: si falla, el cambio está mal o es una decisión del
  Tech Lead (`.ai/WORKFLOW.md §Un test existente tendría que cambiar`). Nunca `test.skip()` condicional; para
  retirar cobertura, `test.fixme()` con el motivo, y se nombra en el reporte.

---

## 2. Prueba manual con `/test-epic` en local

- **Consola de `npm run dev` al cierre:** al terminar los bloques de `/test-epic` en local, pide y revisa los avisos y
  errores aparecidos en la consola de `npm run dev` (y del navegador) para clasificarlos y llevar los hallazgos reales a
  `.ai/BACKLOG.md` en la misma sesión.
- **Avisos de `cacheComponents` y prerender:** presta atención especial a avisos de Next.js sobre `cacheComponents` y
  renderizado dinámico (p. ej. `instant-shell-url-data` por `await params`/`searchParams` fuera de `<Suspense>`,
  `blocking-prerender-dynamic`, `blocking-prerender-current-time` por lecturas de reloj/fechas sin límite de suspensión) y
  errores de hidratación, separando ruido esperado del entorno de deuda técnica real.
