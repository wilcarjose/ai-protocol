import { Text, View } from "react-native";
import { messages } from "@/shared/i18n";

// The demo feature's component: its text comes from the translations (.ai/rules/arquitectura.md).
export function Demo() {
  return (
    <View>
      <Text>{messages.home.title}</Text>
    </View>
  );
}
