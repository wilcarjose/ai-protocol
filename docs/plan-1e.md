# Plan 1e — El stack de Expo

> **Origen:** el encargo del Tech Lead del 28 de octubre de 2026, «el stack `expo` (para `base-app`)». SysanTech suma
> una tercera plantilla, `base-app`: la app móvil para Android e iOS con Expo y React Native, que hace lo mismo que
> `base-web` contra los mismos endpoints de `base-api` y avanza a la par con ella. No puede nacer sin su stack:
> README.md §Principios, «El kit es la única fuente».
> **Base:** núcleo 2.29.0, Laravel 3.4.0 y Next.js 4.6.0; `stacks/expo/` sólo tiene su README. El núcleo no cambia de
> versión: todo lo que cita de un stack (`.ai/RULES.md`, `.ai/rules/tests.md`, `.ai/project/verify.conf`, las
> plantillas, `.claude/settings.json`, `.github/workflows/verify.yml`, `bin/verify.sh`, `docs/README.md`) lo trae
> también `expo`. Si una fase necesita cambiarlo, es un cambio del núcleo con su versión, y se pregunta.
> **Medido el 29 de octubre de 2026** (§Registro): Expo SDK 58.0.21, con React Native 0.88, React 19.3 y TypeScript
> 6.0 (New Architecture obligatoria), y create-expo-app 5.0.0.

## Estado

| Fase | Objetivo | Depende de | Estado | PR |
|---|---|---|---|---|
| 1 | El stack instalable: reglas, plantillas y gates | — | hecha | #195 |
| 2 | Las semillas del proyecto | 1 | hecha | #200 |
| 3 | El e2e del stack | 2 | hecha | #202 |
| 4 | El kit alrededor y la versión 1.0.0 | 3 | hecha | #203 |

## Cómo se ejecuta una fase

Igual que en `docs/plan-1a.md §Cómo se ejecuta una fase`, con la rama `plan-1e/fase-N`. Antes de añadir algo, busca
lo mínimo que cumple el objetivo; lo que no se pueda comprobar con un comando o con una casilla `[humano]` se
simplifica o se propone quitarlo.

Las versiones de §Decisiones son las del día del plan. La fase las vuelve a medir (`npm view <paquete> version` y, para
lo del SDK, `npx expo install --check`). Si una mayor cambió, o un paquete dejó de publicarse, para y pregunta.

## Decisiones que no se reabren

Las 1 a 7 son del encargo (§3); de la 8 a la 13, de las cuatro rondas del 29 de octubre con el Tech Lead.

1. **Un solo repo, `base-app`, con una sola app Expo** (Expo Router y TypeScript), que se compila para Android y para
   iOS desde el mismo código. Lo propio de una plataforma va con `Platform.select` o en archivos `.ios.tsx` y
   `.android.tsx`. Sin monorepo ni workspaces: si un proyecto necesita otra app distinta, se convierte en monorepo
   entonces. **Corrige la decisión 12 del plan 1c:** la carpeta de proyecto lleva `app/` (`<proyecto>-app`), una sola
   app, y no `apps/`.
2. **Sólo Android e iOS**, sin destino web: `platforms: ["ios", "android"]` en la configuración de Expo.
3. **Sin BFF.** La app habla directamente con `base-api`: `/api/v1`, JSON plano, errores problem+json que se
   ramifican siempre por `code`, `Accept-Language` y `X-Tenant-Id`. El token Bearer de Sanctum vive en
   `expo-secure-store`, nunca en AsyncStorage ni en un log.
4. **El contrato es el `openapi.json` de la API**, copiado en `docs/contract/` por traspaso, como en la web. Los tipos
   se generan con `openapi-typescript` y el cliente es `openapi-fetch`, que nunca lanza: devuelve el error tipado.
5. **Las mismas capas que la web:** `src/app/` (las rutas de Expo Router, finas) → `src/features/` → `src/entities/`
   → `src/shared/`. Una feature no importa otra. Lo comprueba `eslint.layers.mjs`.
6. **Las reglas comunes del núcleo valen igual:** código en inglés, textos traducibles (ningún literal en el JSX),
   fases de unos 10 archivos, versiones exactas en `package.json`, `npm`, y el stack no depende de otro stack.
7. **Se planifica y se ejecuta en el kit.** `base-app` se crea después, con `install.sh --stack expo`.
8. **Estilos y componentes: Uniwind (la versión libre, MIT) + React Native Reusables** (su registro de Uniwind),
   copiados en `src/shared/ui/`, con `lucide-react-native` para los iconos. Los tokens son los de `base-web`, con los
   mismos nombres y valores `oklch`: el bloque `:root` pasa a `@layer theme { :root { @variant light { … } } }`,
   `.dark` a `@variant dark { … }` dentro del mismo `:root`, y `@theme inline` se copia igual, salvo las fuentes (en
   la app son de `expo-font`). Salida de emergencia: NativeWind v5 cuando sea estable, que comparte `className`.
9. **Los avisos, con `sonner-native`**: la misma API que `sonner` en la web. RN Reusables no trae Toast.
10. **Ningún color crudo, comprobado por el lint en todo `src/`**: las clases de la paleta y los valores de color en
    `className` (`eslint-plugin-better-tailwindcss`), y los colores en un `StyleSheet`
    (`eslint-plugin-react-native`, `no-color-literals`). Lo que genera RN Reusables con colores de la paleta
    (`bg-black/50`, `shadow-black/5`, `text-white`…) pasa una vez a tokens y se declara como retoque.
11. **Datos, formularios, idiomas y preferencias:** TanStack Query para el estado del servidor; react-hook-form con
    `@hookform/resolvers` y Zod 4 (la versión de la web) para los formularios; i18next y react-i18next, con
    `expo-localization` para el idioma del dispositivo (interpolación `{{name}}`: un mensaje de next-intl no se copia
    tal cual); y `expo-sqlite/kv-store` para las preferencias (tema, idioma, último espacio), que se leen sin esperar.
12. **Navegación, pruebas y entrega:**
    - Expo Router con dos grupos: `(auth)` en pila y `(panel)` con pestañas abajo; el selector de espacio, en la
      cabecera.
    - **Sin E2E de la app por ahora:** ni Maestro ni Detox, ni gate «e2e». Los flujos se prueban con tests de
      pantalla en Jest y React Native Testing Library, y en el dispositivo con casillas `[humano]`.
    - iOS sin Mac: `bin/verify.sh` exporta el JS de iOS en cada fase, y el build nativo de EAS corre cada lunes sobre
      `main`, a mano y antes de publicar (unos 5 builds al mes, dentro de los 15 del plan gratuito).
    - EAS Build, EAS Update y EAS Submit con CNG: sin `android/` ni `ios/` en el repo; `eas.json` con
      `development`, `preview` y `production`; `runtimeVersion` con la política `fingerprint` y EAS Update por canal.
      Las credenciales y las firmas, en EAS, nunca en el repo.
