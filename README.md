# Peel

Add a sheet of transparent, peelable film over a card, photo, button or other view. Tap the content through the stuck film. Pull the ridged tab to lift a corner. Release halfway to leave a flap you can grab again. Once the sheet is fully peeled, let go and it falls out of view.

[SwiftUI setup](#swiftui) · [React Native and Expo setup](ReactNative/package/README.md) · [Download the React Native package](ReactNative/react-native-peel-button-0.6.0.tgz) · [Run the playgrounds](#try-the-playgrounds)

<p>
  <img src="ReactNative/previews/card-attached.png" width="29%" alt="Film and pull tab over a tappable card">
  <img src="ReactNative/previews/card-partial.png" width="29%" alt="Film lifting away from the card">
  <img src="ReactNative/previews/card-detached.png" width="29%" alt="Detached film falling below the card">
</p>

Use **`PeelView`** for your own content. It measures one child and fits the film to its bounds. Use **`PeelButton`** for the ready-made blue button.

## Wrap an existing view

Keep the size, appearance and tap handler on your view. Give the wrapper extra height so the film has somewhere to fall. These examples assume your existing `ProfileCard` has 20-point corners.

**SwiftUI**

```swift
PeelView(cornerRadius: 20) {
    ProfileCard()
        .frame(width: 240, height: 112)
}
.frame(height: 460)
```

**React Native**

```tsx
import { PeelView } from "react-native-peel-button";

<PeelView cornerRadius={20} style={{ height: 460 }}>
  <ProfileCard />
</PeelView>
```

For a working example with no app-specific components, use the [SwiftUI card](#swiftui) below or the [Expo card](ReactNative/package/README.md#try-a-tappable-card).

## Choose a material

Both `PeelView` and `PeelButton` accept `material`. You can switch finishes mid-peel. In either playground, select **Color** to edit the hex value.

| Finish | SwiftUI | React Native |
| --- | --- | --- |
| Clear plastic (default) | `.transparent` | `"transparent"` |
| Frosted blur | `.blurred` | `"blurred"` |
| Opaque color | `.color(hex: "#FF7043")` | `"#FF7043"` |

```swift
PeelView(cornerRadius: 20, material: .blurred) { ProfileCard() }
PeelButton("Save", material: .color(hex: "#FF7043"))
```

```tsx
<PeelView cornerRadius={20} material="blurred">
  <ProfileCard />
</PeelView>
<PeelButton label="Save" material="#FF7043" />
```

Use six hex digits after `#`. Invalid colors fall back to clear plastic. The film only changes what you see. Taps and accessibility actions still reach the content. Native iOS blurs live content. Android and Expo Go use a [blurred snapshot](ReactNative/package/README.md#choose-a-material).

## SwiftUI

1. In Xcode, choose **File → Add Package Dependencies**, enter `https://github.com/kovs705/Peel.git` and select the `main` branch. For a local checkout, choose **Add Local** and select the [Peel](Peel) folder.
2. Add the **Peel** product to your app target. Set the deployment target to **iOS 17** or later.
3. Import `Peel` in your SwiftUI file. Xcode compiles the Metal shader with the package. If Xcode reports a missing Metal toolchain, install it under **Xcode → Settings → Components**.

### Try a tappable card

Paste this into a new Swift file and show `CardExample()` in your screen. Tap the card, peel the film, then tap **Replace film**. The tap count stays the same when you replace the sheet.

```swift
import SwiftUI
import Peel

struct CardExample: View {
    @State private var taps = 0
    @State private var reset = 0

    var body: some View {
        VStack {
            PeelView(cornerRadius: 20, resetKey: reset) {
                Button { taps += 1 } label: {
                    Text("Taps · \(taps)")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 240, height: 112)
                        .background(.indigo, in: RoundedRectangle(cornerRadius: 20))
                }
                .buttonStyle(.plain)
            }
            .frame(height: 460)

            Button("Replace film") { reset += 1 }
        }
    }
}
```

To use your own content, replace the inner `Button` with a single view. Group multiple elements in a `VStack`, `HStack` or `ZStack` to cover them with one sheet.

### Choose the shape

| Content | Child size | `cornerRadius` |
| --- | --- | --- |
| Square-cornered photo | 220 × 140 | `0` (default) |
| Rounded card | 240 × 112 | `20` |
| Circular avatar | 96 × 96 | `48` |
| Capsule | 220 × 84 | `42` |

Match the child’s corner radius. The film follows a rectangle with rounded corners and a slight inset. It cannot trace an irregular silhouette or transparent pixels. Clip the child itself if needed. Clipping the whole wrapper can hide the tab or the falling sheet.

### Control the film

| SwiftUI input | What it does |
| --- | --- |
| `tab: .left` | Moves the pull tab to the left. The default is `.right`. |
| `resetKey: reset` | Change this integer to replace just the film. |
| `onPhaseChange` | Reports `.attached`, `.partial` and `.detached` as the sheet changes. |

The phase changes to `.detached` when the last part comes loose, even if you’re still holding the film. On release, the sheet falls through the bottom of the wrapper. Peel removes it once the entire sheet is out of view. Change `resetKey` to apply a fresh sheet.

```swift
PeelView(cornerRadius: 20, tab: .left, onPhaseChange: { phase in
    if phase == .detached { print("Film removed") }
}) {
    ProfileCard()
        .frame(width: 240, height: 112)
}
.frame(height: 460)
```

Changing the child's size, corner radius or tab side also fits a fresh sheet. Keep the child’s frame stable when updating text or loading an image.

### Use the built-in button

Paste this into a new SwiftUI file and show `SaveExample()` from your screen.

```swift
import SwiftUI
import Peel

struct SaveExample: View {
    @State private var generation = 0

    var body: some View {
        VStack {
            PeelButton("Save", done: "Saved", tab: .right, edge: .lined)
                .frame(height: 460)
                .id(generation)

            Button("Replace film") { generation += 1 }
        }
    }
}
```

Tap **Save** to see **Saved** for 1.6 seconds. This example only changes the label. To run your own code, pass `action: { saveNote() }`. Supplying an action keeps the label unchanged.

The built-in button measures 220 × 84. Use `edge: .plain` to remove its dark outline. It supports the same material, tab and phase options as `PeelView`. Change its SwiftUI `.id` to reset the whole button.

## Layout tips

- **Tab cut off?** Leave about 30 points on each side of the child. A 240-point card fits comfortably in a 300-point-wide wrapper.
- **Film too large?** Set the size on the child. The outer frame sets the play area. Extend it to the bottom of the screen for a full-screen drop. The child is centered horizontally and 40% down that area.
- **Film stops too soon?** Start with a 460-point-high wrapper and increase it for larger content. Keep the reset control outside the play area.
- **No film on iOS?** Check that Metal is available and that the target includes the shader bundle. The underlying view stays usable without Metal.

## Try the playgrounds

- **SwiftUI** — Open [PeelDemo.xcodeproj](PeelDemo.xcodeproj) and run the **PeelDemo** scheme. The project links the local package and uses Release to keep the simulation responsive.
- **React Native and Expo** — Follow the [workspace instructions](ReactNative/README.md). Native iOS builds use Swift and Metal. Android and the iOS Expo Go preview use Expo GL. Neither uses a WebView.

## Development

Run `swift test -c release` from the repository root for the physics and material tests and **Product → Test** in the PeelDemo scheme for the interaction test. The root Swift package and the local demo both use [the same sources](Peel/Sources/Peel). If the Xcode project structure changes, regenerate it with `xcodegen generate` using [project.yml](project.yml).

Adapted from [UI Library’s Peel button](https://uilibrary.dev/lab?open=peel). Review the original source terms before redistributing the package.
