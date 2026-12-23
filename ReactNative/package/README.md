# react-native-peel-button

Cover your own content with **`PeelView`**, or drop in **`PeelButton`** for a ready-made button. The film lifts when you drag its tab. The content underneath stays interactive.

[Install](#install-in-an-expo-app) · [Working card](#try-a-tappable-card) · [Sizing](#fit-the-film) · [Options](#peelview-options) · [Built-in button](#use-the-built-in-button)

## Wrap an existing view

```tsx
import { PeelView } from "react-native-peel-button";

<PeelView cornerRadius={20} style={{ height: 460 }}>
  <ProfileCard />
</PeelView>
```

Replace `ProfileCard` with your component. Give it a visible size and match `cornerRadius` to its corners. The outer height gives the loose film space to fall.

## Install in an Expo app

Copy `react-native-peel-button-0.6.0.tgz` into your app folder. From that folder, run the following commands.

```sh
npx expo install expo-gl @shopify/react-native-skia
npm install ./react-native-peel-button-0.6.0.tgz
```

**Android** uses Expo GL and Skia. You can open the app in Expo Go to try it.

**iOS** uses Swift and Metal in native builds. Expo Go on iOS shows the GL preview. To see the Swift effect, build the app with an iOS 17 or newer deployment target and Xcode’s Metal toolchain. A JavaScript update alone cannot add the native module.

<details>
<summary>Build for iOS with Expo</summary>

If your deployment target is below 17, run `npx expo install expo-build-properties`. Add this entry to the existing `expo.plugins` array in `app.json`, or merge the setting into the plugin if it’s already there.

```json
["expo-build-properties", { "ios": { "deploymentTarget": "17.0" } }]
```

For a project that generates its native directories, run these commands on a Mac or create a new iOS build with EAS.

```sh
npx expo prebuild --platform ios
npx expo run:ios
```

If you maintain the iOS project yourself, configure Expo modules, set the app and Podfile targets to at least 17.0, run `pod install` in `ios`, and rebuild the workspace. Expo links the Swift sources and Metal shaders automatically.

</details>

## Try a tappable card

Paste this into a screen. Tap the card to increment the counter. Drag the ridged tab down until the sheet comes free. Let go and watch it fall away. Tap **Replace film** to start over without resetting the counter.

```tsx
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
```

Keep `onPress` on the child. A tap on stuck film reaches the control underneath. A drag starting on the tab or on loose film moves the sheet.

## Choose a material

`PeelView` and `PeelButton` share the same `material` prop. Omit it for clear plastic or set it to `"transparent"`, `"blurred"` or a six-digit hex color.

```tsx
<PeelView material="blurred" cornerRadius={20}>
  <ProfileCard />
</PeelView>

<PeelButton label="Save" material="#FF7043" />
```

A hex color covers the content with an opaque sheet. Use `#RRGGBB` with no alpha channel. Invalid values fall back to clear plastic. All materials pass taps and accessibility actions through to the covered control.

Native iOS blurs the live backdrop. Android and Expo Go blur a snapshot of the child when it renders and reuse it during a drag. For a photo, load it before applying the sheet. Video, animations and changes inside a child may look stale until the wrapper renders again. If capture fails, the sheet uses a translucent tint. Avoid relying on the film to conceal sensitive information.

## Fit the film

- **Child** — The child’s measured width and height set the size of the film. Wrap several items in one `View` to give them a single sheet. Give images explicit dimensions so the film fits as soon as the screen opens.
- **Corners** — Set `cornerRadius` on `PeelView` and the same `borderRadius` on the child. Use `0` for a rectangle or `48` for a 96 × 96 avatar. The outline follows rounded bounds and cannot trace transparent pixels or custom paths.
- **Space** — The child sits halfway across the wrapper and 40% down it. Leave about 30 logical units on each side for the tab. Start with a wrapper 300 wide and 460 high for the card above. Increase the height for larger content.

For a photo, replace the `Pressable` with an `Image` from `react-native`. This example uses an image stored beside the screen.

```tsx
<PeelView cornerRadius={16} tab="left" style={{ height: 460 }}>
  <Image
    source={require("./photo.jpg")}
    style={{ width: 220, height: 140, borderRadius: 16 }}
  />
</PeelView>
```

## PeelView options

| Prop | Default | Purpose |
| --- | --- | --- |
| `children` | Required | Content under the transparent film |
| `cornerRadius` | `0` | Rounds the film’s corners |
| `material` | `"transparent"` | Clear plastic, `"blurred"` or a solid `#RRGGBB` color |
| `tab` | `"right"` | Places the tab on the left or right edge |
| `resetKey` | Omitted | Change this number or string to replace the film |
| `onPhaseChange` | Omitted | Receives `"attached"`, `"partial"` or `"detached"` |
| `style` | Height 460, stretched width | Sizes the play area |
| `testID` | Omitted | Identifies the wrapper in UI tests |

Release halfway and you can grab the loose flap again. `onPhaseChange` reports `"detached"` when the last part comes loose, even while you’re holding the film. On release, the sheet falls through the bottom of the wrapper. Peel removes it once the entire sheet is out of view. Change `resetKey` to apply a fresh sheet.

```tsx
<PeelView
  cornerRadius={20}
  onPhaseChange={(phase) => {
    if (phase === "detached") console.log("Film removed");
  }}
>
  <ProfileCard />
</PeelView>
```

Changing the child’s dimensions, corner radius or tab side fits a fresh sheet. If the film resets when a label changes, give the child a stable frame.

## Use the built-in button

```tsx
import { PeelButton } from "react-native-peel-button";

<PeelButton label="Save" done="Saved" tab="right" edge="lined" />
```

The button measures 220 × 84. Tapping it displays `done` for 1.6 seconds. To handle the action yourself, supply `onPress={saveNote}`. The label then stays unchanged. Use `edge="plain"` to remove the dark outline and `disabled` to disable taps and dragging.

`PeelButton` also accepts `material`, `tab`, `resetKey`, `onPhaseChange`, `style` and `testID`. The package exports `PeelViewProps`, `PeelButtonProps`, `PeelPhase`, `PeelMaterial` and `PeelTab`.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The tab is clipped | Make the child narrower than the wrapper. Apply clipping to the child only. |
| The fall looks too short | Extend the wrapper to the bottom of the screen. Keep padding on a parent outside it. |
| ExpoPeel or ExpoPeelOverlay is missing | Rebuild the native app after installing or upgrading. A Metro reload alone keeps the old binary. |
| iOS looks different in Expo Go | Open the native build to see Swift and Metal. Expo Go uses the GL preview. |

The playground uses Expo SDK 58 and React Native 0.88.1. Android requires OpenGL ES 3.0. Neither platform uses a WebView.

Adapted from [UI Library’s Peel button](https://uilibrary.dev/lab?open=peel). Review the original source terms before redistributing the package.