13. **Errores, auditoría, accesibilidad y versiones mínimas:**
    - **Sólo logs:** un logger del proyecto, única puerta, con los mismos eventos que la web (`api.request.failed`
      con `path` y `code`, sin tokens ni datos personales), y un `ErrorBoundary` por ruta. Sin servicio externo: el
      «informe de errores con source maps» del encargo queda fuera.
    - **El gate «dependencias»** corre `npm audit --omit=dev --audit-level=high` y acepta sólo los avisos de
      `AUDIT_ALLOW` en `.ai/project/verify.conf`, cada uno con su motivo. Falla con cualquier otro aviso alto y avisa
      de los aceptados que ya no salen.
    - **La accesibilidad en el gate «estilo»**, con reglas propias en `eslint.layers.mjs` (`no-restricted-syntax`):
      un `Pressable` o un `Touchable*` sin rol, y una `Image` sin etiqueta (o sin `accessible={false}` si es
      decorativa). Lo que el lint no ve (áreas de 44×44 pt, contraste, Dynamic Type, VoiceOver y TalkBack) va en
      tests con `*ByRole` y en casillas `[humano]`.
    - **Las versiones mínimas son las del SDK:** hoy, iOS 16.4 y Android 7.0 (API 24, target 36), sin
      `expo-build-properties`. El proyecto las anota en `.ai/project/DECISIONS.md`.
14. **Siguen vigentes las decisiones de los planes 1a a 1d**, salvo la 9 del 1a y la 11 del 1c («Expo queda fuera»),
    que este plan cierra, y la 12 del 1c, que corrige la 1.
15. **Dos minutos.** Ningún script ni suite del kit pasa de dos minutos en el VPS: `tests/run.sh` con los tres stacks,
    y `bash bin/verify.sh --fast` del stack. Del verify completo, lo caro es el build: Android e iOS se exportan a la
    vez (1 min 49 s medidos, frente a 3 min 20 s una tras otra). La fase 3 mide el verify completo, y si pasa de dos
    minutos, para y pregunta.

---

## Fase 1 — El stack instalable: reglas, plantillas y gates

**Objetivo:** que `install.sh --stack expo` instale un stack completo, que `tests/run.sh` lo pruebe como a los otros
dos y que `bin/verify.sh` tenga sus gates.

Entregables:

- `stacks/expo/stack.json`: versión `1.0.0-dev`, núcleo `">=2.29.0 <3.0.0"`, los archivos de esta fase, las líneas
  de `gitignore` (lo que generan sus herramientas: `src/uniwind-types.d.ts`, `/coverage/`…) y los gates. Se borra
  `stacks/expo/README.md`: con `stack.json`, `tests/structure.sh` lo exigiría en el manifiesto, y como semilla chocaría
  con el `README.md` del proyecto. Lo que decía pasa al README del kit (fase 4).
- `.ai/RULES.md`, con las secciones del de Next.js adaptadas. §Stack y versiones exactas trae una fila por paquete
  que las reglas dan por hecho (las decisiones 8 a 13; el chequeo «stack» del guardián las compara con
  `package.json`). §Lista negra suma las de la app: el token fuera de `expo-secure-store`, AsyncStorage, un secreto
  en `EXPO_PUBLIC_*` o en `app.config`, y `ScrollView` con `map` para una lista.
- `.ai/rules/`: `arquitectura.md` (estado, componentes, textos, testIDs y nombres; estilos y tema; accesibilidad;
  rendimiento: FlashList, `expo-image`, Reanimated en el hilo de UI, el tamaño del bundle), `contrato.md` (el cliente,
  las cabeceras, el 401, los errores y las claves de caché), `tests.md` (Jest, RNTL, tests de contrato y lo que va en
  `[humano]` en un dispositivo) y `plataforma.md` (la UX nativa: teclado, *safe areas*, volver atrás, *pull to
  refresh*, los estados de carga, vacío y error, avisos, diálogos y hápticos; los enlaces universales y de app, con
  el esquema propio sólo como respaldo; los permisos del sistema; la entrega con EAS, la versión y los canales).
- `.ai/templates/epic-plan.template.md` y `phase.template.md`, las de Next.js con sus comentarios para Expo.
- `.claude/settings.json`: lo de los otros stacks, más las órdenes del stack (`npx expo export*`,
  `npx expo install --check`, `npx expo config*`, `npx uniwind generate-artifacts*`, `npx jest*`,
  `npx prettier*`, el `add` de RN Reusables con su versión fijada). Se deniega lo que publica o gasta fuera del repo:
  `eas build`, `eas update`, `eas submit`, el login y `npm audit fix`.
- `.github/workflows/verify.yml`: `bin/verify.sh` en un runner limpio, cada lunes sobre `main` y a mano, con el paso
  que publica el status `verify` (como el de Next.js, sin Lighthouse).
- `bin/verify.sh`, con estos gates (los baratos primero; con `--fast`, sin «dependencias», «tests» ni «build»):

  | Gate | Qué comprueba |
  |---|---|
  | `docs`, `protocolo`, `secretos` | Los del núcleo y gitleaks, como en los otros stacks |
  | `contrato` | `sh bin/contract.sh --check`: los tipos, al día con `docs/contract/openapi.json` |
  | `tipos` | `npx uniwind generate-artifacts` (los tipos de `className`, que no se versionan) y `npx tsc --noEmit` |
  | `estilo` | `npx eslint . --max-warnings=0` y `npx prettier --check .` |
  | `capas` | Que `eslint.config.*` sigue cargando `eslint.layers.mjs`: capas, textos, colores y accesibilidad |
  | `supresiones` | La deuda de lint congelada sólo mengua (`MAX_SUPPRESSIONS`) |
  | `config` | `npx expo config --json`: `platforms` es `ios` y `android`, y con EAS Update, `runtimeVersion` es `fingerprint` |
  | `dependencias` | `npm audit` con `AUDIT_ALLOW`, `npx expo install --check` y ningún rango en `package.json` |
  | `tests` | `npx jest --ci`, con el conteo frente a `MIN_TESTS` |
  | `build` | `npx expo export` de Android y de iOS a la vez, con el tamaño de cada bundle frente a `BUNDLE_MAX_KB` |

  Sin `node_modules/` falla al empezar, como el de Next.js. La fase mide si `npx expo-doctor` cabe en «dependencias»
  (pide red); si es lento o ruidoso, se queda fuera y lo dice en su resumen.
