const test = require("node:test");
const assert = require("node:assert/strict");
const { readdirSync, readFileSync } = require("node:fs");
const { join } = require("node:path");

test("the npm package embeds the unchanged Swift and Metal sources", () => {
  const source = join(__dirname, "../../../Peel/Sources/Peel");
  const bundled = join(__dirname, "../ios/Peel");
  const names = readdirSync(source).filter((file) => /\.(swift|metal)$/.test(file));
  assert.deepEqual(readdirSync(bundled).sort(), names.sort());
  for (const name of names) {
    assert.deepEqual(readFileSync(join(bundled, name)), readFileSync(join(source, name)), name);
  }
});

test("iOS forwards native props and events without starting the JS renderer", (t) => {
  const expo = require.resolve("expo");
  const previous = require.cache[expo];
  t.after(() => {
    if (previous) require.cache[expo] = previous;
    else delete require.cache[expo];
  });
  require.cache[expo] = {
    exports: {
      requireOptionalNativeModule: (name) => (name === "ExpoPeel" ? {} : null),
      requireNativeView: (name) => name,
    },
  };
  const { PeelButton } = require("../dist/PeelButton.ios.js");
  let presses = 0;
  const phases = [];
  const button = PeelButton({
    label: "Copy",
    material: "#FF7043",
    done: "Copied",
    edge: "plain",
    tab: "left",
    resetKey: 3,
    onPress: () => presses++,
    onPhaseChange: (phase) => phases.push(phase),
  });
  assert.equal(button.type, "ExpoPeel");
  const props = button.props;
  assert.equal(props.material, "#FF7043");
  assert.equal(props.buttonLabel, "Copy");
  assert.equal(props.doneLabel, "Copied");
  assert.equal(props.tabSide, "left");
  assert.equal(props.edgeStyle, "plain");
  assert.equal(props.handlesPress, true);
  props.onPeelPress();
  assert.equal(presses, 1);
  for (const phase of ["partial", "detached", "attached"]) props.onPeelPhase({ nativeEvent: { phase } });
  assert.deepEqual(phases, ["partial", "detached", "attached"]);
  const next = PeelButton({ resetKey: "3", disabled: true }).props;
  assert.equal(next.material, "transparent");
  assert.notEqual(next.resetToken, props.resetToken);
  assert.equal(next.isDisabled, true);
  assert.equal(next.handlesPress, false);
  assert.equal(next.onPeelPress, undefined);
  assert.equal(require.cache[require.resolve("../dist/PeelButtonGL.js")], undefined);
});
