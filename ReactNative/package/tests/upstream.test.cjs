const test = require("node:test");
const assert = require("node:assert/strict");
const { createHash } = require("node:crypto");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");

// Local integrity check against the files served by https://uilibrary.dev/lab/peel/code/files.
// Refresh these hashes only when intentionally updating the upstream implementation.
const source = (name) =>
  readFileSync(join(__dirname, "../src/peel", name), "utf8").replaceAll("\r\n", "\n");
const sha256 = (text) => createHash("sha256").update(text).digest("hex");

test("UI Library solver is preserved apart from sizing, tuning and opening the floor", () => {
  const original = {
    ROWS: "14",
    STEP: "1 / 600",
    GLUE: "0.5",
    RISE: "1.2",
    RISE_ALONE: "2.6",
    STRETCH: "0.05",
    PARTED: "3",
  };
  // Shape construction now accepts the measured corner radius. Check the
  // original mesh and solver independently of this new sizing code.
  const film = source("film.ts");
  let solver = film
    .slice(film.indexOf("/** The grid:"))
    .replace(/^  const rows = Math.max.*\n/m, "")
    .replace("this.glued || this.holding ? this.h - WALL : Infinity", "this.h - WALL")
    .replace(/\brows\b/g, "ROWS")
    .replace("this many ROWS", "this many rows");
  for (const [name, value] of Object.entries(original)) {
    solver = solver.replace(
      new RegExp("const " + name + " = [0-9./ ]+;"),
      "const " + name + " = " + value + ";",
    );
  }
  assert.equal(sha256(solver), "98eb68af8a126706bd19dfaf731b655ba1dab317cd73bed0c57b8ed4c6ccef38");
});

test("shaders preserve the original lighting with a configurable outline", () => {
  const paint = source("paint.ts");
  const shaders = paint
    .slice(paint.indexOf("const f ="), paint.indexOf("/** A film to draw"))
    .replace("uniform vec4 uMaterial;\nuniform sampler2D uBackdrop;\n", "")
    .replace(/  if \(uMaterial.a > 0\.\) c = uMaterial;[\s\S]*?(?=  \/\/ The tab is frosted)/, "")
    .replace(/  if \(uMaterial.a > 0\.\) \{[^}]*\}\n/, "")
    .replace("uShape[10]", "uShape[9]")
    .replace("vec2(HW, HH), uShape[9]", "vec2(HW, HH), HH")
    .replace("shape.grip, shape.radius]", "shape.grip]");
  assert.equal(sha256(shaders), "325f8f5aac9b8e085b6c7f7de0e0072f83cfb09365837b488ad47433b636fdec");
});
