// jest.setup.ts — what the native modules need to load in Jest (.ai/rules/tests.md §Tests).
//
// It belongs to the project: install.sh creates it when missing and --upgrade leaves it alone. Jest hoists the
// jest.mock above the imports: Reanimated loads with worklets already mocked.
import "react-native-gesture-handler/jestSetup";

import { jest } from "@jest/globals";
import { setUpTests } from "react-native-reanimated";

jest.mock("react-native-worklets", () => jest.requireActual("react-native-worklets/src/mock"));
setUpTests();
