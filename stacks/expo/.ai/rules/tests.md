# Reglas de tests — app Expo

> Qué se prueba, con qué y contra qué. Es un tema de `.ai/RULES.md §Reglas por tema`: tan innegociable como el
> núcleo, del kit `ai-protocol` y actualizado por `install.sh --upgrade`.

---

## 1. Tests

- **Jest con `jest-expo` y React Native Testing Library**, en `tests/` o junto al código (`*.test.ts(x)`). Los
  globales se importan de `@jest/globals` (TypeScript 6 ya no carga `@types/jest` solo). En RNTL 14, `render`,
  `fireEvent` y `act` son asíncronos: siempre con `await`. Sin red real: el cliente se sustituye por fixtures.
- **Se busca por rol y por `testID`** (`getByRole`, `getByTestId`): la interfaz cambia de idioma, los roles y los
  testIDs no. Buscar por rol prueba además que el elemento lo tiene (`.ai/rules/arquitectura.md §Accesibilidad`).
- **Jest no resuelve los estilos**: la transformación de Uniwind es de Metro, así que `className` llega como prop y
  un test no comprueba colores ni tamaños. El aspecto se comprueba en el dispositivo (§2).
- **Lo que necesita su configuración**, en `jest.setup.ts` y `jest.config.js`: el mock de `react-native-worklets`,
  `setUpTests()` de Reanimated con su *resolver*, el setup de `react-native-gesture-handler`, y en
  `transformIgnorePatterns` los paquetes que publican ESM sin compilar (`uniwind`, `@rn-primitives/*`,
  `sonner-native`). Un aviso que se cierra solo deja un temporizador vivo: el test usa temporizadores falsos. Igual
  una petición simulada que se deja colgada para ver «cargando»: se resuelve al final del test (dentro de `act`) y el
  `QueryClient` del test se vacía (`clear()`), o Jest no sale.
- **Jest corre como iOS** (el preset de `jest-expo`): `Platform.select` devuelve siempre la rama `ios`. Lo que tiene
  que probarse en los dos sistemas lee `Platform.OS`, que el test fija.
- **`jest.mock` se eleva sobre las `const` del archivo**: el estado que lee un módulo simulado va dentro de su
  fábrica y se alcanza con `jest.requireMock`.
- **Contrato:** cada snapshot de `tests/contract-snapshots/` se importa en un test tipado con su tipo generado
  (`satisfies components["schemas"]["…"]`), así que `tsc` lo comprueba contra la copia del OpenAPI
  (`.ai/rules/contrato.md`). El cliente, sus cabeceras, el 401 y sus errores problem+json tienen su test en
  `tests/shared/api/request.test.ts`.
- **Una pantalla se prueba entera**: sus cuatro estados (`.ai/rules/plataforma.md §Navegación y pantallas`), su
  formulario con los errores del backend y su navegación, con el cliente sustituido. Es lo que cubre los flujos: el
  stack no tiene E2E sobre un dispositivo por ahora.
- **Diálogos y portales que leen contexto de la app:** se prueban montados bajo el layout raíz real (`renderRouter`), no
  sólo con un `<PortalHost />` dentro del wrapper del test. Un `PortalHost` fuera de los proveedores en el layout raíz
  pasa un test aislado y rompe en el dispositivo.
- **El conteo sólo sube**: el gate «tests» compara los tests que pasan con `MIN_TESTS` de `.ai/project/verify.conf`.
- **No se modifica un test existente para que pase un cambio**: si falla, el cambio está mal o es una decisión del
  Tech Lead (`.ai/WORKFLOW.md §Un test existente tendría que cambiar`). Nunca un `it.skip` condicional; para retirar
  cobertura, `it.todo` con el motivo, y se nombra en el reporte.

---

## 2. En el dispositivo

Lo que Jest no ve se comprueba en un teléfono o en un emulador, no en una casilla de la fase: se prueba con
`/test-epic <NN-slug>` cuando la épica cierra (y lo que un servidor sin KVM no puede correr, como el emulador de Android,
se declara en RESULTADOS como «No verificado aquí: <qué>», con fila de BACKLOG):

- el aspecto en claro y en oscuro, y el cambio de modo en caliente;
- Android **y** iOS cuando la fase toca algo propio de una plataforma (`Platform.select`, un `.ios.tsx`);
- VoiceOver o TalkBack (marcados como `(opcional — Omitir)` desde el inicio de `/test-epic`), el texto grande del sistema y
  las áreas táctiles, si la fase toca una pantalla;
- un enlace universal o de app, si la fase lo crea.

`/test-epic` anota en qué dispositivo y con qué build (Expo Go, un development build o el perfil `preview`), y comprueba
antes de arrancar en local:

- **Expo Go vs development build:** revisa `package.json`, `app.config.*` y el diff de la épica para detectar módulos
  nativos o plugins incompatibles con Expo Go; si los hay, avisa desde el inicio y pide un `development build` (o `preview`).
- **Red local con la API:** al probar en un teléfono físico contra una API local, verifica la misma Wi-Fi, elige la IP de
  LAN real (evitando interfaces virtuales como Docker o Tailscale), abre el puerto en el cortafuegos (p. ej.
  `ufw allow 8000`) o usa `adb reverse` por USB en Android, y comprueba que `EXPO_PUBLIC_API_URL` incluye el prefijo de ruta
  esperado (p. ej. termina en `/api`).
