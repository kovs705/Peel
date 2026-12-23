import { Film as Sheet, bodySd, shapeOf } from "./peel/film";

export type PeelPhase = "attached" | "partial" | "detached";
export type PeelMaterial = "transparent" | "blurred" | `#${string}`;
export type PeelTab = "left" | "right";

const button = shapeOf({ w: 220, h: 84 });

export function insideButton(x: number, y: number, width: number, height: number) {
  return bodySd(button, x - width / 2, y - height * 0.4) <= 2.5;
}

// One native play area per button. Keep upstream geometry and physics independent
// of React Native layout, lifecycle and responder events.
export class Film {
  readonly sheet: Sheet;

  constructor(
    public width: number,
    public height: number,
    tab: PeelTab,
    face?: { width: number; height: number; cornerRadius: number },
  ) {
    this.sheet = new Sheet({
      w: face?.width ?? 220,
      h: face?.height ?? 84,
      tab,
      cornerRadius: face?.cornerRadius,
    });
    this.resize(width, height);
    this.sheet.frame(0);
  }

  get phase(): PeelPhase {
    const { glued, sticky } = this.sheet;
    return glued === 0 ? "detached" : glued === sticky ? "attached" : "partial";
  }

  resize(width: number, height: number) {
    const sheet = this.sheet;
    if (sheet.glued && (width !== this.width || height !== this.height)) {
      // Translate the entire flap with its anchor so rotating doesn't rip it off.
      for (let i = 0; i < sheet.at.length; i += 3) {
        sheet.at[i] += (width - this.width) / 2;
        sheet.at[i + 1] += (height - this.height) * 0.4;
      }
    }
    this.width = width;
    this.height = height;
    sheet.room(width, height);
    sheet.seat(width / 2, height * 0.4, 1);
  }

  private get falling() {
    return !this.sheet.glued && !this.sheet.holding;
  }

  pick(x: number, y: number) {
    if (this.falling) return undefined;
    const index = this.sheet.pick(x, y);
    return index < 0 ? undefined : index;
  }

  advance(seconds: number) {
    // Bound catch-up to eight substeps so a late callback cannot monopolize
    // the JS thread and delay the next touch event.
    const moving = this.sheet.frame(Math.min(1 / 30, Math.max(0, seconds)));
    if (!this.falling) return moving;
    const { at } = this.sheet;
    for (let y = 1; y < at.length; y += 3) {
      if (at[y] <= this.height) return true;
    }
    return false;
  }
}
