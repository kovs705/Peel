import React from "react";
import { isRunningInExpoGo, requireNativeView, requireOptionalNativeModule } from "expo";
import type { NativeSyntheticEvent, ViewProps } from "react-native";
import type { PeelPhase } from "./film";
import type { PeelButtonProps } from "./PeelButtonGL";

export type { PeelButtonProps };

interface NativeProps extends ViewProps {
  buttonLabel: string;
  doneLabel: string;
  tabSide: "left" | "right";
  edgeStyle: "lined" | "plain";
  resetToken: string;
  material: string;
  isDisabled: boolean;
  handlesPress: boolean;
  onPeelPress?: () => void;
  onPeelPhase: (event: NativeSyntheticEvent<{ phase: PeelPhase }>) => void;
}

// Expo Go cannot load third-party Swift modules. Keep its existing preview usable.
const NativeButton = requireOptionalNativeModule("ExpoPeel")
  ? requireNativeView<NativeProps>("ExpoPeel")
  : null;

export function PeelButton(props: PeelButtonProps) {
  if (!NativeButton) {
    if (!isRunningInExpoGo()) {
      throw new Error(
        "ExpoPeel is missing. Rebuild the iOS app after installing react-native-peel-button.",
      );
    }
    const { PeelButton: PreviewButton } = require("./PeelButtonGL") as typeof import("./PeelButtonGL");
    return <PreviewButton {...props} />;
  }
  const { label = "Save", done = "Saved", tab = "right", edge = "lined", disabled = false } = props;
  return (
    <NativeButton
      style={[{ height: 460, alignSelf: "stretch", overflow: "hidden" }, props.style]}
      testID={props.testID}
      buttonLabel={label}
      doneLabel={done}
      tabSide={tab}
      material={props.material ?? "transparent"}
      edgeStyle={edge}
      resetToken={JSON.stringify(props.resetKey) ?? ""}
      isDisabled={disabled}
      handlesPress={!!props.onPress}
      onPeelPress={props.onPress ? () => props.onPress?.() : undefined}
      onPeelPhase={({ nativeEvent }) => props.onPhaseChange?.(nativeEvent.phase)}
    />
  );
}
