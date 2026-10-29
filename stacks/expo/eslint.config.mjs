// eslint.config.mjs — the project's ESLint config.
//
// It belongs to the project: install.sh creates it when missing and --upgrade leaves it alone. It may add rules,
// never lower them (.ai/RULES.md §Verificación del stack). The kit's rules come from eslint.layers.mjs and stay: the
// «capas» gate of bin/verify.sh fails if they are no longer active.
import { defineConfig, globalIgnores } from "eslint/config";
import expoConfig from "eslint-config-expo/flat.js";
import layers from "./eslint.layers.mjs";

export default defineConfig([
  expoConfig,
  ...layers,
  globalIgnores(["dist*/**", ".expo/**", "coverage/**", "src/uniwind-types.d.ts"]),
]);
