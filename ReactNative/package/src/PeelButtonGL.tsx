import React, { useEffect, useLayoutEffect, useRef, useState } from "react";
import { Animated, AppState, PixelRatio, StyleSheet, Text, View } from "react-native";
import type { GestureResponderEvent, StyleProp, ViewStyle } from "react-native";
import { Canvas, LinearGradient, RoundedRect } from "@shopify/react-native-skia";
import { GLView, type ExpoWebGLRenderingContext } from "expo-gl";
import { Film, insideButton, type PeelPhase, type PeelMaterial, type PeelTab } from "./film";
import type { HostProps } from "./PeelView";
import { blurredFace } from "./blur";
import { Painter } from "./peel/paint";
import { isSoftwareRenderer, surfaceScale } from "./peel/surface";

export interface PeelButtonProps {
  label?: string;
  done?: string;
  tab?: PeelTab;
  material?: PeelMaterial;
  edge?: "lined" | "plain";
  /** Supplying a handler replaces the timed confirmation. */
  onPress?: () => void;
  onPhaseChange?: (phase: PeelPhase) => void;
  /** Changing this value replaces the film. */
  resetKey?: number | string;
  /** Sets the play area. Released film exits through its bottom edge. */
  style?: StyleProp<ViewStyle>;
  disabled?: boolean;
  testID?: string;
}

type Touch = { id: number; point?: number; active: boolean };

export function PeelButton(props: PeelButtonProps) {
  return <GLSurface {...props} />;
}

