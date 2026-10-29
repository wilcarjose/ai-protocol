// eslint.layers.mjs — las reglas del kit que aplica el linter: la de capas de .ai/RULES.md §Estructura y regla de
// dependencias, la de los textos, la de los colores y la de la accesibilidad de .ai/rules/arquitectura.md, y las de
// la lista negra que se pueden comprobar (.ai/RULES.md §Lista negra).
//
// Es del kit ai-protocol: la actualiza install.sh --upgrade y una fase no la cambia (.ai/WORKFLOW.md §Archivos del
// protocolo). La configuración de ESLint del proyecto la importa; el gate «capas» de bin/verify.sh comprueba que
// sigue activa.
//
//   app  →  features  →  entities  →  shared
//
// - Cada capa importa sólo de las de su derecha, y dentro de sí misma.
// - Una feature no importa de otra feature, ni una entidad de otra entidad.
// - Entre carpetas se entra por su index.ts: nadie importa de las tripas de otra.
// - shared/ son segmentos (api/, ui/, lib/, i18n/…) que se importan entre sí, también por su index.ts.
//
// El alias «@/…» de tsconfig.json se resuelve con eslint-import-resolver-typescript; sin él, los imports con alias
// no se clasificarían y la regla no los vería. El plugin «react», que usa la regla de los textos, lo registra
// eslint-config-expo.
import boundaries from "eslint-plugin-boundaries";
import betterTailwind from "eslint-plugin-better-tailwindcss";
import reactNative from "eslint-plugin-react-native";

// La entrada de cada carpeta, relativa a ella.
const ENTRY = "index.{ts,tsx}";
const SOURCES = ["src/**/*.{js,jsx,mjs,ts,tsx}"];
const COMPONENTS = ["src/**/*.{jsx,tsx}"];
const TESTS = ["src/**/*.test.{ts,tsx}"];

const layers = {
  files: SOURCES,
  plugins: { boundaries },
  settings: {
    "import/resolver": { typescript: { alwaysTryTypes: true }, node: true },
    "boundaries/elements": [
      { type: "app", pattern: "src/app" },
      { type: "feature", pattern: "src/features/*", capture: ["feature"] },
      { type: "entity", pattern: "src/entities/*", capture: ["entity"] },
      { type: "shared", pattern: "src/shared/*", capture: ["segment"] },
    ],
  },
  rules: {
    // Una sola regla: lo que no permite una política, se prohíbe. Hacia otra carpeta, sólo su index.
    "boundaries/dependencies": [
      2,
      {
        default: "disallow",
        message:
          "rompe la regla de capas (app → features → entities → shared; entre carpetas, por su index.ts): .ai/RULES.md §Estructura y regla de dependencias",
        policies: [
          { allow: { dependency: { relationship: { to: "internal" } } } },
          { from: { element: { type: "app" } }, allow: { to: { element: { types: "{feature,entity,shared}", fileInternalPath: ENTRY } } } },
          { from: { element: { type: "feature" } }, allow: { to: { element: { types: "{entity,shared}", fileInternalPath: ENTRY } } } },
          { from: { element: { type: "entity" } }, allow: { to: { element: { type: "shared", fileInternalPath: ENTRY } } } },
          { from: { element: { type: "shared" } }, allow: { to: { element: { type: "shared", fileInternalPath: ENTRY } } } },
        ],
      },
    ],
  },
};

// La lista negra que el linter ve: depurar con console (salvo el logger del proyecto, la única puerta de los logs),
// fetch fuera de src/shared/api/ y AsyncStorage, que no cifra ni lee sin esperar.
const blacklist = [
  {
    files: SOURCES,
    ignores: ["src/shared/**/logger.{ts,tsx}"],
    rules: { "no-console": 2 },
  },
  {
    files: SOURCES,
    ignores: ["src/shared/api/**"],
    rules: {
      "no-restricted-globals": [2, { name: "fetch", message: "fetch sólo vive en src/shared/api/: .ai/RULES.md §Una sola capa HTTP" }],
    },
  },
  {
    files: SOURCES,
    rules: {
      "no-restricted-imports": [
        2,
        {
          paths: [
            {
              name: "@react-native-async-storage/async-storage",
              message: "el token va en expo-secure-store y las preferencias en expo-sqlite/kv-store: .ai/rules/arquitectura.md §Estado",
            },
          ],
        },
      ],
    },
  },
];

// Los colores de la paleta y los valores de color, en className o en un StyleSheet: un color se pide por su token
// (.ai/rules/arquitectura.md §Estilos y tema).
const PALETTE =
  "^(.*:)?(bg|text|border(-[trblxyse])?|ring|ring-offset|outline|shadow|inset-shadow|drop-shadow|fill|stroke|divide|placeholder|decoration|accent|caret|from|via|to)-(slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose|black|white)(-[0-9]+)?(/[0-9]+)?$";
const RAW = "\\[(#|rgba?\\(|hsla?\\(|hwb\\(|oklch\\(|oklab\\(|lab\\(|lch\\(|color\\()";

// La accesibilidad que se ve en el código (.ai/rules/arquitectura.md §Accesibilidad), y una lista larga sin
// virtualizar (§Rendimiento). Van juntas: «no-restricted-syntax» es una sola regla, y otro bloque la sustituiría.
const SYNTAX = [
  {
    selector:
      "JSXOpeningElement[name.name=/^(Pressable|TouchableOpacity|TouchableHighlight|TouchableWithoutFeedback|TouchableNativeFeedback)$/]:not(:has(JSXAttribute[name.name=/^(accessibilityRole|role)$/]))",
    message: "un elemento que se pulsa lleva su rol (role o accessibilityRole): .ai/rules/arquitectura.md §Accesibilidad",
  },
  {
    selector:
      "JSXOpeningElement[name.name='Image']:not(:has(JSXAttribute[name.name=/^(alt|accessibilityLabel|aria-label|accessible|aria-hidden)$/]))",
    message: "una imagen lleva su etiqueta, o accessible={false} si es decorativa: .ai/rules/arquitectura.md §Accesibilidad",
  },
  {
    selector: "JSXElement[openingElement.name.name='ScrollView'] > JSXExpressionContainer > CallExpression[callee.property.name='map']",
    message: "una lista va en FlashList, no en un ScrollView con map: .ai/rules/arquitectura.md §Rendimiento",
  },
];

const components = {
  files: COMPONENTS,
  ignores: TESTS,
  plugins: { "better-tailwindcss": betterTailwind, "react-native": reactNative },
  settings: { "better-tailwindcss": { attributes: ["className", ".*ClassName"], callees: ["cn", "cva"] } },
  rules: {
    // Cero texto escrito a mano en el JSX: con noStrings, también entre llaves, en una plantilla o concatenado; con
    // ignoreProps, no mira las props (className, testID…).
    "react/jsx-no-literals": [2, { noStrings: true, ignoreProps: true }],
    "better-tailwindcss/no-restricted-classes": [
      2,
      {
        restrict: [
          { pattern: PALETTE, message: "un color de la paleta: pide su token (.ai/rules/arquitectura.md §Estilos y tema)" },
          { pattern: RAW, message: "un valor de color: pide su token (.ai/rules/arquitectura.md §Estilos y tema)" },
        ],
      },
    ],
    "react-native/no-color-literals": 2,
    "no-restricted-syntax": [2, ...SYNTAX],
  },
};

const rules = [layers, ...blacklist, components];

export default rules;