- `bin/contract.sh` (como el de Next.js) y `eslint.layers.mjs`: la regla de capas, `react/jsx-no-literals`, los
  colores crudos (decisión 10), la accesibilidad (decisión 13), `no-console`, `fetch` sólo en `src/shared/api/` y
  ninguna importación de AsyncStorage.
- Las semillas de esta fase: `.ai/project/verify.conf` (las de Next.js más `UNIWIND_CSS`, `AUDIT_ALLOW` y
  `BUNDLE_MAX_KB`), `docs/README.md`, `docs/contract/openapi.json` y `docs/vendor/INDEX.md`.
- `stacks/expo/CHANGELOG.md`, con la 1.0.0-dev en «Sin publicar».
- Las pruebas del kit: `expo` en `tests/run.sh` (`KITS`, `run_kit`, `test_ci_status`),
  `tests/fixtures/expo/package.json` con una versión por paquete de §Stack, la línea `expo ejecutor` en
  `tests/context-baseline.txt` y, en el README, las dos líneas que decían que el stack sólo se anunciaba. Si los tres
  stacks pasan de dos minutos, la fase prueba en el tercero sólo lo que cambia por stack (instalación, guardián,
  contexto y verify sin `node_modules/`), y los casos del guardián de `expo` corren en su e2e (fase 3).

Criterios de aceptación:

- [ ] `sh tests/structure.sh` pasa, con los gates de `stack.json` iguales a los `run` de `bin/verify.sh` y cada orden
      que citan los archivos del stack permitida por su `settings.json`.
- [ ] `time sh tests/run.sh` pasa con los tres stacks en menos de dos minutos, con el ejecutor de `expo` dentro de
      `tests/context-baseline.txt`.
- [ ] `sh tests/run.sh expo` pasa: los scripts del núcleo, también el modo de proyecto nuevo, con `expo`.
- [ ] `sh install.sh --stack expo --target "$(mktemp -d)/demo"` termina en 0 y deja `.ai/protocol.lock`.
- [ ] `shellcheck -s sh` y `actionlint` no dan avisos (`sh .github/verify.sh`), y la CI del PR está en verde.

## Fase 2 — Las semillas del proyecto

**Objetivo:** que un proyecto recién creado con `create-expo-app` tenga, al instalar el stack, la configuración y el
cliente de la API con los que sus gates pasan.

Entregables (semillas, salvo el workflow):

- La configuración: `eslint.config.mjs` (la de `eslint-config-expo` más `eslint.layers.mjs`), `.prettierrc.json` (con
  `prettier-plugin-tailwindcss` y `tailwindStylesheet`), `metro.config.js` (Uniwind), `jest.config.js` y
  `jest.setup.ts` (jest-expo, el *resolver* de Reanimated, el mock de *worklets* y el setup de gesture-handler),
  `components.json` (RN Reusables, con los alias en `@/shared/ui`), `src/global.css` (los imports y el envoltorio de
  los dos temas con los tokens semánticos de shadcn; `base-app` pone los de `base-web`) y `src/env.d.ts` (los tipos de
  Expo, que declaran el `import` del CSS).
- El cliente: `src/shared/api/client.ts`, `errors.ts`, `index.ts` y `schema.d.ts`, como los de Next.js. Además, un
  único sitio para las cabeceras (`Authorization` si hay token, `Accept-Language` y `X-Tenant-Id` sólo si hay
  espacio), con proveedores que registra el proyecto, y un aviso al proyecto ante un 401. Su test,
  `tests/shared/api/request.test.ts`.
- `eas.json`, con los perfiles `development`, `preview` y `production` y sus canales.
- `.github/workflows/eas-build.yml` (del kit): el build nativo de Android y de iOS en EAS, cada lunes sobre `main` y a
  mano. Sin el secreto `EXPO_TOKEN`, se salta con un aviso.

Criterios de aceptación:

- [ ] En un proyecto de `create-expo-app@5.0.0` con los paquetes de §Stack y el stack instalado, `bash bin/verify.sh`
      pasa entero. La orden y su salida van en el PR (la fase 3 lo automatiza).
- [ ] `npx jest tests/shared/api` cubre las cabeceras (sin espacio no va `X-Tenant-Id`), el 401, problem+json y el
      fallo de red.
- [ ] `sh tests/run.sh` y `sh tests/structure.sh` pasan con las semillas nuevas, y la CI del PR está en verde.

## Fase 3 — El e2e del stack

**Objetivo:** que la CI del kit pruebe el stack sobre un proyecto de verdad, como hace con los otros dos.

Entregables:

- `tests/e2e-expo.sh` y `tests/fixtures/expo-e2e/`. Crea el proyecto con `create-expo-app` y le borra `AGENTS.md`,
  `.claude/settings.json` y lo de web; instala los paquetes de §Stack con su versión exacta; instala el stack y
  rellena la capa del proyecto (`tests/lib.sh`); copia la feature de ejemplo, que usa el cliente, y una pantalla con
  su texto en las traducciones; y crea la épica de prueba desde `tests/fixtures/stages/E1.md`. Comprueba que el
  guardián y `bin/verify.sh` completo pasan. Después provoca un fallo de cada gate del stack: capas, un texto en el
  JSX, un color de la paleta en `className`, un color en un `StyleSheet`, un `Pressable` sin rol, el OpenAPI sin
  regenerar, `web` en `platforms`, un rango en `package.json` y `AUDIT_ALLOW` vacío. Y todos los fallos del guardián
  (`guardian_cases`).
- `.github/workflows/e2e-expo.yml`, con el filtro de rutas de los otros e2e.
- La medida del verify completo sobre ese proyecto, en frío y con la caché de Metro.

Criterios de aceptación:

- [x] `sh tests/e2e-expo.sh` termina en verde en el VPS, y el workflow `e2e-expo` en el PR.
- [x] Cada fallo provocado cae en su gate, con el mensaje de su regla.
- [x] El verify completo, medido y anotado en «Registro». Si pasa de dos minutos con la caché, STOP & ASK (decisión 15).

## Fase 4 — El kit alrededor y la versión 1.0.0

**Objetivo:** que la documentación del kit cuente el tercer stack y que `expo` 1.0.0 quede publicado.

Entregables:

- `README.md`: «Laravel, Next.js o Expo» en la introducción y en §Las tres capas; lo que el stack trae
  (§Lo que queda en el proyecto); §Carpeta de proyecto con `app/` y `--repos api,web,app`; en §Instalación en un
  proyecto nuevo, el bloque de Expo (create-expo-app, lo que se borra, `npx expo install --fix`, cómo se fijan las
  versiones exactas, quitar lo de web, `platforms`, los paquetes, las cuentas de Expo/EAS, Apple Developer y Google
  Play, y `EXPO_TOKEN`); la etiqueta `expo-vX.Y.Z`; y el e2e en §Mantener el kit.
