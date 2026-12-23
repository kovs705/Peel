import { useState } from "react";
import { Button, Pressable, Text, View } from "react-native";
import { PeelView } from "react-native-peel-button";

export default function CardExample() {
  const [count, setCount] = useState(0);
  const [reset, setReset] = useState(0);

  return (
    <View style={{ flex: 1, justifyContent: "center", backgroundColor: "#151519" }}>
      <PeelView cornerRadius={20} resetKey={reset} style={{ height: 460 }}>
        <Pressable
          accessibilityRole="button"
          onPress={() => setCount((n) => n + 1)}
          style={{
            width: 240,
            height: 112,
            borderRadius: 20,
            backgroundColor: "#5741C9",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <Text style={{ color: "white", fontSize: 20 }}>Taps · {count}</Text>
        </Pressable>
      </PeelView>
      <Button title="Replace film" onPress={() => setReset((n) => n + 1)} />
    </View>
  );
}
