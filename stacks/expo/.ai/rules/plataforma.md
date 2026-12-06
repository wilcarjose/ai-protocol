# Reglas de la plataforma — app Expo

> Lo que hace que la app se sienta nativa en Android y en iOS, y cómo llega a los teléfonos. Es un tema de
> `.ai/RULES.md §Reglas por tema`: tan innegociable como el núcleo, del kit `ai-protocol` y actualizado por
> `install.sh --upgrade`.

---

## 1. Navegación y pantallas

- **Expo Router**, con un grupo por zona: `(auth)` en una pila y `(panel)` con pestañas abajo; el selector de espacio,
  en la cabecera. Una pantalla nueva es un archivo de `src/app/` que sólo compone; los proveedores (sesión, tema,
  idioma, consultas, *safe area*, avisos y el `PortalHost` de los diálogos) van en el layout raíz, una vez.
- **Cada ruta exporta su `ErrorBoundary`**, que pinta el error con un texto traducido y un reintento.
- **Una hoja (`presentation: "formSheet"`) que es la única ruta de su carpeta** forma su propia pila: abierta de
  entrada (un enlace, un test) se pinta como tarjeta y Expo Router avisa; con la pantalla que la abre debajo, el uso
  normal, es una hoja. El `unstable_settings.anchor` que pide el aviso sólo vale si esa pila tiene la de debajo.
- **Lo nativo de cada plataforma se respeta:** el gesto de volver atrás funciona en toda pila; el contenido respeta
  las *safe areas*; el teclado no tapa el campo activo (`KeyboardAvoidingView` o el *inset* del teclado) y se cierra
  al pulsar fuera; lo que se refresca, con *pull to refresh*; los hápticos (`expo-haptics`) sólo donde aportan
  (confirmar una acción, un error).
- **Toda pantalla con datos tiene sus cuatro estados**: cargando (un *skeleton*, no un spinner a pantalla completa),
  vacío, error (con reintento) y sin conexión (dicho con claridad y con reintento). Un aviso confirma una mutación; una
  acción destructiva pide confirmación con su diálogo (`.ai/rules/arquitectura.md §Estilos y tema`).

---

## 2. Enlaces

- Los enlaces que el backend manda por correo (recuperar la contraseña, aceptar una invitación) abren la app con
  **universal links (iOS) y app links (Android)** sobre el dominio de la web, y cada uno tiene su ruta en Expo Router
  con sus parámetros validados con Zod. El esquema propio de la app sólo es respaldo.
- La configuración (`associatedDomains`, `intentFilters`) es de `app.json`/`app.config.*`; los archivos que los
  validan (`apple-app-site-association`, `assetlinks.json`) los sirve la web: si faltan, es un traspaso.
- Un enlace que llega sin sesión guarda su destino, pasa por el inicio de sesión y vuelve a él.

---

## 3. Permisos del sistema

- Un permiso (cámara, ubicación, notificaciones…) **se pide al usarlo**, nunca al arrancar, y la app sigue
  funcionando si se deniega: dice qué no puede hacer y cómo activarlo en los ajustes.
- Su texto (los `NSUsageDescription` de iOS) va en la configuración, traducido a los idiomas del proyecto.
- Un permiso nuevo es una zona sensible (`.ai/RULES.md §Zonas sensibles`): la fase lo nombra.

---

## 4. Configuración y secretos

- La configuración de Expo es la fuente de lo nativo (CNG): `android/` e `ios/` se generan y no se versionan. Lleva
  `platforms: ["ios", "android"]`, sin web; el gate «config» lo comprueba.
- **Todo lo que llega al bundle es público**: `EXPO_PUBLIC_*`, la configuración y `extra`. Ahí van URLs e
  identificadores, nunca un secreto. Los secretos de los builds (tokens de subida, claves de firma) son variables de
  entorno de EAS, y los certificados y las claves de firma, credenciales de EAS: ninguno entra en el repo.
- Una variable nueva se anota en `docs/runbooks/release.md` (dónde se define en EAS y para qué perfil).

---

## 5. Entrega

- **EAS Build, EAS Update y EAS Submit**, con los perfiles de `eas.json`: `development` (development build),
  `preview` (para probar en el equipo) y `production` (las tiendas), cada uno con su canal de EAS Update. El de
  `development` necesita `expo-dev-client`, que se instala la primera vez que se usa (`.ai/WORKFLOW.md §Dependencia
  nueva`).
- **`runtimeVersion` con la política `fingerprint`**: una actualización OTA sólo llega a un binario con el mismo
  código nativo. Lo que cambia lo nativo (un paquete con código nativo, un plugin, un permiso) necesita un build
  nuevo, y la fase lo anota en `docs/runbooks/release.md`.
- **El build nativo** de Android y de iOS corre en EAS cada lunes sobre `main`, a mano y antes de publicar
  (`.github/workflows/eas-build.yml`, con el secreto `EXPO_TOKEN`). Encola los builds del perfil `preview` y no los
  espera: el resultado se mira en EAS. `bin/verify.sh` sólo exporta el JS de cada plataforma.
- **La sesión de IA no publica**: `eas build`, `eas update` y `eas submit` gastan builds o llegan a los usuarios, y
  los lanza la persona (`.claude/settings.json` los deniega). La fase deja en `docs/runbooks/release.md` la orden
  exacta y el perfil.
- La versión de la app (la que ve la tienda) la sube quien publica, no una fase de código.

---

## 6. Errores y logs

- **Un logger del proyecto es la única puerta**, con los mismos eventos que la web (`api.request.failed` con `path`
  y `code`). Nunca un token, una cabecera de autenticación ni un dato personal (correo, nombre, teléfono) en un
  evento.
- Los errores de render los atrapa el `ErrorBoundary` de su ruta (§1) y dejan su evento en el logger. Dónde acaban
  los logs: `.ai/project/CROSS-CUTTING.md §Observabilidad`.