- `docs/guia.md`: el bloque de Expo y el e2e nuevo. `install.sh`: su cabecera nombra el stack y `app`.
  `workspace/ROADMAP.md`: «api, web, app…».
- `docs/plan-1c.md`, decisión 12: `app/` (una sola app), con una nota que remite a la decisión 1 de este plan.
- La versión: `expo` 1.0.0 sin `-dev`, con la fecha en su `CHANGELOG.md`. Las etiquetas las crea quien fusiona.
- En «Registro», lo que `base-app` necesitará al crearse: las cuentas, las variables, el primer `install.sh` y lo que
  base-api y base-web tienen que servir (encargo §8).

Criterios de aceptación:

- [ ] `grep -rn 'apps/\|monorepo Expo' README.md install.sh workspace docs/guia.md docs/plan-1c.md` sólo encuentra la
      nota de la decisión 12.
- [ ] `sh tests/run.sh` pasa, también la prueba de las rutas que cita `docs/guia.md`.
- [ ] `sh .github/tag-versions.sh` dice que crearía `expo-v1.0.0`, y la CI del PR está en verde.

---

## Registro

- **Decisiones tomadas durante el plan:**
  - (al escribir el plan) **La prueba de estilos** (encargo §6.1), en un proyecto de `create-expo-app@5.0.0` fuera del
    kit: Expo SDK 58.0.21, React Native 0.88.1, Uniwind 1.13.1, Tailwind 4.3.3, RN Reusables (CLI 0.7.1, registro de
    Uniwind), jest-expo 58.0.13, Jest 30.5, RNTL 14.1.0 y Prettier 3.9.10 con `prettier-plugin-tailwindcss` 0.8.1.
    1. Los tokens `oklch` compilan sin convertirlos a mano: Uniwind los pasa a hex en el build (con `culori`). Los 74
       de `base-web` (37 por modo) salen iguales a lo que pinta Chromium: diferencia máxima de 1/255, el redondeo,
       también los que se salen de sRGB (`--destructive`, `--sidebar-primary` oscuro).
    2. Claro, oscuro y sistema cambian con la pantalla montada (`Uniwind.setTheme`, probado en Jest). El repintado en
       un dispositivo no se pudo ver: el VPS no tiene `/dev/kvm` y no corre un emulador.
    3. Button, Input, Dialog, DropdownMenu y Select pasan `tsc`, `expo export` para Android e iOS y el render en Jest.
    4. Jest y RNTL renderizan componentes con `className`. No resuelven los estilos, porque la transformación de
       Uniwind es de Metro: el aspecto se comprueba en el dispositivo.
    5. Prettier ordena las clases con `tailwindStylesheet`, también dentro de `cn()` y `cva()`.
  - (al escribir el plan) **Las rondas con el Tech Lead** (29 de octubre), recomendación primero: ronda 1, estilos
    (Uniwind + RN Reusables), avisos (sonner-native) y colores crudos (lint en todo `src/`); ronda 2, TanStack Query,
    react-hook-form + Zod 4, i18next + react-i18next y `expo-sqlite/kv-store`; ronda 3, pestañas en el panel, build
    nativo de iOS semanal y antes de publicar, y EAS con CNG; ronda 4, auditoría con lista de avisos aceptados,
    accesibilidad con reglas propias y las versiones mínimas del SDK. **Dos respuestas no fueron la recomendación:** los
    E2E de la app se omiten por ahora (la recomendación era Maestro), y los errores se quedan en logs (la recomendación
    era Sentry). Con los E2E fuera, el «E2E de iOS antes de publicar» de la ronda 3 también se cae.
  - (al escribir el plan) **Gates frente a la propuesta del encargo (§5):** sin «e2e» (decisión 12) y con «config»
    nuevo: los dos puntos de la configuración de Expo que la regla da por hechos (sin web; `fingerprint` con EAS Update)
    no los mira ningún otro gate. «build» exporta las dos plataformas a la vez: 1 min 49 s frente a 3 min 20 s, medido.
  - (al escribir el plan) **La salida de emergencia de §6.1 no hizo falta:** Uniwind pasó las cinco pruebas, así que
    NativeWind no se montó.
  - **`src/shared/api/schema.d.ts`, adelantada a la fase 1** (fase 1). `bin/contract.sh` y la semilla de `verify.conf`
    la citan, y `tests/structure.sh` §5 la daba por «de otro stack» mientras sólo la traía Next.js. Es la que genera
    `contract.sh` de la copia vacía del OpenAPI, como en Next.js.
  - **Las reglas no citan con su ruta las semillas de la fase 2** (fase 1): el chequeo «rutas» del guardián exige que
    cada ruta citada exista en la instalación. Las cita la fase 2, que las trae: el cliente, su test, la configuración
    y `eas-build.yml`.
  - **Más reglas en `eslint.layers.mjs`** (fase 1), las de la lista negra que se ven en el código: `no-console` (salvo
    `src/shared/**/logger.ts`, la única puerta de los logs), `fetch` fuera de `src/shared/api/` y la importación de
    AsyncStorage. El gate «capas» comprueba que siguen activas las ocho, en la configuración efectiva de
    `src/features/demo/ui/Demo.tsx`. Probadas en el proyecto de la prueba: cada una salta con su caso.
  - **Prettier sólo sobre `src/` y `tests/`** (fase 1): `prettier --check .` revisaba también los documentos y los
    archivos del kit, que no son de Prettier.
  - **`npx expo-doctor` no entra en el gate «dependencias»** (fase 1). Lee de la red las versiones del SDK y hoy
    contradice a `npx expo install --check`: el doctor pide `react-native` 0.88.1 y el `--check` del `expo` 58.0.21
    instalado, 0.88.0. Un gate así se pondría en rojo un lunes sin ningún commit. `expo install --check` lee el
    paquete instalado y basta.
  - **`tests/run.sh` dentro de los dos minutos** (fase 1). Con tres stacks pasaba a 2 min 10 s. Ahora los casos del
    guardián de `expo` sólo corren si es el primer stack (`sh tests/run.sh expo`) y en su e2e: sus plantillas son las de
    Next.js salvo la orden de los tests. Y el chequeo de referencias de `tests/structure.sh` hace un `grep` por ruta y
    no uno por pareja de ruta y archivo: 2,1 s frente a 7,4 s, en cada una de sus 14 ejecuciones. Medido con otra
    sesión corriendo sus tests en el VPS (carga de 8 a 13): dos stacks, 109 s; tres, 118 y 121 s. Con la máquina
    libre, tres stacks tardan 89 s (dos tardaban 95 s), y `sh tests/run.sh expo`, 94 s.
  - **El contexto del ejecutor de `expo`: 67 603 caracteres** (fase 1), un 4 % más que el de Next.js (65 048): su
    §Stack tiene 14 filas y su lista negra, las de la app. Es la línea nueva de `tests/context-baseline.txt`.
  - **`shellcheck` y `actionlint` sólo en la CI** (fase 1). En el VPS no están, y el modo auto denegó descargar sus
    binarios y firmar el check «kit» con `.github/signoff.sh`; los lanza el Tech Lead (`kit.yml` a mano).
  - **Las semillas de la fase 2 son las de la prueba del plan** (fase 2), sin cambios de fondo: `eslint.config.mjs`,
    `metro.config.js`, `jest.config.js` y `jest.setup.ts` salen tal cual de §Lo que la siguiente fase necesita saber. Lo
    que se añadió: `.prettierignore` (con `src/shared/api/schema.d.ts`: formateado, el gate «contrato» ya no lo
    regeneraría igual), `printWidth: 120` en `.prettierrc.json` (el de los otros stacks), y `coverage/**` en los
    ignorados de ESLint.
  - **El cliente: `configureApi` y `apiHeaders()`** (fase 2). Como el de Next.js (`request` nunca lanza, errores
    `user`/`session`/`server`), más `configureApi({ token, language, tenant, onUnauthorized })`, que el layout raíz
    llama una vez, y `apiHeaders()`, único sitio de las cabeceras, que también sirve a una `source` de `expo-image`.
    `token` puede ser asíncrono (SecureStore lo es). `request` llama a `onUnauthorized` ante un 401, y a nada más.
    Las reglas lo citan (`contrato.md §2`, `tests.md`, `plataforma.md §Entrega`).
  - **`eas.json`: `appVersionSource: remote`, `autoIncrement` sólo en `production`** (fase 2), y el workflow
    `eas-build.yml` encola `--profile preview --platform all --no-wait`, con `eas-cli` fijado (27.1.0). No espera el
    build: el resultado se ve en EAS, que avisa por correo, y así el check no gasta minutos de Actions. El perfil
    `development` pide `expo-dev-client`, que no está en §Stack: se instala la primera vez que se usa.
  - **Criterio 1 medido** (fase 2, 29 de octubre, VPS): proyecto de `create-expo-app@5.0.0` con los paquetes de §Stack
    exactos, el stack instalado y una pantalla mínima: `bash bin/verify.sh` en verde, 57 s con la caché de Metro
    (1 min 50 s la primera vez, con «build» dentro). Los doce gates pasan salvo «dependencias» con `AUDIT_ALLOW`
    vacío: el aviso de `zod` (GHSA-mrhx-c7xc-m3w5) cae ahí, y con él aceptado en `verify.conf` el gate pasa. No va en
    la semilla: es una decisión de `base-app`, con su motivo (decisión 13). `npx jest tests/shared/api`: 8 tests.
    `sh tests/run.sh`, con los tres stacks: 1 min 47 s, así que se está en el límite de los dos minutos (decisión 15).
