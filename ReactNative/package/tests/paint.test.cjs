const test = require("node:test");
const assert = require("node:assert/strict");
const { Film } = require("../dist/film.js");
const { Painter } = require("../dist/peel/paint.js");
const { isSoftwareRenderer, surfaceScale } = require("../dist/peel/surface.js");

test("only software renderers use the lower-density surface", () => {
  for (const name of ["Apple Software Renderer", "ANGLE (Google, SwiftShader Device)"]) {
    assert.equal(surfaceScale(isSoftwareRenderer(name), 3), 2);
  }
  assert.equal(surfaceScale(true, 1), 1);
  assert.equal(surfaceScale(isSoftwareRenderer("Apple GPU"), 3), 1);
  assert.equal(surfaceScale(isSoftwareRenderer("Adreno (TM) 740"), 3), 1);
});

test("drawing, resizing and replacing film never query the GL thread for uniforms", () => {
  let lookups = 0,
    frames = 0,
    pending = false;
  const materials = [];
  const noop = () => {};
  const gl = new Proxy(
    {
      drawingBufferWidth: 1176,
      drawingBufferHeight: 1500,
      uniform4f: (_, ...rgba) => materials.push(rgba),
      createTexture: () => ({}),
      getShaderParameter: () => true,
      getProgramParameter: () => true,
      createProgram: () => ({}),
      getUniformLocation: (program, name) => {
        lookups++;
        return { program, name };
      },
      flushEXP: () => {
        assert.ok(pending, "only wait when a previous frame exists");
        pending = false;
      },
      endFrameEXP: () => {
        assert.ok(!pending, "a previous frame is still in the GL queue");
        pending = true;
        frames++;
      },
    },
    { get: (target, key) => target[key] ?? noop },
  );
  const painter = new Painter(gl);
  const initial = lookups;
  assert.ok(initial > 0);
  painter.setMaterial("#00aBff");
  painter.setMaterial("blurred");
  painter.setMaterial("blurred", { width: 1, height: 1, pixels: new Uint8Array(4) });
  painter.setMaterial("#000000");
  painter.setMaterial("#00000Z");
  painter.setMaterial("transparent");
  assert.deepEqual(materials, [
    [0, 171 / 255, 1, 1],
    [0, 0, 0, -2],
    [0, 0, 0, -1],
    [0, 0, 0, 1],
    [0, 0, 0, 0],
    [0, 0, 0, 0],
  ]);
  for (const side of ["left", "right"]) {
    const film = new Film(392, 500, side);
    const layers = [{ film: film.sheet, fade: 1 }];
    painter.draw(layers, 392, 500);
    const x = side === "left" ? 75 : 317;
    film.sheet.grab(film.pick(x, 200), x, 200);
    film.sheet.aim(196, 400);
    for (let frame = 0; frame < 10; frame++) {
      film.advance(1 / 60);
      painter.draw(layers, 392, 500);
    }
    gl.drawingBufferWidth = 1020;
    film.resize(340, 500);
    painter.draw(layers, 340, 500);
  }
  painter.dispose();
  assert.equal(lookups, initial);
  assert.equal(frames, 24);
});
