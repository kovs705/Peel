# Peel for React Native and Expo

[Install v0.6.0](package/README.md#install-in-an-expo-app) · [Download the archive](react-native-peel-button-0.6.0.tgz) · [Copy the card example](example/CardExample.tsx) · [SwiftUI guide](../README.md#swiftui)

## Add film to your view

```tsx
import { PeelView } from "react-native-peel-button";

<PeelView cornerRadius={20} style={{ height: 460 }}>
  <ProfileCard />
</PeelView>
```

Try `material="blurred"` or `material="#FF7043"` on either component. The default is transparent. See [materials](package/README.md#choose-a-material) for details.

Replace `ProfileCard` with your own component. The film matches the child’s size. When you release a fully peeled sheet, it falls through the bottom of the wrapper and disappears. Keep taps on the child and change `resetKey` on `PeelView` to replace the film.

<p>
  <img src="previews/card-attached.png" width="29%" alt="Card with its protective sheet">
  <img src="previews/card-partial.png" width="29%" alt="Lifting the sheet by the tab">
  <img src="previews/card-detached.png" width="29%" alt="Detached film falling below the card">
</p>

See the [full guide](package/README.md) for installation, a working tap counter, a photo example, phase callbacks, troubleshooting and the built-in `PeelButton`.

## Run the playground

From this folder, run `npm ci` and `npm test`. The default screen demonstrates the built-in button. To try the custom card, change the import in [example/index.ts](example/index.ts) to `import App from "./CardExample";`.

| Platform | Command | What runs |
| --- | --- | --- |
| iOS 17+ on a Mac with Xcode, Metal toolchain and CocoaPods | `npm run ios -w example` | Native Swift and Metal |
| Android | `npm start` and open in Expo Go | Expo GL and Skia |
| iOS Expo Go preview | `npm start` and open in Expo Go | Same GL path as Android |

## Maintain the package

Edit Swift and Metal in [Peel/Sources/Peel](../Peel/Sources/Peel). Run `npm run sync:swift -w react-native-peel-button` to refresh the copies in `package/ios/Peel`, then rebuild iOS. The Expo bridge lives in `package/ios`. Metro handles TypeScript changes.

Run `npm test` to check source parity, prop and event mapping, rendering logic, physics and types. Run `npm run pack:button` to sync the Swift sources and build the archive for other apps.
