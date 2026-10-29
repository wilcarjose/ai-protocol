// jest.config.js — Jest with jest-expo (.ai/rules/tests.md §Tests).
//
// It belongs to the project: install.sh creates it when missing and --upgrade leaves it alone. Tests live in tests/
// or next to the code.
module.exports = {
  preset: "jest-expo",
  // Reanimated fails on import without its resolver; jest.setup.ts does the rest.
  resolver: "react-native-reanimated/jest/resolver",
  testMatch: ["<rootDir>/{src,tests}/**/*.test.{ts,tsx}"],
  setupFilesAfterEnv: ["<rootDir>/jest.setup.ts"],
  // lucide-react-native publishes ESM as .mjs for react-native; Jest loads its CommonJS build.
  moduleNameMapper: {
    "^lucide-react-native$": "<rootDir>/node_modules/lucide-react-native/dist/cjs/lucide-react-native.js",
  },
  // The packages that publish untranspiled ESM, which Jest has to compile.
  transformIgnorePatterns: [
    "node_modules/(?!((jest-)?react-native|@react-native(-community)?)|expo(nent)?|@expo(nent)?/.*|expo-router|react-navigation|@react-navigation/.*|uniwind|@rn-primitives/.*|react-native-svg|sonner-native)",
  ],
};