- **Lo que `base-app` necesitará al crearse** (fase 4). El encargo (§8) no está en el repo: esto sale de las decisiones
  de este plan, y lo que toca a `base-api` y `base-web` se confirma leyendo su código antes de la primera épica.
  - **Cuentas** (las crea la persona; ninguna sesión de IA las toca): Expo (EAS Build, Update y Submit), Apple Developer
    (hace falta para el build de iOS, la TestFlight y la tienda) y Google Play Console. Las credenciales y las firmas
    viven en EAS (`eas credentials`), nunca en el repo.
  - **Variables y secretos:** el secreto `EXPO_TOKEN` de Actions (un token de acceso de la cuenta de Expo) activa
    `eas-build.yml`; sin él, el workflow se salta con un aviso. `EXPO_PUBLIC_API_URL` (la URL de `base-api`) es
    pública, como todo `EXPO_PUBLIC_*`: no lleva secretos (`.ai/rules/contrato.md §El cliente y sus cabeceras`). El
    esquema y los dominios de los enlaces de la app van en `app.json` (`.ai/rules/plataforma.md §Enlaces`).
  - **El primer `install.sh`:** desde la plantilla `base-app` no hay nada que instalar; mientras no exista, es el
    bloque de Expo de `README.md §Instalación en un proyecto nuevo` y `sh ai-protocol/install.sh --stack expo`. Después
    se rellena la capa del proyecto: los tokens de `base-web` en `src/global.css` (decisión 8), `AUDIT_ALLOW` con el
    aviso de `zod` y su motivo (decisión 13), las versiones mínimas en `.ai/project/DECISIONS.md` (iOS 16.4, Android
    7.0) y `bin/contract.sh` con el `openapi.json` de `base-api`. Su `--repos` en la carpeta de proyecto es
    `api,web,app`.
  - **Lo que `base-api` tiene que servir** (revisado el 30 de octubre; resultado en «La revisión de `base-api`»): el login que devuelve un token Bearer de
    Sanctum (la web lo guarda en una cookie de su BFF; la app lo guarda en `expo-secure-store`), el cierre de sesión
    que lo revoca, el listado de espacios del usuario para el selector, `X-Tenant-Id` y `Accept-Language` en todos los
    endpoints de `/api/v1`, y los errores `problem+json` con `code`. Sin CORS: una app nativa no lo necesita.
  - **Lo que `base-web` tiene que servir** (revisado el 30 de octubre; resultado en «La revisión de `base-web`»): los archivos que validan los enlaces universales,
    `apple-app-site-association` y `assetlinks.json`, que sirve la web (`.ai/rules/plataforma.md §Enlaces`), y las
    rutas que abren los enlaces de los correos del backend (recuperar la contraseña, aceptar una invitación). Los
    tokens de diseño de `base-web` los copia la app a mano a su `src/global.css`; la app no pasa por la web para
    llamar a la API.
  - **Pendiente de la persona:** el repo `base-app` como plantilla de GitHub, el *ruleset* de `main` con el check
    `verify`, la primera ejecución de `eas-build.yml` a mano y las casillas `[humano]` de un dispositivo (el VPS no
    tiene `/dev/kvm`).
