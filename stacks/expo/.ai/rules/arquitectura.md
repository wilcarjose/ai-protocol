# Reglas de arquitectura — app Expo

> Dónde vive cada estado y cómo se escribe cada componente. Es un tema de `.ai/RULES.md §Reglas por tema`: tan
> innegociable como el núcleo, del kit `ai-protocol` y actualizado por `install.sh --upgrade`.

---

## 1. Estado

| Tipo de estado | Herramienta | Dónde vive |
|---|---|---|
| Datos del servidor | TanStack Query, con el cliente único | `src/features/<dominio>/api/` y `model/` |
| Formulario | react-hook-form con `zodResolver` | `src/features/<dominio>/` |
| Parámetros de la ruta o de un enlace | `useLocalSearchParams`, validados con Zod | la pantalla |
| Sesión y token | `expo-secure-store`, nunca AsyncStorage ni un log | `src/shared/` |
| Preferencias (tema, idioma, último espacio) | `expo-sqlite/kv-store`, que se lee sin esperar | `src/shared/` |
| Estado efímero de un componente | `useState` | el propio componente |

- **Lo que es del servidor no se copia a un estado global**: se pide con TanStack Query y se invalida tras la
  mutación que lo cambia. El reintento y el estado sin conexión los lleva su `onlineManager`, conectado a la red, y
  su `focusManager`, a `AppState`.
- **Una consulta de datos de la persona se apaga al terminar la sesión** (`enabled: status === "signedIn"`):
  `signOut` vacía la caché, y una consulta aún montada se vuelve a pedir con el token muerto (un 401).
- **Un componente que observa la consulta que ya observa la pantalla se monta con ella**, no al llegar los datos: con
  `staleTime` 0, un observador nuevo la vuelve a pedir. Si la pantalla ya tiene el dato, se lo pasa como prop.
- **Un formulario valida con el mismo esquema Zod** que describe su entrada. Un 422 del backend se pinta por campo con
  `setError` y el `detail` literal (`.ai/rules/contrato.md §Los errores son datos`).
- **Las preferencias se leen antes del primer render**, con la API síncrona, para que el tema no parpadee.

---

## 2. Componentes, textos e identificadores

- **Un componente de presentación renderiza**: recibe datos y callbacks. Prohibido dentro: red, almacenamiento,
  `Linking` y cálculos de negocio. **Una ruta de `src/app/` compone** la pantalla con lo que exportan las features.
- **Cero texto visible escrito a mano en JSX**, aunque el proyecto tenga un solo idioma: toda cadena que ve o que
  oye el usuario, también la de `accessibilityLabel`, `accessibilityHint`, `placeholder` y los títulos de las
  pantallas y de las pestañas, pasa por las traducciones, y una clave nueva se añade a **todos** los idiomas a la
  vez. Los idiomas, la librería y dónde viven los mensajes: `.ai/project/CROSS-CUTTING.md §Idiomas`.
  `react/jsx-no-literals`, en `eslint.layers.mjs`, rechaza el texto entre etiquetas en `src/`, salvo en los tests; el
  de las props y las constantes lo comprueba el revisor.
- **La única excepción es un impacto de rendimiento medido.** La fase la autoriza por escrito, con su medición
  (`.ai/WORKFLOW.md §Obediencia arquitectónica`), y el código la declara en su línea, con la fase como motivo:
  `eslint-disable-next-line react/jsx-no-literals -- .ai/epics/<NN-slug>/phase-<FF>.md`.
- **Todo elemento interactivo lleva `testID`** con el formato `<dominio>-<elemento>[-<variante>]`, en kebab-case y
  en inglés (`auth-login-email`, `orders-row-${id}`). Cambiar uno rompe sus tests: se cambian en el mismo commit o no
  se cambia.

| Elemento | Formato | Ejemplo |
|---|---|---|
| Carpeta de dominio | kebab-case | `features/order-history/` |
| Componente | PascalCase, archivo igual al export, en `ui/` | `OrderCard.tsx` |
| Ruta de Expo Router | kebab-case y en inglés, como su URL | `app/(panel)/order-history.tsx` |
| Hook | `use` + PascalCase | `useCreateOrder` |
| Esquema Zod | camelCase + `Schema` | `orderSchema` |
| Tipo derivado | PascalCase, sin sufijo | `type Order = z.infer<typeof orderSchema>` |
| Factoría de claves | dominio + `Keys` | `orderKeys` |

---

## 3. Estilos y tema

El aspecto de la app se cambia en un solo sitio, el tema: la hoja global de Uniwind (su `cssEntryFile` en
`metro.config.js`, que es `UNIWIND_CSS` de `.ai/project/verify.conf`). Sus tokens son los de la web hermana, con los
mismos nombres y valores:

