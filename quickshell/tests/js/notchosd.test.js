// The island's volume and brightness displays (qi/yemi/notchosd/notchosd.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchosd/notchosd.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.O={STEPS,ORIGIN_MS,steps,pct,kindOf,icon,label,fromIsland,sunLook};", C);
const O = C.O;
const J = v => JSON.parse(JSON.stringify(v));

test("16 steps, boost past 100%", () => {
    assert.strictEqual(O.STEPS, 16);
    assert.deepStrictEqual(J(O.steps(0)), { lit: 0, boost: false });
    assert.deepStrictEqual(J(O.steps(0.625)), { lit: 10, boost: false });
    assert.deepStrictEqual(J(O.steps(1)), { lit: 16, boost: false });
    assert.deepStrictEqual(J(O.steps(1.3)), { lit: 16, boost: true });
    assert.deepStrictEqual(J(O.steps(-1)), { lit: 0, boost: false });
    assert.strictEqual(O.pct(0.634), "63%");
});

test("icons and words by channel", () => {
    assert.strictEqual(O.kindOf("sink"), "volume");
    assert.strictEqual(O.kindOf("brightness"), "light");
    assert.strictEqual(O.kindOf("light"), "light");
    assert.strictEqual(O.kindOf("source"), "mic");
    assert.strictEqual(O.icon("sink", 0.8, false), "notch/volume-2.svg");
    assert.strictEqual(O.icon("sink", 0.3, false), "notch/volume-1.svg");
    assert.strictEqual(O.icon("sink", 0.8, true), "notch/volume-x.svg");
    assert.strictEqual(O.icon("light", 0.2, false), "notch/moon.svg");
    assert.strictEqual(O.icon("brightness", 0.7, false), "notch/sun.svg");
    assert.strictEqual(O.icon("source", 0.5, true), "notch/mic-off.svg");
    assert.strictEqual(O.label("sink", true), "Muted");
    assert.strictEqual(O.label("light", false), "Brightness");
});

test("a change is the island's only just after the island touched the same level", () => {
    assert.strictEqual(O.fromIsland(1000, "sink", "sink", 1300), true);
    assert.strictEqual(O.fromIsland(1000, "sink", "sink", 1000 + O.ORIGIN_MS), false);
    assert.strictEqual(O.fromIsland(1000, "sink", "light", 1100), false);
    assert.strictEqual(O.fromIsland(1000, "light", "brightness", 1100), true);
    assert.strictEqual(O.fromIsland(0, "sink", "sink", 5), false);
    assert.strictEqual(O.fromIsland(2000, "sink", "sink", 1000), false);
});

test("the sun shines brighter as the screen does", () => {
    const lo = O.sunLook(0.1), mid = O.sunLook(0.5), hi = O.sunLook(1);
    for (const k of ["core", "coreAlpha", "rayLen", "rays", "glow", "glowSize"]) {
        assert.ok(lo[k] < mid[k] && mid[k] < hi[k], k + " grows with the level");
    }
    assert.strictEqual(O.sunLook(0).rays, 0);         // at the bottom, no rays at all
    assert.strictEqual(O.sunLook(0).glow, 0);
    assert.strictEqual(O.sunLook(1).coreAlpha, 1);
    assert.deepStrictEqual(J(O.sunLook(5)), J(O.sunLook(1)));
    assert.ok(O.sunLook(1).rayFrom + O.sunLook(1).rayLen <= 0.5, "the rays stay inside the icon");
});
