// The island's volume and brightness displays (qi/yemi/notchosd/notchosd.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchosd/notchosd.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.O={STEPS,STEP_MIN,STEP_MAX,stepHeight,pctSize,bouncePeak,rippleDelay,ORIGIN_MS,steps,pct,kindOf,icon,label,fromIsland,sunLook,glyph,GLYPHS};", C);
const O = C.O;
const J = v => JSON.parse(JSON.stringify(v));

test("14 rising steps, boost past 100%", () => {
    assert.strictEqual(O.STEPS, 14);
    assert.deepStrictEqual(J(O.steps(0)), { lit: 0, boost: false });
    assert.deepStrictEqual(J(O.steps(0.5)), { lit: 7, boost: false });
    assert.deepStrictEqual(J(O.steps(1)), { lit: 14, boost: false });
    assert.deepStrictEqual(J(O.steps(1.3)), { lit: 14, boost: true });
    assert.deepStrictEqual(J(O.steps(-1)), { lit: 0, boost: false });
    assert.strictEqual(O.pct(0.634), "63%");
    assert.strictEqual(O.stepHeight(0), O.STEP_MIN);
    assert.strictEqual(O.stepHeight(13), O.STEP_MAX);
    for (let i = 1; i < 14; i++) assert.ok(O.stepHeight(i) >= O.stepHeight(i - 1), "rising at " + i);
    assert.strictEqual(O.pctSize(0), 10);
    assert.strictEqual(O.pctSize(1), 17);
    assert.strictEqual(O.pctSize(1.4), 17);
    assert.ok(O.pctSize(0.2) < O.pctSize(0.8));
});

test("the bounce: the newest step springs, a short ripple behind it", () => {
    assert.strictEqual(O.bouncePeak(7, 6, 1), 1.45);
    assert.strictEqual(O.bouncePeak(7, 6, -1), 0.8);
    assert.ok(O.bouncePeak(7, 5, 1) > O.bouncePeak(7, 4, 1) && O.bouncePeak(7, 4, 1) > 1);
    assert.strictEqual(O.bouncePeak(7, 2, 1), 1);       // far behind: still
    assert.strictEqual(O.bouncePeak(7, 9, 1), 1);       // unlit: still
    assert.strictEqual(O.bouncePeak(0, 0, 1), 1);
    assert.strictEqual(O.rippleDelay(7, 6), 0);
    assert.strictEqual(O.rippleDelay(7, 4), 56);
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

test("the raised key's glyph follows the icon", () => {
    assert.strictEqual(O.glyph("sink", 0.8, false), "\u{f057e}");
    assert.strictEqual(O.glyph("sink", 0.3, false), "\u{f057f}");
    assert.strictEqual(O.glyph("sink", 0.8, true), "\u{f0581}");
    assert.strictEqual(O.glyph("source", 0.5, false), "\u{f036c}");
    assert.strictEqual(O.glyph("source", 0.5, true), "\u{f036d}");
    assert.strictEqual(O.glyph("brightness", 0.5, false), "");   // brightness draws its own sun
});
