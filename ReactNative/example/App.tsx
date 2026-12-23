import React, { useState } from "react";
import { Pressable, StatusBar, StyleSheet, Text, TextInput, View } from "react-native";
import { SafeAreaProvider, SafeAreaView, initialWindowMetrics } from "react-native-safe-area-context";
import { Canvas, Circle } from "@shopify/react-native-skia";
import { PeelButton, type PeelPhase, type PeelTab } from "react-native-peel-button";

const hints = {
  attached: "Drag the tab down or tap the button.",
  partial: "Pull the loose film down to peel it off.",
  detached: "Tap ↺ to replace the film.",
};
const labels = { Save: "Saved", Copy: "Copied", Send: "Sent" };

function Choice<T extends string>({
  name,
  options,
  value,
  update,
}: {
  name: string;
  options: T[];
  value: T;
  update: (choice: T) => void;
}) {
  return (
    <View style={styles.row}>
      <Text style={styles.label}>{name}</Text>
      <View style={styles.choices}>
        {options.map((item) => (
          <Pressable
            key={item}
            accessibilityRole="radio"
            accessibilityState={{ checked: value === item }}
            hitSlop={{ top: 5, bottom: 5 }}
            onPress={() => update(item)}
            style={[styles.choice, item === value && styles.selected]}
          >
            <Text style={styles.option}>{item}</Text>
          </Pressable>
        ))}
      </View>
    </View>
  );
}

const Grid = React.memo(function Grid() {
  const [size, setSize] = useState({ width: 0, height: 0 });
  const dots = [];
  for (let i = 0; i < size.width / 22; i++) {
    for (let y = 8; y < size.height; y += 22) {
      dots.push(
        <Circle
          key={i + "-" + y}
          cx={i * 22 + 10}
          cy={y}
          r={1}
          color="white"
          opacity={0.105 * Math.sin((Math.PI * y) / size.height)}
        />,
      );
    }
  }
  return (
    <View
      pointerEvents="none"
      onLayout={(e) => setSize(e.nativeEvent.layout)}
      style={StyleSheet.absoluteFill}
    >
      <Canvas style={StyleSheet.absoluteFill}>{dots}</Canvas>
    </View>
  );
});

export default function App() {
  const [finish, setFinish] = useState<"Clear" | "Blur" | "Color">("Clear");
  const [hex, setHex] = useState("FF7043");
  const [tab, setTab] = useState<PeelTab>("right");
  const [edge, setEdge] = useState<"lined" | "plain">("lined");
  const [label, setLabel] = useState<keyof typeof labels>("Save");
  const [generation, reset] = useState(0);
  const [phase, setPhase] = useState<PeelPhase>("attached");
  return (
    <SafeAreaProvider initialMetrics={initialWindowMetrics}>
      <SafeAreaView style={styles.screen}>
        <StatusBar barStyle="light-content" />
        <View style={StyleSheet.absoluteFill}>
          <Grid />
          <PeelButton
            material={finish === "Blur" ? "blurred" : finish === "Color" ? `#${hex}` : "transparent"}
            label={label}
            done={labels[label]}
            tab={tab}
            edge={edge}
            resetKey={generation}
            onPhaseChange={setPhase}
            style={{ flex: 1 }}
          />
        </View>
        <View style={styles.header}>
          <Text style={styles.title}>Peel button</Text>
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Start again"
            style={styles.reset}
            onPress={() => reset((n) => n + 1)}
          >
            <Text style={styles.arrow}>↺</Text>
          </Pressable>
        </View>
        <View style={{ flex: 1 }} pointerEvents="none" />
        <Text accessibilityLiveRegion="polite" style={styles.hint}>
          {hints[phase]}
        </Text>
        <View style={styles.panel}>
          <Choice
            name="Material"
            options={["Clear", "Blur", "Color"] as const}
            value={finish}
            update={(choice) => {
              setFinish(choice);
              if (phase === "detached") reset((n) => n + 1);
            }}
          />
          {finish === "Color" && (
            <View style={styles.row}>
              <Text style={styles.label}>Hex color</Text>
              <Text style={styles.option}>#</Text>
              <TextInput
                accessibilityLabel="Hex color"
                style={[styles.option, { width: 78, padding: 4, textTransform: "uppercase" }]}
                autoCapitalize="characters"
                autoCorrect={false}
                value={hex}
                onChangeText={(text) => setHex(text.replace(/[^a-f0-9]/gi, "").slice(0, 6))}
              />
            </View>
          )}
          <Choice
            name="Label"
            options={["Save", "Copy", "Send"] as const}
            value={label}
            update={setLabel}
          />
          <Choice name="Pull tab" options={["left", "right"] as const} value={tab} update={setTab} />
          <Choice name="Edge" options={["lined", "plain"] as const} value={edge} update={setEdge} />
        </View>
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: "#131315" },
  header: {
    flexDirection: "row",
    alignItems: "center",
    gap: 16,
    marginHorizontal: 22,
    marginVertical: 12,
  },
  title: { fontSize: 33, fontWeight: "800", letterSpacing: -1, color: "white" },
  reset: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: "#29292d",
    alignItems: "center",
    justifyContent: "center",
  },
  arrow: { fontSize: 26, color: "white", lineHeight: 32 },
  hint: { color: "#aeafb7", fontSize: 15, fontWeight: "500", margin: 18, textAlign: "center" },
  panel: {
    marginHorizontal: 18,
    marginBottom: 16,
    paddingHorizontal: 16,
    backgroundColor: "#222225",
    borderRadius: 24,
  },
  row: { height: 56, flexDirection: "row", alignItems: "center", justifyContent: "space-between" },
  label: { flex: 1, fontSize: 16, color: "white", fontWeight: "500" },
  choices: {
    width: "64%",
    padding: 3,
    backgroundColor: "#35353b",
    borderRadius: 18,
    flexDirection: "row",
  },
  choice: { flex: 1, height: 30, alignItems: "center", justifyContent: "center", borderRadius: 15 },
  selected: { backgroundColor: "#686870" },
  option: { fontWeight: "500", fontSize: 14, color: "white", textTransform: "capitalize" },
});
