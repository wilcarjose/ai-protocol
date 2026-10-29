// metro.config.js — Expo's Metro config with Uniwind, which compiles the theme stylesheet and the className props.
//
// It belongs to the project: install.sh creates it when missing and --upgrade leaves it alone. cssEntryFile and
// dtsFile are UNIWIND_CSS and UNIWIND_DTS of .ai/project/verify.conf: if one moves, the other moves with it.
const { getDefaultConfig } = require("expo/metro-config");
const { withUniwindConfig } = require("uniwind/metro");

module.exports = withUniwindConfig(getDefaultConfig(__dirname), {
  cssEntryFile: "./src/global.css",
  dtsFile: "./src/uniwind-types.d.ts",
});