- **`@layer theme { :root { @variant light { … } @variant dark { … } } }`** declara los tokens de cada modo: es el
  `:root` y el `.dark` de la hoja de la web, con otro envoltorio. Los dos modos definen los mismos tokens, por su
  función y en inglés (`warning`, no `yellow`): los nombres semánticos de shadcn/ui (`background`, `foreground`,
  `primary`, `muted`, `destructive`… con su `-foreground`), `border`, `input`, `ring`, el radio y las sombras.
- **`@theme inline`** los convierte en utilidades (`--color-primary: var(--primary)`), igual que en la web. Las
  fuentes no: en la app son las que carga `expo-font`, por su nombre de familia, y un `--font-sans:
  var(--font-sans)` copiado de la web se llama a sí mismo.
- **El modo** es claro, oscuro o el del sistema, con `Uniwind.setTheme`, y se guarda en las preferencias (§1).
- **Cero colores escritos a mano fuera del tema**: ni clases de la paleta (`bg-zinc-800`, `text-white`,
  `shadow-black/5`), ni `#hex`, `rgb()` u `oklch()` en `className`, en un `StyleSheet` o en un estilo en línea. Un
  color, una sombra o un radio se piden por su token (`bg-muted`, `text-primary-foreground`, `rounded-lg`). Lo
  rechaza `eslint.layers.mjs`, también en `src/shared/ui/`.
- **Los componentes son los de React Native Reusables** (su registro de Uniwind), copiados en `src/shared/ui/` por su
  CLI. Lo que genera se queda como lo genera, salvo lo que choca con una regla o un gate, y lo justo: sus colores de
  la paleta pasan a tokens, sus textos a las traducciones, su `^` a la versión exacta y lo que no compila se arregla.
  Cada retoque se declara en el RESULTADO, porque volver a generarlo lo deshace. El código copiado de otro sitio es
  del proyecto: sus colores pasan a tokens al copiarlo.
- **Los avisos** son de `sonner-native` y **los diálogos de confirmación**, el `AlertDialog` de RN Reusables, como en
  la web. Su `AlertDialogAction` y su `AlertDialogCancel` cierran el diálogo antes de su `onPress`: uno que tiene que
  mostrar un fallo (un 422, un 409) o seguir abierto mientras envía lleva `Button` en el pie y su propio estado `open`.

---

## 4. Accesibilidad

El nivel exigido es el de `.ai/project/CROSS-CUTTING.md §Accesibilidad`; esto es lo que vale siempre:

- **Todo lo que se pulsa lleva su rol** (`role` o `accessibilityRole`) y, si no tiene texto, su
  `accessibilityLabel`; lo que cambia de estado, su `accessibilityState` (`disabled`, `selected`, `checked`,
  `expanded`). **Toda imagen lleva etiqueta**, o `accessible={false}` si es decorativa. Las dos cosas las rechaza
  `eslint.layers.mjs`.
- **El área táctil es de 44×44 pt como mínimo**: si lo que se ve es más pequeño, se completa con `hitSlop`.
- **El texto crece con el del sistema** (Dynamic Type en iOS, tamaño de fuente en Android): nunca
  `allowFontScaling={false}` ni alturas fijas que lo corten.
- **El contraste es AA** en los dos modos, y lo da el tema: cada pareja de tokens que se pinta junta tiene su
  medición en la fase que la cambia.
- **VoiceOver y TalkBack** recorren la pantalla en el orden en que se ve, y un diálogo atrapa el foco hasta que se
  cierra. Los tests buscan por rol (`.ai/rules/tests.md §Tests`); el recorrido con el lector, en el dispositivo.

---

## 5. Rendimiento

- **Una lista larga va en `FlashList`**, nunca en un `ScrollView` con `map` (lo rechaza el linter).
- **Las imágenes, con `expo-image`**, con su tamaño y su caché.
- **Las animaciones, con Reanimated** en el hilo de UI; nada de `Animated` de JS para lo que se mueve con el gesto.
- **Nada pesado en el render**: lo que se calcula de los datos, en el `select` de la consulta o fuera del componente.
- **El bundle tiene presupuesto**: el gate «build» mide el de cada plataforma frente a `BUNDLE_MAX_KB` de
  `.ai/project/verify.conf`, que sólo se relaja con una decisión en `.ai/DOMAIN.md`.

---

## 6. Al planificar

Lo que una fase de este stack no ve hasta que ejecuta (`.claude/skills/plan-phase/SKILL.md §Antes de dar el plan por
listo`):

- **El scroll es de la pantalla**, nunca de una sección. Una fase que añade una sección a una pantalla que ya tiene
  otra comprueba si la existente es la pantalla entera (su propio `ScrollView` o un `KeyboardAvoidingView` con
  `flex-1`): si lo es, su archivo va en «Modificar».
- **Un parámetro que se valida con Zod** (un token, un código): la fase dice su forma exacta y si acepta mayúsculas.
