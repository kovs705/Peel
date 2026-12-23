const { copyFileSync, mkdirSync, readdirSync } = require("node:fs");
const { resolve, join } = require("node:path");

const source = resolve(__dirname, "../../../Peel/Sources/Peel");
const destination = resolve(__dirname, "../ios/Peel");
mkdirSync(destination, { recursive: true });
for (const name of readdirSync(source)) {
  if (/\.(swift|metal)$/.test(name)) copyFileSync(join(source, name), join(destination, name));
}
