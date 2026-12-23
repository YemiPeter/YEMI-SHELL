// The island dashboard's sizes and notch shape (modules/island/lib/dashboard.js; docs/ISLAND-DASHBOARD.md).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../modules/island/lib/dashboard.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.D={size,px,towardBlack,shoulderPath,batteryLabel,WIDTH,HEIGHT};", C);
const D = C.D;

test("dashboard size scales with uiScale and falls back to 1", () => {
    assert.strictEqual(JSON.stringify(D.size(1)), JSON.stringify({ width: 860, height: 400 }));
    assert.strictEqual(JSON.stringify(D.size(1.5)), JSON.stringify({ width: 1290, height: 600 }));
    assert.strictEqual(JSON.stringify(D.size(0)), JSON.stringify({ width: 860, height: 400 }));
});

test("towardBlack: 0 keeps the colour, 1 is solid black, in between blends", () => {
    const c = { r: 0.2, g: 0.4, b: 0.6, a: 0.5 };
    assert.strictEqual(JSON.stringify(D.towardBlack(c, 0)), JSON.stringify(c));
    assert.strictEqual(JSON.stringify(D.towardBlack(c, 1)), JSON.stringify({ r: 0, g: 0, b: 0, a: 1 }));
    const h = D.towardBlack(c, 0.5);
    assert.ok(Math.abs(h.r - 0.1) < 1e-9 && Math.abs(h.a - 0.75) < 1e-9);
    assert.strictEqual(JSON.stringify(D.towardBlack(c, 7)), JSON.stringify(D.towardBlack(c, 1)), "clamped");
});

test("left shoulder: black in the top-right of its box, arc bulging up-right (counter-clockwise)", () => {
    const p = D.shoulderPath(14, true);
    assert.strictEqual(p, "M0 0 L14 0 L14 14 A14 14 0 0 0 0 0 Z");
});

test("right shoulder mirrors the left (clockwise arc)", () => {
    const p = D.shoulderPath(14, false);
    assert.strictEqual(p, "M14 0 L0 0 L0 14 A14 14 0 0 1 14 0 Z");
});

test("battery label: rounded percent, clamped, empty without a battery", () => {
    assert.strictEqual(D.batteryLabel(true, 56.6), "57%");
    assert.strictEqual(D.batteryLabel(true, 130), "100%");
    assert.strictEqual(D.batteryLabel(true, "x"), "0%");
    assert.strictEqual(D.batteryLabel(false, 80), "");
});
