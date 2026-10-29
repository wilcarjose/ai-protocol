import { expect, test } from "@jest/globals";
import { render, screen } from "@testing-library/react-native";
import { Demo } from "@/features/demo";
import { messages } from "@/shared/i18n";

test("the demo component shows its text from the translations", async () => {
  await render(<Demo />);
  expect(screen.getByText(messages.home.title)).toBeTruthy();
});
