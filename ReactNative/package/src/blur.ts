import { AlphaType, ColorType, makeImageFromView, Skia, TileMode } from "@shopify/react-native-skia";
import type { RefObject } from "react";
import type { View } from "react-native";

// Capture only the covered view. The GL shader samples this texture in screen
// coordinates so dragging the film reveals the original content in place.
export async function blurredFace(
  ref: RefObject<React.ComponentRef<typeof View> | null>,
  w: number,
  h: number,
) {
  // Skia still types native refs as class components on React Native 0.88.
  const image = await makeImageFromView(ref as Parameters<typeof makeImageFromView>[0]);
  if (!image) return;
  const width = Math.ceil(w),
    height = Math.ceil(h);
  const surface = Skia.Surface.Make(width, height);
  try {
    if (!surface) return;
    const paint = Skia.Paint();
    paint.setImageFilter(Skia.ImageFilter.MakeBlur(6, 6, TileMode.Clamp));
    surface
      .getCanvas()
      .drawImageRect(
        image,
        Skia.XYWHRect(0, 0, image.width(), image.height()),
        Skia.XYWHRect(0, 0, width, height),
        paint,
      );
    const snapshot = surface.makeImageSnapshot();
    const pixels = snapshot.readPixels(0, 0, {
      width,
      height,
      colorType: ColorType.RGBA_8888,
      alphaType: AlphaType.Premul,
    });
    snapshot.dispose();
    if (pixels instanceof Uint8Array) return { width, height, pixels };
  } finally {
    image.dispose();
    surface?.dispose();
  }
}
