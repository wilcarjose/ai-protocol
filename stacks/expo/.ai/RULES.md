# RULES — app Expo (Android e iOS)

> Las reglas de **cómo se escribe código** en este repositorio, para cualquier agente de IA y para cualquier humano.
> Este archivo es el núcleo y se lee entero antes de escribir una línea; los temas de `.ai/rules/` se leen cuando la
> fase los cita (§Reglas por tema). Si algo aquí contradice tu instinto, gana este archivo.
>
> 1. Si crees que una regla está mal o desactualizada: **STOP & ASK** (`.ai/WORKFLOW.md §STOP & ASK`). Quién la
>    cambia y cómo: `.ai/WORKFLOW.md §Archivos del protocolo`.
> 2. Son las reglas **estables** del stack del kit `ai-protocol`, y las actualiza `install.sh --upgrade` (si el
>    proyecto cambia este archivo, el upgrade lo enseña como conflicto). Cómo se trabaja: `.ai/WORKFLOW.md` y las
>    skills; lo que decide el proyecto: `.ai/project/`, que aquí se cita. Si chocan, gana este archivo.

---

## 1. Stack y versiones exactas

Una sola app para Android e iOS, sin destino web. Los paquetes que el stack da por hechos, con su versión exacta en
`.ai/project/DECISIONS.md §Stack y versiones exactas`, que el chequeo «stack» de `bin/check-docs.sh` compara con
`package.json`. Varios en una fila, separados por « / ».

| Paquete | Nota |
|---|---|
| `expo` / `expo-router` | El SDK fija las versiones de todo lo nativo (`npx expo install`) |
| `react-native` / `react` | New Architecture y Hermes, siempre |
| `typescript` | `strict: true` en `tsconfig.json` |
| `uniwind` / `tailwindcss` | Estilos con `className` y los tokens del tema (`.ai/rules/arquitectura.md §Estilos y tema`) |
| `lucide-react-native` / `sonner-native` | Iconos y avisos |
| `@tanstack/react-query` | Datos del servidor (`.ai/rules/arquitectura.md §Estado`) |
| `react-hook-form` / `@hookform/resolvers` / `zod` | Formularios y las fronteras que no tipa el contrato (§4) |
| `i18next` / `react-i18next` / `expo-localization` | Textos e idioma del dispositivo |
| `expo-secure-store` / `expo-sqlite` | El token (cifrado) y las preferencias (`expo-sqlite/kv-store`) |
| `openapi-fetch` / `openapi-typescript` | El cliente y sus tipos, generados del contrato (§3) |
| `@shopify/flash-list` / `expo-image` / `react-native-reanimated` | Listas, imágenes y animaciones (`.ai/rules/arquitectura.md §Rendimiento`) |
| `jest` / `jest-expo` / `@testing-library/react-native` | Tests (`.ai/rules/tests.md`) |
| `eslint` / `eslint-config-expo` / `eslint-plugin-boundaries` / `eslint-import-resolver-typescript` / `eslint-plugin-better-tailwindcss` / `eslint-plugin-react-native` | Config plana, con las reglas del kit (§5) |
| `prettier` / `prettier-plugin-tailwindcss` | Formato y orden de las clases |

**Versiones exactas:** `npx expo install <paquete>` elige la del SDK, pero escribe `~`; se fija después con
`npm i --save-exact <paquete>@<esa versión>`. El gate «dependencias» falla con un rango y con una versión ajena al SDK.
Tras `npx expo install --fix`, igual con cada paquete que subió, y el lock se sincroniza con
`npm i --package-lock-only --ignore-scripts`, que no instala nada.

> **Antes de usar una API de cualquiera de estas librerías, lee `docs/vendor/INDEX.md`** (§7). Tu memoria de
> entrenamiento corresponde probablemente a otra versión: Expo cambia en cada SDK.

---

## 2. Alcance — qué puedes tocar

### ✅ Dentro de alcance (con autorización de la fase activa)

```
src/**
tests/**
```

### ⛔ Fuera de alcance salvo autorización explícita de la fase

