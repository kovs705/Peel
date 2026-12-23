import React, { useRef, useState } from "react";
import { View, type StyleProp, type ViewStyle } from "react-native";
import type { PeelPhase, PeelMaterial, PeelTab } from "./film";
import { PeelViewHost } from "./PeelViewHost";

export interface PeelViewProps {
  children: React.ReactNode;
  /** Match the radius of the content. The film follows its layout bounds. */
  cornerRadius?: number;
  tab?: PeelTab;
  material?: PeelMaterial;
  resetKey?: number | string;
  onPhaseChange?: (phase: PeelPhase) => void;
  /** The area in which loose film can fall. */
  style?: StyleProp<ViewStyle>;
  testID?: string;
}

export interface HostProps extends PeelViewProps {
  contentRef: React.RefObject<React.ComponentRef<typeof View> | null>;
  face: { width: number; height: number; cornerRadius: number };
}

export function PeelView({ children, cornerRadius = 0, ...props }: PeelViewProps) {
  const contentRef = useRef<React.ComponentRef<typeof View>>(null);
  const [size, setSize] = useState({ width: 0, height: 0 });
  return (
    <PeelViewHost {...props} contentRef={contentRef} face={{ ...size, cornerRadius }}>
      <View
        pointerEvents="box-none"
        style={{
          position: "absolute",
          top: "40%",
          left: 0,
          right: 0,
          alignItems: "center",
          transform: [{ translateY: "-50%" }],
        }}
      >
        <View
          pointerEvents="box-none"
          ref={contentRef}
          collapsable={props.material !== "blurred"}
          onLayout={({
            nativeEvent: {
              layout: { width, height },
            },
          }) =>
            setSize((old) => (old.width === width && old.height === height ? old : { width, height }))
          }
        >
          {children}
        </View>
      </View>
    </PeelViewHost>
  );
}
