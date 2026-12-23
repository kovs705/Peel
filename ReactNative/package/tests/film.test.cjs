const test = require("node:test");
const assert = require("node:assert/strict");
const { Film, insideButton } = require("../dist/film.js");

const { CAMERA, filmSd } = require("../dist/peel/film.js");

function project(film, i) {
  const { at } = film.sheet;
  const scale = CAMERA / (CAMERA - at[i * 3 + 2]);
  return {
    sx: film.width / 2 + (at[i * 3] - film.width / 2) * scale,
    sy: film.height / 2 + (at[i * 3 + 1] - film.height / 2) * scale,
  };
}

function run(film, frames) {
  for (let i = 0; i < frames; i++) {
    if (!film.advance(1 / 60)) return false;
  }
  return true;
}

for (const side of ["left", "right"]) {
  const sign = side === "left" ? -1 : 1;
  const x = 196 + sign * 121;
  test(side + " tab releases partway and can be peeled again", () => {
    const film = new Film(392, 500, side);
    assert.equal(film.pick(196, 200), undefined);
    assert.equal(film.pick(196 - sign * 121, 200), undefined);
    const index = film.pick(x, 200);
    assert.notEqual(index, undefined);
    film.sheet.grab(index, x, 200);
    for (let i = 1; i <= 20; i++) {
      film.sheet.aim(x - (sign * 60 * i) / 20, 200 + (95 * i) / 20);
      film.advance(1 / 60);
    }
    run(film, 30);
    film.sheet.drop();
    run(film, 180);
    assert.equal(film.phase, "partial");
    const point = project(film, index);
    assert.ok(point.sy > 240, "loose tab should remain below the button");
    const flap = film.pick(point.sx, point.sy);
    assert.notEqual(flap, undefined);
    film.sheet.grab(flap, point.sx, point.sy);
    film.sheet.aim(196, 490);
    run(film, 60);
    assert.equal(film.phase, "detached");
    film.sheet.aim(196, 150);
    run(film, 60);
    assert.ok(Math.abs(project(film, flap).sy - 150) < 3);
    film.sheet.drop();
    assert.equal(film.pick(196, 150), undefined);
    assert.equal(film.advance(1 / 60), true);
    film.resize(340, 420);
    assert.equal(run(film, 180), false);
    assert.equal(film.phase, "detached");
    for (let i = 0; i < film.sheet.count; i++) assert.ok(project(film, i).sy > film.height);
  });
}

test("button hit testing is independent of the film", () => {
  assert.ok(insideButton(196, 200, 392, 500));
  assert.ok(!insideButton(317, 200, 392, 500));
  assert.ok(!insideButton(296, 240, 392, 500));
});

test("layout changes move the tab and an untouched film sleeps", () => {
  const f = new Film(392, 500, "right");
  f.resize(340, 380);
  assert.notEqual(f.pick(291, 152), undefined);
  assert.equal(run(f, 120), false);
  assert.equal(f.phase, "attached");
});

test("long frames are bounded and the simulation stays finite", () => {
  const f = new Film(320, 300, "right");
  f.sheet.grab(f.pick(281, 120), 281, 120);
  for (let i = 0; i < 50; i++) {
    f.sheet.aim(i % 2 ? -400 : 900, 900);
    f.advance(i % 3 ? 1 / 120 : 1.5);
  }
  f.sheet.drop();
  run(f, 90);
  assert.ok(f.sheet.at.every(Number.isFinite) && f.sheet.normal.every(Number.isFinite));
});

test("a shallow peel stays loose even when the flap settles back against the face", () => {
  const film = new Film(392, 500, "right");
  const index = film.pick(317, 200);
  film.sheet.grab(index, 317, 200);
  for (let i = 1; i <= 20; i++) {
    film.sheet.aim(317 - (49 * i) / 20, 200 + (80 * i) / 20);
    film.advance(1 / 60);
  }
  run(film, 30);
  film.sheet.drop();
  run(film, 180);
  assert.equal(film.phase, "partial");
  const tab = project(film, index);
  assert.notEqual(film.pick(tab.sx, tab.sy), undefined);
});

test("custom sheet matches the rounded card and accepts both tab sides", () => {
  for (const tab of ["left", "right"]) {
    const film = new Film(392, 460, tab, { width: 240, height: 112, cornerRadius: 20 });
    assert.equal(film.sheet.shape.radius, 17.5);
    assert.ok(filmSd(film.sheet.shape, 116, 52) > 0);
    assert.equal(film.pick(196, 184), undefined);
    const x = 196 + (tab === "left" ? -132 : 132);
    const index = film.pick(x, 184);
    assert.notEqual(index, undefined);
    film.sheet.grab(index, x, 184);
    film.sheet.aim(196, 454);
    run(film, 70);
    film.sheet.drop();
    assert.equal(run(film, 180), false);
    for (let i = 0; i < film.sheet.count; i++) assert.ok(project(film, i).sy > film.height);
    assert.equal(film.phase, "detached");
  }
});