```
package.json, lockfile     ← dependencias nuevas: .ai/WORKFLOW.md §Dependencia nueva
tsconfig.json              ← nunca se relaja
eslint.config.*            ← nunca se bajan reglas; una regla nueva, con la fase
app.json, app.config.*     ← lo nativo de la app (permisos, enlaces, plugins): .ai/rules/plataforma.md
eas.json                   ← perfiles y canales de entrega: .ai/rules/plataforma.md §Entrega
metro.config.js, jest.*    ← sólo si la fase lo pide; también .prettier* y components.json
docs/contract/             ← la copia del contrato: .ai/rules/contrato.md §Cómo se conoce el contrato
android/, ios/             ← nunca: se generan (CNG) y no se versionan
.env*                      ← nunca se leen ni se escriben secretos
el repo hermano            ← nunca se escribe en él (CLAUDE.md §El otro repositorio)
```

Lo que este proyecto deja fuera además: `.ai/project/ARCHITECTURE.md §Fuera de alcance`.

Si un cambio *parece* requerir tocar algo de fuera de alcance: **detente y repórtalo**. Es una señal de que el
alcance de la fase está mal, no un obstáculo que sortear.

---

## 3. Contrato HTTP — cómo se habla con el backend

El contrato es la API del backend tal como la ve este repo: URLs, verbos, status, claves de entrada y salida, su
forma, cabeceras y el texto de los mensajes. Este repo **lo consume, no lo define**, y habla con el backend
directamente, sin BFF. Una fase que consume un cambio del backend ya decidido lleva `Contrato HTTP: CAMBIO AUTORIZADO`
con la decisión que lo respalda; lo que necesite que cambie el backend es un traspaso (`CLAUDE.md §El otro
repositorio`), nunca una suposición.

### 3.1 Una sola capa HTTP

`fetch` y cualquier cliente HTTP sólo existen dentro de `src/shared/api/`: el cliente único, la unión de errores, los
tipos generados del contrato y las factorías de claves de caché viven ahí. Toda petición sale de ese cliente, que es el
único sitio que construye las cabeceras (el token, el idioma, el tenant). Perder una cabecera devuelve datos
equivocados **sin error**. Cómo se autentica y qué cabeceras lleva toda petición: `.ai/project/CONTRACT.md
§Autenticación y cabeceras`; cómo las pone el cliente: `.ai/rules/contrato.md §El cliente y sus cabeceras`.

### 3.2 La forma de una respuesta NO se adivina

Se lee de los tipos generados del contrato o de los snapshots. Si ninguno la fija: **detente y pregunta**
(`.ai/WORKFLOW.md §Contrato`). No la infieras del código de la app ni del de la web, que pueden llevar formas
equivocadas. Cómo se conoce el contrato, los errores, las claves de caché y las formas que varían:
`.ai/rules/contrato.md`.

---

## 4. Principios rectores

Cuando dos choquen, gana el de número menor.

1. **El código es la fuente de verdad.** Ante una duda sobre la forma de un dato se lee el contrato, no se adivina.
2. **Ningún dato cruza una frontera sin validarse**: las respuestas HTTP, con los tipos del contrato (§3); los
   parámetros de una ruta o de un enlace, las variables `EXPO_PUBLIC_*` y lo que se lee del almacenamiento, con Zod.
3. **`any` está prohibido.** Lo desconocido es `unknown` y se estrecha con un esquema.
4. **Los tipos se derivan, no se escriben**: de los generados (`components["schemas"][…]`) o con `z.infer`.
5. **Un solo cliente HTTP** (§3.1).
6. **Las pantallas componen; los componentes renderizan.** Nada de red, almacenamiento ni cálculos de negocio en un
   `.tsx` de presentación ni en una ruta de `src/app/`.
7. **Un dominio es una carpeta** (§5).
8. **Nada es global e implícito.** Tenant, idioma y usuario viajan explícitos por las firmas y por las claves de
   caché.
9. **Los errores son datos** (`.ai/rules/contrato.md §Los errores son datos`).
10. **Una plataforma no se adivina:** lo propio de iOS o de Android va en `Platform.select` (`Platform.OS` si Jest
    tiene que probar las dos ramas) o en un archivo `.ios.tsx`/`.android.tsx`, y se prueba en los dos.
11. **Todo cambio tiene una verificación ejecutable**: `bash bin/verify.sh`.

---

## 5. Estructura y regla de dependencias

