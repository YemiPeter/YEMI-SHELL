// The island's volume and brightness displays (qi/yemi/notchosd/notchosd.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchosd/notchosd.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.O={ORIGIN_MS,HOLD_MS,ECHO_MS,route,pct,kindOf,icon,label,fromIsland,sunLook,glyph,GLYPHS};", C);
const O = C.O;
const J = v => JSON.parse(JSON.stringify(v));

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

test("who shows a change", () => {
    const none = { at: 0, channel: "" }, told = (kind, value, at, muted) => ({ kind, value, muted: !!muted, at });
    assert.strictEqual(O.route(undefined, none, false, "sink", 0.5, false, 9000), "island");
    assert.strictEqual(O.route(undefined, none, true, "sink", 0.5, false, 9000), "side");          // the island is held open
    assert.strictEqual(O.route(undefined, { at: 8800, channel: "sink" }, false, "sink", 0.5, false, 9000), "side");
    const T = told("light", 0.43, 9000);
    assert.strictEqual(O.route(T, none, false, "brightness", 0.7, false, 9100), "told");           // still on its way
    assert.strictEqual(O.route(T, none, false, "brightness", 0.427, false, 11000), "told");        // late and rounded
    assert.strictEqual(O.route(T, none, true, "brightness", 0.427, false, 11000), "told");
    assert.strictEqual(O.route(T, none, false, "brightness", 0.48, false, 11000), "island");       // the keys, a step further
    assert.strictEqual(O.route(T, none, false, "brightness", 0.43, false, 9000 + O.ECHO_MS), "island");
    assert.strictEqual(O.route(T, none, false, "sink", 0.43, false, 9100), "island");              // another level
    assert.strictEqual(O.route(T, none, false, "brightness", 0.43, false, 8000), "island");        // the clock was set back
    assert.strictEqual(O.route(told("volume", 0.43, 9000, true), none, false, "sink", 0.43, false, 10000), "island");   // unmuted with the key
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
