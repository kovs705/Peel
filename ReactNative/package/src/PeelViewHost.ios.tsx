import React from "react";
import { isRunningInExpoGo, requireNativeView, requireOptionalNativeModule } from "expo";
import { StyleSheet, View, type NativeSyntheticEvent, type ViewProps } from "react-native";
import type { HostProps } from "./PeelView";
import type { PeelPhase, PeelTab } from "./film";

interface OverlayProps extends ViewProps {
  faceWidth: number;
  faceHeight: number;
  cornerRadius: number;
  tabSide: PeelTab;
  resetToken: string;
  material: string;
  onPeelPhase: (e: NativeSyntheticEvent<{ phase: PeelPhase }>) => void;
}

const Overlay = requireOptionalNativeModule("ExpoPeelOverlay")
  ? requireNativeView<OverlayProps>("ExpoPeelOverlay")
  : null;

export function PeelViewHost(props: HostProps) {
  if (!Overlay) {
    if (!isRunningInExpoGo()) throw new Error("Rebuild the iOS app to install ExpoPeelOverlay.");
    const { GLSurface } = require("./PeelButtonGL") as typeof import("./PeelButtonGL");
    return <GLSurface {...props} />;
  }
  const { children, face, style, testID, tab = "right", resetKey, onPhaseChange } = props;
  return (
    <View testID={testID} style={[{ height: 460, alignSelf: "stretch", overflow: "hidden" }, style]}>
      {children}
      {face.width > 0 && face.height > 0 && (
        <Overlay
          style={StyleSheet.absoluteFill}
          faceWidth={face.width}
          faceHeight={face.height}
          cornerRadius={face.cornerRadius}
          tabSide={tab}
          material={props.material ?? "transparent"}
          resetToken={JSON.stringify(resetKey) ?? ""}
          onPeelPhase={({ nativeEvent }) => onPhaseChange?.(nativeEvent.phase)}
        />
      )}
    </View>
  );
}
