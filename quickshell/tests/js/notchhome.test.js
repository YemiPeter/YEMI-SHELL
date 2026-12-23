// Rosa's NotchBar-style Home (qi/yemi/notchhome/notchhome.js; docs/ISLAND-DASHBOARD.md).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchhome/notchhome.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={px,batteryLabel,ICONS,WIDTH,HEIGHT,HEADER};", C);
const N = C.N;

test("Home is 860 x 400 with a 30 px top row", () => {
    assert.strictEqual(N.WIDTH, 860);
    assert.strictEqual(N.HEIGHT, 400);
    assert.strictEqual(N.HEADER, 30);
});

test("px scales and falls back to 1", () => {
    assert.strictEqual(N.px(14, 1.5), 21);
    assert.strictEqual(N.px(14, 0), 14);
});

test("battery label takes UPower's 0..1 or 0..100, clamps, and is empty without a battery", () => {
    assert.strictEqual(N.batteryLabel(true, 0.566), "57%");
    assert.strictEqual(N.batteryLabel(true, 57), "57%");
    assert.strictEqual(N.batteryLabel(true, 130), "100%");
    assert.strictEqual(N.batteryLabel(true, "x"), "0%");
    assert.strictEqual(N.batteryLabel(false, 0.8), "");
});

test("the top row's icons are real paths", () => {
    for (const k of ["home", "settings", "chevronLeft"]) assert.ok(/^M[\d.]/.test(N.ICONS[k] || ""), k);
});