```
src/
├── app/         ← rutas de Expo Router: sólo componen pantallas y layouts; los proveedores, en el raíz
├── features/    ← un dominio de negocio por carpeta: <dominio>/{api,model,ui,lib,index.ts}
├── entities/    ← lo que comparten varias features: <entidad>/{api,ui,index.ts}
└── shared/      ← sin dominio: api/ (cliente, errores, contrato, claves), ui/ (RN Reusables), lib/, i18n/, config/
```

```
app  →  features  →  entities  →  shared
```

- Las flechas van en **un solo sentido**: `shared` no importa de `entities`, `entities` no importa de `features`,
  `features` no importa de `app`.
- **Las features no se importan entre sí.** Si dos dominios necesitan lo mismo, baja a `entities` o a `shared`.
- Cada carpeta expone su API pública por su `index.ts`; nadie importa de sus tripas.
- La aplica `eslint.layers.mjs`, del kit, que la configuración de ESLint del proyecto importa (el gate «capas» lo
  comprueba), con los textos, los colores, la accesibilidad y la lista negra que se ve en el código (§11).

---

## 6. Reglas por tema

Cada tema vive en su archivo de `.ai/rules/` y es tan innegociable como este. La fase lista en «Contexto que debes
leer antes» los que toca; si vas a tocar algo de un tema que la fase no cita, léelo igual antes de escribir.
Claude Code carga el puente de `.claude/rules/<tema>.md` al tocar un archivo del tema; otras herramientas siguen esta tabla.

| Archivo | Qué cubre | Se lee si la fase toca |
|---|---|---|
| `.ai/rules/contrato.md` | Cómo se conoce el contrato y se genera el cliente, las cabeceras y la sesión, errores problem+json, claves de caché, formas variables | `src/shared/api/`, el `api/` de una feature o entidad, la sesión o los datos del servidor |
| `.ai/rules/arquitectura.md` | Estado; componentes, textos, testIDs y nombres; estilos y tema; accesibilidad; rendimiento | Cualquier componente, pantalla, hook, formulario o estilo |
| `.ai/rules/plataforma.md` | Navegación y pantallas, enlaces, permisos del sistema, configuración y secretos, entrega con EAS, errores y logs | `src/app/`, `app.json`/`app.config.*`, `eas.json`, un permiso, un enlace o los logs |
| `.ai/rules/tests.md` | Jest, RNTL, tests de contrato y lo que se prueba en el dispositivo | `tests/` (casi siempre) |

---

## 7. Documentación vendorizada

`docs/vendor/` guarda notas de las APIs de las librerías **en la versión instalada**, sacadas de sus `.d.ts` y de
su documentación de esa versión, con un índice de preguntas en `docs/vendor/INDEX.md`. Las de Expo salen de la
documentación de su SDK (`docs.expo.dev/versions/v<mayor>.0.0/`, con la mayor de `expo` en `package.json`). **Antes de
usar una API de una librería del stack, consulta el índice; nunca tu memoria.** Si la pregunta no está, la fase que la
necesita añade la nota (y su fila en el índice) leyendo los tipos instalados.

---

## 8. Frontera de seguridad: pagos y secretos

- La app **nunca** maneja datos de tarjeta ni secretos de la pasarela: sólo su checkout alojado o su SDK oficial.
- **Todo lo que viaja en el bundle es público** (`EXPO_PUBLIC_*`, la configuración, el código): ningún secreto va
  ahí (`.ai/rules/plataforma.md §Configuración y secretos`).

---

## 9. Zonas sensibles

Tocar estas zonas de una forma que la fase no describe con precisión es motivo de parada
(`.ai/WORKFLOW.md §Zona sensible`):

- Autenticación, sesión y el token.
- Pagos y planes.
- Los permisos del sistema, los enlaces que abren la app y la configuración nativa (`app.json`/`app.config.*`).
- La entrega: perfiles, canales, `runtimeVersion` y credenciales (`.ai/rules/plataforma.md §Entrega`).
- Las del proyecto: `.ai/project/SENSITIVE-ZONES.md`.

---

## 10. Verificación del stack

`bash bin/verify.sh` corre los gates en su orden (contrato, tipos, estilo, capas, deuda de lint, configuración,
dependencias, tests, build); aquí sólo lo que no cabe en el script:

- **TypeScript** con `strict: true`; `tsconfig.json` nunca se relaja. Cero `@ts-ignore` y `@ts-expect-error` sin
  motivo escrito al lado; cero casts sobre datos de red (se validan).
