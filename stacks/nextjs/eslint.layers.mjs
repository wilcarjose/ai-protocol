// eslint.layers.mjs — las reglas del kit que aplica el linter: la de capas de .ai/RULES.md §Estructura y regla de
// dependencias, la de los textos, los colores y la accesibilidad de .ai/rules/arquitectura.md, y las de la lista negra
// que se pueden comprobar (.ai/RULES.md §Lista negra).
//
// Es del kit ai-protocol: la actualiza install.sh --upgrade y una fase no la cambia (.ai/WORKFLOW.md §Archivos del
// protocolo). eslint.config.mjs, que es del proyecto, la importa; el gate «capas» de bin/verify.sh comprueba que
// sigue activa.
//
//   app  →  features  →  entities  →  shared
//
// - Cada capa importa sólo de las de su derecha, y dentro de sí misma.
// - Una feature no importa de otra feature, ni una entidad de otra entidad.
// - Entre carpetas se entra por su index.ts: nadie importa de las tripas de otra.
// - shared/ son segmentos (api/, ui/, lib/, config/…) que se importan entre sí, también por su index.ts.
//
// El alias «@/…» de tsconfig.json se resuelve con eslint-import-resolver-typescript; sin él, los imports con alias
// no se clasificarían y la regla no los vería.
import boundaries from "eslint-plugin-boundaries";

// La entrada de cada carpeta, relativa a ella.
const ENTRY = "index.{ts,tsx}";

const layers = [
  {
    files: ["src/**/*.{js,jsx,mjs,ts,tsx}"],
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
  },
];

const SOURCES = ["src/**/*.{js,jsx,mjs,ts,tsx}"];
const COMPONENTS = ["src/**/*.{jsx,tsx}"];
const TESTS = ["src/**/*.test.{ts,tsx,js,jsx,mjs}"];

// La lista negra que el linter ve: depurar con console (salvo el logger del proyecto, la única puerta de los logs),
// fetch fuera de src/shared/api/ y el almacenamiento del navegador. En flat config, un bloque posterior REEMPLAZA las
// opciones de la misma regla: por eso «no-restricted-globals» se declara entera en cada bloque, sin solaparse (uno para
// src/ sin la api, con fetch; otro sólo para la api, sin fetch).
const STORAGE = [
  { name: "localStorage", message: "el almacenamiento del navegador no guarda sesión ni datos: .ai/RULES.md §Lista negra" },
  { name: "sessionStorage", message: "el almacenamiento del navegador no guarda sesión ni datos: .ai/RULES.md §Lista negra" },
];
const FETCH = { name: "fetch", message: "fetch sólo vive en src/shared/api/: .ai/RULES.md §Lista negra" };

const blacklist = [
  {
    files: SOURCES,
    ignores: ["src/shared/**/logger.{ts,tsx}", ...TESTS],
    rules: { "no-console": 2 },
  },
  {
    files: SOURCES,
    ignores: ["src/shared/api/**", ...TESTS],
    rules: { "no-restricted-globals": [2, FETCH, ...STORAGE] },
  },
  {
    files: ["src/shared/api/**/*.{js,jsx,mjs,ts,tsx}"],
    ignores: TESTS,
    rules: { "no-restricted-globals": [2, ...STORAGE] },
  },
  {
    files: SOURCES,
    ignores: TESTS,
    rules: {
      "no-restricted-properties": [
        2,
        { object: "window", property: "localStorage", message: STORAGE[0].message },
        { object: "window", property: "sessionStorage", message: STORAGE[1].message },
      ],
    },
  },
];

// Los colores de la paleta y los valores de color en className, en una plantilla o en cn()/cva(): un color se pide por
// su token (.ai/rules/arquitectura.md §Estilos y tema). Un Literal trae el className entero («flex text-white»), así
// que la clase se busca entre fronteras de token, no con ^…$. La opacidad lleva «/», y una regex de un selector de
// esquery acaba en la primera barra: se escribe con \u002F, que RegExp lee como «/».
const PALETTE = new RegExp(
  String.raw`(?:^|\s)(?:[^\s]*:)?(?:bg|text|border(?:-[trblxyse])?|ring|ring-offset|outline|shadow|inset-shadow|drop-shadow|fill|stroke|divide|placeholder|decoration|accent|caret|from|via|to)-(?:slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose|black|white)(?:-[0-9]+)?(?:\u002F[0-9]+)?(?=$|\s)`,
).source;
const RAW = new RegExp(String.raw`\[(?:#|rgba?\(|hsla?\(|hwb\(|oklch\(|oklab\(|lab\(|lch\(|color\()`).source;

const IN_CLASS = "JSXAttribute[name.name=/className$/]";
const IN_CALL = "CallExpression[callee.name=/^(cn|cva)$/]";
const colorSelectors = (regex, message) =>
  [IN_CLASS, IN_CALL].flatMap((scope) => [
    { selector: `${scope} Literal[value=/${regex}/]`, message },
    { selector: `${scope} TemplateElement[value.raw=/${regex}/]`, message },
  ]);

// La accesibilidad del conjunto «recommended» de eslint-plugin-jsx-a11y, como error y por nombre: su plugin lo registra
// eslint-config-next, que eslint.config.mjs carga, y importarlo aquí fallaría con pnpm estricto. Sólo la severidad: si el
// proyecto ya trae el conjunto con sus opciones, se conservan.
const A11Y = [
  "alt-text", "anchor-has-content", "anchor-is-valid", "aria-activedescendant-has-tabindex", "aria-props",
  "aria-proptypes", "aria-role", "aria-unsupported-elements", "autocomplete-valid", "click-events-have-key-events",
  "heading-has-content", "html-has-lang", "iframe-has-title", "img-redundant-alt", "interactive-supports-focus",
  "label-has-associated-control", "media-has-caption", "mouse-events-have-key-events", "no-access-key", "no-autofocus",
  "no-distracting-elements", "no-interactive-element-to-noninteractive-role", "no-noninteractive-element-interactions",
  "no-noninteractive-element-to-interactive-role", "no-noninteractive-tabindex", "no-redundant-roles",
  "no-static-element-interactions", "role-has-required-aria-props", "role-supports-aria-props", "scope", "tabindex-no-positive",
];

// Los textos: cero texto escrito a mano en el JSX de src/, aunque el proyecto tenga un solo idioma. Con noStrings,
// react/jsx-no-literals rechaza el texto entre etiquetas, también entre llaves, en una plantilla o concatenado; con
// ignoreProps, no mira las props (className, data-testid…). Los tests quedan fuera. Su plugin, «react», lo registra
// eslint-config-next, que eslint.config.mjs carga, para todos los .jsx y .tsx.
const components = [
  {
    files: COMPONENTS,
    ignores: TESTS,
    rules: {
      "react/jsx-no-literals": [2, { noStrings: true, ignoreProps: true }],
      ...Object.fromEntries(A11Y.map((name) => [`jsx-a11y/${name}`, 2])),
    },
  },
  // La salida de shadcn (src/shared/ui/) trae sus colores: es la excepción de .ai/rules/arquitectura.md §Estilos y tema.
  {
    files: COMPONENTS,
    ignores: ["src/shared/ui/**", ...TESTS],
    rules: {
      "no-restricted-syntax": [
        2,
        ...colorSelectors(PALETTE, "un color de la paleta: pide su token (.ai/rules/arquitectura.md §Estilos y tema)"),
        ...colorSelectors(RAW, "un valor de color: pide su token (.ai/rules/arquitectura.md §Estilos y tema)"),
      ],
    },
  },
];

const rules = [...layers, ...blacklist, ...components];

export default rules;