export function GLSurface({
  children,
  face,
  contentRef,
  material = "transparent",
  label = "Save",
  done = "Saved",
  tab = "right",
  edge = "lined",
  onPress,
  onPhaseChange,
  resetKey,
  style,
  disabled = false,
  testID,
}: PeelButtonProps & Partial<Pick<HostProps, "children" | "face" | "contentRef">>) {
  const [size, setSize] = useState({ width: 0, height: 0 });
  const [saved, setSaved] = useState(false);
  const [attached, setAttached] = useState(true);
  const [gone, setGone] = useState(false);
  const [software, setSoftware] = useState(false);
  const zoom = surfaceScale(software, PixelRatio.get());
  const painter = useRef<Painter | null>(null);
  const [scale] = useState(() => new Animated.Value(1));
  const simulation = useRef<Film | null>(null);
  const touch = useRef<Touch | null>(null);
  const phase = useRef<PeelPhase>("attached");
  const callback = useRef(onPhaseChange);

  const wake = useRef(() => {});
  const ready = size.width > 0 && size.height > 0 && (!face || (face.width > 0 && face.height > 0));
  const buttonRef = useRef<React.ComponentRef<typeof View>>(null);
  const capture = useRef(0);
  const room = useRef<React.ComponentRef<typeof View>>(null);
  useLayoutEffect(() => {
    callback.current = onPhaseChange;
  }, [onPhaseChange]);

  function draw(film: Film) {
    if (AppState.currentState && AppState.currentState !== "active") return;
    painter.current?.draw([{ film: film.sheet, fade: 1 }], film.width, film.height);
  }

  function refreshMaterial() {
    const target = painter.current;
    const version = ++capture.current;
    if (!target) return;
    target.setMaterial(material);
    if (simulation.current) draw(simulation.current);
    if (material !== "blurred") return;
    requestAnimationFrame(async () => {
      if (version !== capture.current || target !== painter.current) return;
      try {
        const image = await blurredFace(contentRef ?? buttonRef, face?.width ?? 220, face?.height ?? 84);
        if (image && version === capture.current && target === painter.current) {
          target.setMaterial("blurred", image);
          if (simulation.current) draw(simulation.current);
        }
      } catch {
        // Some native surfaces cannot be captured. Keep the frosted tint.
      }
    });
  }

  const blurred = material === "blurred";
  useLayoutEffect(refreshMaterial, [
    material,
    blurred && children,
    blurred && saved,
    blurred && label,
    blurred && done,
    blurred && edge,
    blurred && resetKey,
  ]);

  function mountSurface(gl: ExpoWebGLRenderingContext) {
    if (!software && isSoftwareRenderer(gl.getParameter(gl.RENDERER))) {
      // Recreate the native buffer once, before compiling the shaders.
      setSoftware(true);
      return;
    }
    painter.current = new Painter(gl, software);
    refreshMaterial();
  }

  useEffect(() => {
    const subscription = AppState.addEventListener("change", (state) => {
      if (state === "active" && simulation.current) draw(simulation.current);
    });
    return () => subscription.remove();
  }, []);

  useLayoutEffect(
    () => () => {
      painter.current?.dispose();
      painter.current = null;
    },
    [size, software, gone],
  );

  useLayoutEffect(() => {
    if (!ready) return;
    simulation.current = new Film(size.width, size.height, tab, face);
    setGone(false);
    setAttached(true);
    touch.current = null;
    scale.setValue(1);
    setSaved(false);
    if (phase.current !== "attached") {
      phase.current = "attached";
      callback.current?.("attached");
    }
    let frame: number | undefined, last: number | undefined;
    const tick = (time: number) => {
      frame = undefined;
      const film = simulation.current;
      if (!film) return;
      const moving = film.advance(last === undefined ? 1 / 60 : (time - last) / 1000);
      last = moving ? time : undefined;
      if (phase.current !== film.phase) {
        phase.current = film.phase;
        setAttached(film.phase === "attached");
        callback.current?.(film.phase);
      }
      if (!moving && film.phase === "detached") {
        simulation.current = null;
        setGone(true);
        return;
      }
      draw(film);
      if (moving) frame = requestAnimationFrame(tick);
    };
    wake.current = () => {
      if (frame === undefined) frame = requestAnimationFrame(tick);
    };
    draw(simulation.current);
    return () => {
      if (frame !== undefined) cancelAnimationFrame(frame);
      simulation.current = null;
      wake.current = () => {};
      touch.current = null;
    };
    // A layout change reseats the same film in the next effect.
  }, [tab, resetKey, ready, scale, face?.width, face?.height, face?.cornerRadius]);

  useLayoutEffect(() => {
    const film = simulation.current;
    if (!film || (film.width === size.width && film.height === size.height)) return;
    film.resize(size.width, size.height);
    draw(film);
    wake.current();
  }, [size]);

  useEffect(() => {
    if (!saved) return;
    const timeout = setTimeout(() => setSaved(false), 1600);
    return () => clearTimeout(timeout);
  }, [saved]);

  function activate() {
    if (!disabled) {
      if (onPress) onPress();
      else setSaved(true);
    }
  }

  function press(down: boolean) {
    Animated.spring(scale, {
      toValue: down ? 0.965 : 1,
      speed: down ? 36 : 22,
      bounciness: down ? 0 : 6,
      useNativeDriver: true,
    }).start();
  }

  function inside(x: number, y: number) {
    return insideButton(x, y, size.width, size.height);
  }

  // A descendant can be the touch target. Convert its event to the room
  // before deciding whether the film should take the gesture from that child.
  function local({ target, nativeEvent: e }: GestureResponderEvent) {
    const x = e.locationX,
      y = e.locationY;
    if (!face || typeof target === "number" || target === room.current) return { x, y };
    const bounds = room.current?.getBoundingClientRect?.();
    const child = target?.getBoundingClientRect?.();
    return bounds && child ? { x: x + child.x - bounds.x, y: y + child.y - bounds.y } : { x, y };
  }

  function begin(event: GestureResponderEvent) {
    const e = event.nativeEvent;
    const film = simulation.current;
    if (touch.current) return;
    const { x, y } = local(event);
    const point = film?.pick(x, y);
    if (face && point === undefined) return;
    touch.current = { id: e.identifier, point, active: true };
    if (point !== undefined) {
      film?.sheet.grab(point, x, y);
      wake.current();
    } else press(true);
  }

  function move(event: GestureResponderEvent) {
    const e = event.nativeEvent;
    const current = touch.current;
    if (!current || current.id !== e.identifier) return;
    const { x, y } = local(event);
    if (current.point !== undefined) simulation.current?.sheet.aim(x, y);
    else if (current.active && !inside(e.locationX, e.locationY)) {
      current.active = false;
      press(false);
    }
  }

  function finish(event?: GestureResponderEvent) {
    const current = touch.current;
    touch.current = null;
    if (!current) return;
    if (current.point !== undefined) {
      simulation.current?.sheet.drop();
      wake.current();
    } else {
      press(false);
      const e = event?.nativeEvent;
      if (current.active && e && current.id === e.identifier && inside(e.locationX, e.locationY))
        activate();
    }
  }

  const title = saved && !onPress ? done : label;
  return (
    <View
      ref={room}
      style={[styles.room, style]}
      testID={testID}
      onLayout={(e) => {
        const { width, height } = e.nativeEvent.layout;
        setSize((old) => (old.width === width && old.height === height ? old : { width, height }));
      }}
      {...(!face && {
        accessible: true,
        accessibilityRole: "button" as const,
        accessibilityLabel: title,
        accessibilityState: { disabled },
        accessibilityActions: [{ name: "activate" }],
        onAccessibilityAction: (e) => {
          if (e.nativeEvent.actionName === "activate") activate();
        },
      })}
      onStartShouldSetResponderCapture={(event) => {
        if (!face || touch.current) return false;
        const { x, y } = local(event);
        return simulation.current?.pick(x, y) !== undefined;
      }}
      onStartShouldSetResponder={({ nativeEvent: e }) =>
        !face &&
        !disabled &&
        !touch.current &&
        (simulation.current?.pick(e.locationX, e.locationY) !== undefined ||
          inside(e.locationX, e.locationY))
      }
      onResponderGrant={begin}
      onResponderMove={move}
      onResponderRelease={finish}
      onResponderTerminationRequest={() => touch.current?.point === undefined}
      onResponderTerminate={() => finish()}
    >
      {children}
      {ready && (
        <View pointerEvents="none" style={StyleSheet.absoluteFill}>
          {!face && (
            <Animated.View
              ref={buttonRef}
              style={[
                styles.button,
                {
                  left: size.width / 2 - 110,
                  top: size.height * 0.4 - 42,
                  transform: [{ scale }],
                  opacity: disabled ? 0.5 : 1,
                },
              ]}
            >
              <Canvas style={StyleSheet.absoluteFill}>
                <RoundedRect x={0} y={0} width={220} height={84} r={42}>
                  <LinearGradient
                    start={{ x: 0, y: 0 }}
                    end={{ x: 0, y: 84 }}
                    colors={["#4f7bff", "#2b59ea"]}
                  />
                </RoundedRect>
                {edge === "lined" && (
                  <RoundedRect
                    x={0.75}
                    y={0.75}
                    width={218.5}
                    height={82.5}
                    r={41.25}
                    style="stroke"
                    strokeWidth={1.5}
                    color="#2443b5"
                  />
                )}
              </Canvas>
              <Text style={styles.title} numberOfLines={1} adjustsFontSizeToFit>
                {title}
              </Text>
            </Animated.View>
          )}
          <Animated.View
            style={[
              StyleSheet.absoluteFill,
              {
                transformOrigin: "50% 40%",
                transform: [{ scale: attached ? scale : 1 }],
              },
            ]}
          >
            {!gone && (
              <GLView
                key={size.width + "x" + size.height + (software ? "-software" : "")}
                onContextCreate={mountSurface}
                style={
                  zoom === 1
                    ? StyleSheet.absoluteFill
                    : {
                        width: size.width / zoom,
                        height: size.height / zoom,
                        transformOrigin: "top left",
                        transform: [{ scale: zoom }],
                      }
                }
                msaaSamples={software ? 0 : 4}
              />
            )}
          </Animated.View>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  room: { height: 460, alignSelf: "stretch", overflow: "hidden" },
  button: {
    width: 220,
    height: 84,
    borderRadius: 42,
    position: "absolute",
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "#2b59ea",
    shadowColor: "#2a58e9",
    shadowRadius: 9,
    shadowOpacity: 0.4,
    shadowOffset: { width: 0, height: 7 },
    elevation: 5,
  },
  title: { color: "#fff", fontSize: 24, fontWeight: "600", letterSpacing: -0.2, maxWidth: 180 },
});