- **ESLint** con `--max-warnings=0`, y **Prettier** sin diferencias. Las reglas no se bajan ni se desactivan por
  archivo para que algo pase.
- **Supresiones congeladas** (`eslint-suppressions.json`, si existe): **sólo menguan**. Una supresión nueva no se
  añade; `MAX_SUPPRESSIONS` de `.ai/project/verify.conf` lo vigila.
- **Los avisos de seguridad aceptados** (`AUDIT_ALLOW` de `.ai/project/verify.conf`) **sólo menguan**: uno nuevo se
  acepta con una decisión en `.ai/DOMAIN.md`, con su motivo, nunca para que el gate pase.

---

## 11. Lista negra

Las prohibiciones que valen para cualquier stack no se repiten aquí: no arreglar de paso (`CLAUDE.md §Alcance`),
dependencias nuevas (`.ai/WORKFLOW.md §Dependencia nueva`) y exenciones a un gate
(`.ai/WORKFLOW.md §Obediencia arquitectónica`). Éstas son las de la app (⚙ las rechaza el linter):

1. ⛔ **No inventes funcionalidad** ni formas de respuesta.
2. ⛔ **No uses `fetch` ni un cliente HTTP fuera de `src/shared/api/`.** ⚙
3. ⛔ **No uses `any`**, ni casts sobre datos externos.
4. ⛔ **No traduzcas ni reescribas los mensajes de error del backend.**
5. ⛔ **No compares códigos de error por su texto ni en otra capitalización** que la del contrato.
6. ⛔ **No construyas claves de caché a mano** (`.ai/rules/contrato.md §Claves de caché`).
7. ⛔ **No guardes el token fuera de `expo-secure-store`** ni lo escribas en un log; no uses AsyncStorage. ⚙
8. ⛔ **No pongas un secreto en `EXPO_PUBLIC_*`, en `app.json`/`app.config.*` ni en el código** (§8).
9. ⛔ **No pintes una lista con `ScrollView` y `map`**: va en `FlashList`. ⚙
10. ⛔ **No escribas en `android/` ni en `ios/`**: lo nativo se cambia con la configuración y sus plugins.
11. ⛔ **No lances `eas build`, `eas update` ni `eas submit`**: los lanza la persona (`.ai/rules/plataforma.md
    §Entrega`).
12. ⛔ **No escribas en el repo hermano** ni cites sus documentos (`CLAUDE.md §El otro repositorio`).
13. ⛔ **No dejes llamadas de depuración**: `console.*` (salvo el logger del proyecto), `debugger`. ⚙
14. ⛔ **No cites catálogos mutables** (`P<n>-<m>`, `§X` de una lista que se renumera) desde código, tests ni
    documentos. El porqué que debe sobrevivir va a `.ai/DOMAIN.md` o a `docs/adr/`.
15. ⛔ **No escribas el código en español**: nombres (archivos, componentes, hooks, rutas…), claves de traducción,
    códigos de error, logs, tests y comentarios, en inglés y con los términos de `.ai/project/GLOSSARY.md`. Los
    textos para el usuario (siempre en las traducciones) y los datos semilla van en el idioma de
    `.ai/project/CROSS-CUTTING.md §Idiomas`.

### Archivos que NO se usan como referencia

<!-- Código que existe y lleva una forma, un patrón o una comparación equivocada que un agente podría copiar. Una
     fila por archivo, con por qué es veneno. Cuando el archivo se borra, la fila se borra (el chequeo «rutas» de
     bin/check-docs.sh avisa de la ruta que ya no existe). -->

Ninguno todavía.

---

## 12. Ámbitos de commit

Conventional Commits en inglés (`.claude/skills/phase/SKILL.md §Commits durante la fase`). Ámbitos:

- Transversales: `api`, `auth`, `i18n`, `ui`, `release`, `ci`, `deps`, `docs`, `tests`, `planning`, `protocol`, y
  `phase-<NN>-<FF>` para los commits de arranque, reanudación y cierre de una fase.
  `epic-<NN>` para los de arranque y reanudación de una épica `/run-epic`; sus commits de fase usan el ámbito de dominio
  (`feat(<ámbito>): …`) y sólo cierre y arranque llevan `phase-<NN>-<FF>`.
- Del dominio: los de `.ai/project/COMMIT-SCOPES.md`, donde se añade uno nuevo antes de usarlo.