- **La revisión de `base-api`** (30 de octubre, lectura de `origin/main`, fff6f37, core 2.29.0 + laravel 3.4.0; sólo
  lectura, sin cambios en `base-api`). Prefijo `api/v1`. Contrasta con lo que `base-app` necesita (arriba).
  - **Cumple:**
    - Login: `POST /auth/login` (`throttle:login`) con `email` y `password`; responde 200 `{token, user}`. El token es un
      personal access token de Sanctum (`createToken('api')`), sin cookie ni SPA. `register` también da `{token, user}`.
    - Logout: `POST /auth/logout` (`auth:sanctum`), 204, revoca sólo el token con el que se llama.
    - Espacios: `GET /tenants` lista los del usuario; hay también `GET /tenants/current` y `POST /tenants`.
    - `Accept-Language`: middleware global (el primero); idiomas `es` y `en`, `es` por defecto, cualquier otro cae a `es`.
      Traduce también los 404 y 405.
    - Errores: `application/problem+json` con `type, title, status, detail, code` (`App\Http\ProblemDetails`).
      Códigos: 401 `UNAUTHENTICATED`, 403 `FORBIDDEN`, 404 `NOT_FOUND`, 405 `METHOD_NOT_ALLOWED`, 419
      `SESSION_EXPIRED`, 422 `VALIDATION_FAILED` (con `errors`), 429 `TOO_MANY_REQUESTS` (conserva `Retry-After`), 500
      `SERVER_ERROR`, 503 `SERVICE_UNAVAILABLE`; otros `HTTP_<n>`; los de negocio, el `errorCode` de su `ApiException`.
    - CORS: sin `config/cors.php`, rige el del framework (`api/*`, `*`, sin credenciales). Una app nativa no manda
      `Origin` y usa Bearer: no estorba.
    - Contrato: `docs/contract/openapi.json`, OpenAPI 3.1.0, 25 operaciones, generado con dedoc/scramble por
      `sh bin/contract.sh`; `--check` es el gate «contrato» de `bin/verify.sh`.
  - **Parcial (lo que condiciona la primera épica de `base-app`):**
    - **Enlaces de los correos.** Reset de contraseña (`{FRONTEND_URL}[/en]/reset-password?token=…&email=…`) e
      invitación (`{FRONTEND_URL}[/en]/invitations/accept?token=…`) apuntan sólo a la web (`FRONTEND_URL`, una sola
      config; el prefijo `/en` va si el idioma no es el por defecto). Para enlaces universales, `base-web` tiene que
      servir `apple-app-site-association` y `assetlinks.json` y esas dos rutas tienen que abrir la app; si no, `base-api`
      necesita una base de URL distinta para móvil. **Decisión pendiente.**
    - **`X-Tenant-Id`.** La cabecera la lee `HeaderTenantResolver` y la aplica el middleware `tenant`, pero éste sólo
      está en `tenants/current*`. La ignoran `auth/*`, `GET` y `POST /tenants` y todo `invitations*`. Con la cabecera,
      un ULID inválido, inexistente o ajeno da 404; sin ella cae al espacio personal. Hoy no hay más endpoints de
      negocio, pero un endpoint nuevo tiene que llevar `->middleware('tenant')` o la olvida.
    - **`openapi.json`** no documenta `X-Tenant-Id` ni `Accept-Language`, así que un cliente generado no los conoce;
      `info.version` está fija en 0.0.1 y nunca se sube. Tocar el contrato necesita cambio autorizado (`bin/contract.sh`).
  - **Huecos para móvil, de menor prioridad (decisiones de producto):**
    - Los tokens no caducan ni se refrescan (`sanctum.expiration=null`) y no hay forma de listar o revocar los de otros
      dispositivos.
    - Sin registro de dispositivos ni push (FCM, APNs), y sin versión mínima de app ni forzar actualización.
    - Sin verificación de email: `MustVerifyEmail` está comentado en `User`, no hay rutas de verify y el registro da
      el token directamente.
    - Rate limits sólo por ruta (login, register y password 5/min; tenants 5/min por usuario; invitations 10/min por
      usuario; invitation-token 10/min por IP, pensado «detrás del BFF»); sin throttle global de `/api`. Con tráfico
      móvil directo, `config/trustedproxy.php` tiene que estar bien para que la IP sea la real.
  - **Siguiente:** el encargo `Rapp` (ficha en `base/ROADMAP.md §5`, PR base #1) reúne lo parcial de `base-api` y lo que falta
    en `base-web`. Las decisiones de esa ficha las tomó la sesión sin el Tech Lead y quedan por confirmar.
- **La revisión de `base-web`** (30 de octubre, lectura de `origin/main`, 3b99ddf; sólo lectura, sin cambios en `base-web`).
  - **Cumple:**
    - Rutas de los correos: `src/app/[locale]/(auth)/reset-password/page.tsx` (lee `token` y `email`) e
      `invitations/accept/page.tsx` (lee `token`; si falta, usa la cookie de la invitación pendiente). Idioma:
      `locales ["es","en"]`, `defaultLocale es`, `localePrefix: "as-needed"`: español sin prefijo, inglés en `/en/...`; con y
      sin prefijo funcionan igual y conservan la query. `/es/x` redirige a `/x`, así que los correos de `base-api` deben
      emitir el español sin prefijo (ya lo hacen).
    - Tokens de diseño: `src/app/globals.css` es la única fuente (`README.md` lo declara). `:root` (claro) y `.dark`
      (oscuro) ocupan las líneas 9 a 118; cada bloque tiene 49 variables, 37 en `oklch(...)`, más `success`, `warning` e
      `info` propios. La app copia sólo esas líneas.
    - Cómo llama la web a la API: BFF con cookie HttpOnly `session` que guarda el token; `createApi` envía
      `Accept-Language`, `Authorization: Bearer`, `X-Forwarded-For` y `X-Tenant-Id` (sólo si hay espacio). El navegador no
      habla con la API. Variables: `API_URL` (sólo servidor, con el prefijo `/api`) y `SITE_URL` (URL pública, fijada al
      build); ninguna `NEXT_PUBLIC_*`. El equivalente de `FRONTEND_URL` de `base-api` es `SITE_URL`: los dos deben ser el
      mismo origen.
    - `src/proxy.ts` no estorba a `/.well-known`: su matcher excluye los paths con punto, así que no hay redirección de
      idioma, ni login, ni cookie.
  - **Falta (bloquea los enlaces universales):**
    - `apple-app-site-association` y `assetlinks.json` no existen (ni `public/`, ni route handler, ni `rewrites`); hoy
      `/.well-known/x` devuelve 404. Cambio mínimo: dos *route handlers* en `src/app/.well-known/` (fuera de `[locale]`, como
      `api/`, `robots.ts` y `sitemap.ts`) con `Content-Type: application/json`, que lean de variables de entorno los
      identificadores de las apps y devuelvan 404 si faltan. Con `public/` el AASA, que no lleva extensión, necesitaría
      además un `headers()` en `next.config.ts`.
    - Los dos archivos tienen que declarar `/reset-password*` e `/invitations/accept*`, con y sin `/en`.
    - No hay dominio de producción (sólo `example.com` y `http://localhost:3000` por defecto): lo da la persona antes de
      publicar la app, junto con el Team ID de Apple, el *bundle id*, el paquete de Android y su huella SHA-256.
  - **Para verificar al hacerlo:** `curl -I` sobre las dos rutas (200, JSON, sin redirección); la prioridad de los
    segmentos estáticos sobre `[locale]` debería bastar, pero no se ha medido.
- **Lo que la siguiente fase necesita saber:**
  - (fase 4) **El bloque de Expo del README, probado** en un proyecto de `create-expo-app@5.0.0` (29 de octubre, VPS):
    sin `npm install` antes, `npx expo install` instala `expo` por su cuenta y no termina; con él, los comandos
    terminan y `npx expo install --check` dice «Dependencies are up to date». Sin fijar versiones salen `lucide-react-native`
    1.64.0 (la fixture, 1.63.0) y `react-native` 0.88.1 (la fixture, 0.88.0): el proyecto fija lo que instala y lo anota
    en `DECISIONS.md`. No se ejecutó la receta completa hasta `bin/verify.sh` (eso es el e2e). `tests/run.sh`, con los
    tres stacks: 1 min 42 s. `docs/guia.md` no puede nombrar `app.json` (la prueba de rutas lo cuenta como ruta
    rota): dice «la configuración de la app».
  - (fase 4) **Las etiquetas** las crea quien fusiona: `expo-v1.0.0` sale de `sh .github/tag-versions.sh --push`
    (`tag.yml`, al fusionar).
  - (fase 3) **`tests/e2e-expo.sh` en el VPS:** verde, unos 9 min en total (crear e instalar 3 min, el verify dos
    veces, y el resto los fallos provocados y los del guardián). **Verify completo medido: 122 s en frío y 69 s con
    la caché de Metro**: con la caché cumple la decisión 15; en frío roza los dos minutos. El e2e no es una suite de
    `tests/run.sh`: como los otros dos, vive en su workflow.
  - (fase 3) Los fallos de «dependencias» (rango en `package.json`, `AUDIT_ALLOW` vacío) corren sólo la función
    `deps_gate` extraída de `bin/verify.sh`: el verify completo exportaría dos plataformas por caso. El e2e acepta
    `GHSA-mrhx-c7xc-m3w5` (zod) en `AUDIT_ALLOW`; si el aviso desaparece, hay que quitar ese caso.
  - (fase 3) `@testing-library/react-native` 14: `render` es asíncrono (`await render(...)`).
  - (fase 2) **`react-dom` en un proyecto sin web:** al quitarlo de `package.json`, npm lo instala igual como *peer*
    de `expo-router`, en la última versión (19.3.1), y como `react` es 19.3.0, la primera instalación pasa pero
    cualquier `npm install` o `npx expo install` posterior falla con ERESOLVE. Se arregla con
    `"overrides": { "react-dom": "$react" }` en `package.json` (queda `react-dom` 19.3.0, el del SDK, sin ser una
    dependencia). Va junto al override de `openapi-typescript` en el README (fase 4) y en el e2e (fase 3).
  - (fase 2) **Qué borra el e2e de lo que deja `create-expo-app@5.0.0`**, además de `AGENTS.md`, `.claude/` y `.git`:
    `.vscode/`, `scripts/`, `src/components/`, `src/hooks/`, `src/constants/`, `src/global.css` (el instalador no
    pisa una semilla) y `src/app/*`, que escribe textos en el JSX. Y quita de `package.json` `react-dom` y
    `react-native-web`, el script `web`, y `@expo/ui`, que nadie usa y arrastra `react-dom` 19.3.1; de `app.json`,
    `web`, y le pone `platforms` y `runtimeVersion: { policy: "fingerprint" }`. El `tsconfig.json` de la plantilla ya
    trae el alias `@/*` → `src/*`.
  - (fase 2) **`npx expo install --check` pasa en un proyecto recién creado:** hoy el SDK espera `react-native` 0.88.1
    (`bundledNativeModules.json`), el que trae `create-expo-app`. La nota de «al escribir el plan» sobre 0.88.0 ya no
    vale. `npx expo install <paquetes>` sigue escribiendo `~`, y se fija después leyendo la versión instalada de
    cada paquete de `node_modules/` (más fiable que escribir las versiones a mano).
  - (fase 2) **`bin/verify.sh` necesita `git` con un commit** y `node_modules/`; la pantalla mínima de la prueba es
    un `View` con un `Text` de una constante (la regla de los textos sólo mira el JSX). El e2e la sustituye por la de
    su fixture, con el texto en las traducciones.
  - (fase 1) **La configuración probada en el SDK 58**, de la que salen las semillas de la fase 2. Con ella pasaron
    `tsc`, Jest (Button, Dialog, el tema en caliente y un aviso de sonner-native), ESLint con `eslint.layers.mjs`,
    Prettier y `expo export` de las dos plataformas. La prueba vivía fuera del repo y ya no está: esto es lo que queda.

    ```js
    // jest.config.js
    module.exports = {
      preset: 'jest-expo',
      resolver: 'react-native-reanimated/jest/resolver',
      testMatch: ['<rootDir>/tests/**/*.test.{ts,tsx}'],
      setupFilesAfterEnv: ['<rootDir>/jest.setup.ts'],
      // lucide-react-native publishes ESM as .mjs for react-native; Jest loads its CommonJS build.
      moduleNameMapper: {
        '^lucide-react-native$': '<rootDir>/node_modules/lucide-react-native/dist/cjs/lucide-react-native.js',
      },
      transformIgnorePatterns: [
        'node_modules/(?!((jest-)?react-native|@react-native(-community)?)|expo(nent)?|@expo(nent)?/.*|expo-router|react-navigation|@react-navigation/.*|uniwind|@rn-primitives/.*|react-native-svg|sonner-native)',
      ],
    };

    // jest.setup.ts
    import { jest } from '@jest/globals';
    jest.mock('react-native-worklets', () => require('react-native-worklets/src/mock'));
    require('react-native-reanimated').setUpTests();
    require('react-native-gesture-handler/jestSetup');

    // eslint.config.mjs
    import { defineConfig, globalIgnores } from 'eslint/config';
    import expoConfig from 'eslint-config-expo/flat.js';
    import layers from './eslint.layers.mjs';
    export default defineConfig([expoConfig, ...layers, globalIgnores(['dist*/**', '.expo/**', 'src/uniwind-types.d.ts'])]);

    // metro.config.js
    const { getDefaultConfig } = require('expo/metro-config');
    const { withUniwindConfig } = require('uniwind/metro');
    module.exports = withUniwindConfig(getDefaultConfig(__dirname), {
      cssEntryFile: './src/global.css',
      dtsFile: './src/uniwind-types.d.ts',
    });
    ```

    Y además: `.prettierrc.json` con `"plugins": ["prettier-plugin-tailwindcss"]`, `"tailwindStylesheet":
    "./src/global.css"` y `"tailwindFunctions": ["cn", "cva"]`; `components.json` (el de shadcn, con `"rsc": false`,
    `"tailwind.css": "src/global.css"` y todos los alias en `@/shared/ui`, `utils` en `@/shared/ui/utils`); y
    `src/env.d.ts` con `/// <reference types="expo/types" />`. El layout raíz lleva `GestureHandlerRootView`, el
    `<Toaster />` de sonner-native y el `<PortalHost />` de `@rn-primitives/portal` como último hijo. En la prueba,
    el CLI de RN Reusables con `add … --styling-library uniwind --yes` tardó 37 s.
  - (fase 1) **`openapi-typescript` 7.13.0 pide TypeScript `^5.x`**, y el SDK 58 trae la 6.0.3: `npm i` falla con
    ERESOLVE. Con `"overrides": { "openapi-typescript": { "typescript": "$typescript" } }` en `package.json` se instala
    y genera bien con TypeScript 6 (probado con el `openapi.json` de `base-api`: 2 s, y `tsc` en verde). Va en el
    README (fase 4) y en el e2e (fase 3).
  - (fase 1) `eslint.config.mjs` en ESM funciona con `import expoConfig from "eslint-config-expo/flat.js"` y
    `...layers`. ESLint se queda en la 9.39.5: `eslint-plugin-react-native` 5.0.0 no declara la 10.
  - (fase 1) El verify completo sobre el proyecto de la prueba, con la máquina cargada: 2 min 50 s; «build», 1 min 50 s;
    `--fast`, 27 s. La fase 3 lo mide con la máquina libre.
  - (fase 1) Lo que la fase 2 tiene que citar en las reglas, cuando traiga sus semillas: el cliente y su `index.ts` en
    `.ai/rules/contrato.md`, el test del cliente en `.ai/rules/tests.md` y el workflow del build nativo en
    `.ai/rules/plataforma.md §Entrega`.
  - (al escribir el plan) **create-expo-app 5.0.0** deja un `.git` con su commit, `AGENTS.md`, `.claude/settings.json`
    (activa el plugin `expo@claude-plugins-official`) y `.vscode/`. Los dos primeros chocan con el kit y se borran
    antes de instalar, como los de create-next-app. Trae `react-native-web`, `react-dom` y `web` en `app.json`, que se
    quitan, y `experiments.reactCompiler` y `typedRoutes`, ya activos. Su `react-native` 0.88.1 no es el que espera
    el SDK (0.88.0): `npx expo install --check` falla en un proyecto recién creado hasta `npx expo install --fix`.
  - (al escribir el plan) **Versiones exactas:** `npx expo install` escribe rangos `~`, también con `-- --save-exact`,
    y el CLI de RN Reusables escribe `^`. Se fijan después; `expo install --check` acepta la versión exacta.
  - (al escribir el plan) **TypeScript 6** ya no carga `@types/*` sin pedirlo, y falla con el `import` de un `.css`
    sin declarar. Los tests importan de `@jest/globals`, y `src/env.d.ts` referencia `expo/types`, que declara
    `*.css`. `expo-env.d.ts` sólo lo genera `expo start`, y el `.gitignore` de la plantilla lo ignora.
  - (al escribir el plan) **Jest con el SDK 58:** Reanimated 4.7.1 revienta al importarse sin su *resolver*
    (`react-native-reanimated/jest/resolver`) y `setUpTests()`; *worklets* necesita su mock; gesture-handler 3, su
    `jestSetup`; lucide-react-native publica `.mjs` (mapeado a su build CommonJS); y `uniwind`, `@rn-primitives/*` y
    `sonner-native` van en `transformIgnorePatterns`. RNTL 14 tiene `render` y `fireEvent` asíncronos. Una suite
    tarda unos 6 s con caché y unos 50 s en frío.
  - (al escribir el plan) **RN Reusables:** `add` no crea el `cn` (`@/shared/ui/utils`) ni instala lucide, cva, clsx,
    tailwind-merge ni react-native-svg, que pone `init`. Su `input.tsx` desestructura `placeholderClassName`, que los
    tipos de Uniwind no tienen (en Uniwind es `placeholderTextColorClassName`), y `tsc` falla. Trae 11 colores de la
    paleta, la cadena «Close» en el diálogo y botones `h-10` (40 pt, por debajo de los 44 de la regla). Su `doctor`
    se queda esperando una respuesta: no va en ningún script.
  - (al escribir el plan) **Uniwind:** los tipos de `className` (`src/uniwind-types.d.ts`) los genera Metro o
    `npx uniwind generate-artifacts --css <css> --dts <d.ts>`. Un `--font-sans: var(--font-sans)` de `@theme inline`
    compila a una función que se llama a sí misma: las fuentes de la app no se copian de la web.
  - (al escribir el plan) **Auditoría:** el `zod` 3.25.76 de `@expo/cli` da un aviso alto (GHSA-mrhx-c7xc-m3w5) sin
    arreglo en la línea 3, en cualquier proyecto Expo SDK 58. Es el primer `AUDIT_ALLOW` de `base-app`.
  - (al escribir el plan) **Lint:** con `eslint-config-expo` (ESLint 9.39) funcionan `boundaries/dependencies`,
    `react/jsx-no-literals` (el plugin `react` ya va registrado), `react-native/no-color-literals`,
    `better-tailwindcss/no-restricted-classes` con patrones de la paleta y de `[#…]`, y `no-restricted-syntax` con
    `:has()` para la accesibilidad. `eslint-plugin-react-native-a11y` 3.5.1 no se instala con ESLint 9 (ERESOLVE).
  - (al escribir el plan) **Tiempos en el VPS:** `expo export` de Android, 1 min 51 s en frío; Android e iOS uno tras
    otro, 3 min 37 s en frío y 3 min 21 s con caché; los dos a la vez, 1 min 49 s. Cada bundle de Hermes pesa entre 6,4
    y 7 MB. `tests/run.sh` con dos stacks tarda 1 min 35 s.
  - (al escribir el plan) **El VPS no tiene `/dev/kvm` ni Docker:** aquí no corre un emulador de Android, y la pasada
    de `.github/verify.sh` en Alpine necesita la CI (`kit.yml` a mano) cuando una rama toca scripts.
