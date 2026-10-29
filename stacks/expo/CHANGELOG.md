# Changelog — expo

El stack Expo: lo que añade al núcleo. Versiones con [SemVer](https://semver.org/lang/es/) y etiqueta
`expo-vX.Y.Z` (README.md §Versiones y etiquetas). Lo más reciente, arriba.

## Sin publicar

Compatible con el núcleo `>=2.29.0 <3.0.0`. La primera versión del stack (`docs/plan-1e.md`): una sola app Expo para
Android e iOS que habla directamente con la API.

### Añadido

- `.ai/RULES.md` y `.ai/rules/` (`arquitectura.md`, `contrato.md`, `plataforma.md` y `tests.md`): Expo Router con
  las capas de la web, Uniwind con React Native Reusables y los tokens de la web, TanStack Query, react-hook-form con
  Zod, i18next, el token en `expo-secure-store`, el cliente de `openapi-fetch` sin BFF, la accesibilidad, el
  rendimiento, los enlaces, los permisos y la entrega con EAS (sin publicar desde una sesión de IA).
- `bin/verify.sh`, con sus gates: los del núcleo, «contrato», «tipos» (los tipos de Uniwind y `tsc`), «estilo»
  (ESLint y Prettier), «capas», «supresiones», «config» (sólo Android e iOS; `fingerprint` con EAS Update),
  «dependencias» (`npm audit` con los avisos aceptados de `AUDIT_ALLOW`, `expo install --check` y ningún rango en
  `package.json`), «tests» (Jest) y «build» (`expo export` de Android y de iOS a la vez, con `BUNDLE_MAX_KB`).
- `eslint.layers.mjs`: la regla de capas, los textos en el JSX, los colores crudos en `className` y en un
  `StyleSheet`, un elemento que se pulsa sin rol, una imagen sin etiqueta, una lista en `ScrollView` con `map`,
  `console`, `fetch` fuera de `src/shared/api/` y AsyncStorage.
- `bin/contract.sh`, las plantillas de épica y de fase, `.claude/settings.json` (deniega `eas build`, `eas update`,
  `eas submit` y leer las credenciales de firma) y `.github/workflows/verify.yml` (cada lunes y a mano).
- Semillas: `.ai/project/verify.conf` (con `AUDIT_ALLOW`, `BUNDLE_MAX_KB`, `UNIWIND_CSS` y `UNIWIND_DTS`),
  `docs/README.md`, `docs/contract/openapi.json`, `docs/vendor/INDEX.md` y `src/shared/api/schema.d.ts`.
