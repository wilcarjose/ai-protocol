// vitest.config.mts — the unit tests (.ai/rules/tests.md). It belongs to the project: install.sh creates it when
// missing.
//
// e2e/ belongs to Playwright: Vitest does not walk it.
import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

export default defineConfig({
  resolve: {
    alias: { "@": fileURLToPath(new URL("./src", import.meta.url)) },
  },
  test: {
    include: ["tests/**/*.test.{ts,tsx}", "src/**/*.test.{ts,tsx}"],
    exclude: ["e2e/**", "node_modules/**"],
    // next-intl imports "next/server" and "next/navigation" without their extension, which Node cannot resolve when
    // Vitest leaves the package outside its bundle; inlined, Vite resolves them as Next's build does
    // (.ai/rules/tests.md §Tests). Without next-intl installed, the entry does nothing.
    server: { deps: { inline: ["next-intl"] } },
  },
});
