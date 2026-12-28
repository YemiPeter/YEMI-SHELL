// The Mac style's bar: its size and what its button shows (qi/yemi/bar/bar.js; docs/BAR.md).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const B = load("bar.js", path.resolve(__dirname, "../../qi/yemi/bar"));

test("the size the owner drew: 8 from the top, 36 high, 44 kept free, and a centre line for the island", () => {
    assert.deepStrictEqual([B.TOP, B.HEIGHT, B.SIDE, B.GAP, B.ZONE], [8, 36, 12, 8, 44]);
    assert.strictEqual(B.LINE / 2, B.TOP + B.HEIGHT / 2);
});
test("a connected cable or phone wins over Wi-Fi", () => {
    assert.strictEqual(B.link(true, true, { strength: 90 }).kind, "cable");
    assert.strictEqual(B.link(true, false, null).off, false);
});
test("Wi-Fi: full, weak, and faint when off or not connected", () => {
    const k = (on, a) => { const x = B.link(false, on, a); return x.kind + (x.off ? " off" : ""); };
    assert.strictEqual(k(true, { strength: 80 }), "wifi");
    assert.strictEqual(k(true, { strength: 0.8 }), "wifi");      // Quickshell gives 0..1, nmcli 0..100
    assert.strictEqual(k(true, { strength: 39 }), "wifi2");
    assert.strictEqual(k(true, { strength: 0.2 }), "wifi2");
    assert.strictEqual(k(true, null), "wifi off");
    assert.strictEqual(k(false, { strength: 80 }), "wifi off");
});
test("the battery picture is never empty and never overflows", () => {
    assert.deepStrictEqual([0, 50, 100, 130].map(B.charge), [1.5, 8, 16, 16]);
});
test("dark text gets a light pill, light text a dark one", () => {
    assert.strictEqual(B.needsLightPill(0.09, 0.09, 0.1), true);
    assert.strictEqual(B.needsLightPill(0.98, 0.98, 0.98), false);
    assert.strictEqual(B.needsLightPill(0.45, 0.83, 0.99), false);
});
test("the button's colours: a pill or only the icons, and turned round while it is open", () => {
    const lk = { stage: "stage", text: "text", accent: "accent", accentInk: "ink" }, light = { r: .98, g: .98, b: .98 }, dark = { r: .09, g: .09, b: .1 };
    const p = (...a) => { const x = B.paint(...a, lk); return [x.back, x.ink]; };
    assert.deepStrictEqual(p(false, true, "auto", dark), ["stage", "text"]);         // on its own pill it does not need the wallpaper's colour
    assert.deepStrictEqual(p(false, false, "auto", dark), ["transparent", dark]);
    assert.deepStrictEqual(p(true, true, "auto", dark), ["accent", "ink"]);
    assert.deepStrictEqual(p(true, false, "dark", dark), ["stage", "text"]);
    assert.deepStrictEqual(p(false, true, "light", light), ["stage", "text"]);
    assert.deepStrictEqual(p(false, true, "dark", dark), ["#f3f4f6", dark]);
    assert.deepStrictEqual(p(false, true, "custom", light), ["stage", light]);
});
test("the button's words", () => {
    assert.strictEqual(B.words({ kind: "wifi", off: false }, "Home", false, 48.4, 82), "Controls: Wi-Fi Home, volume 48 percent, battery 82 percent");
    assert.strictEqual(B.words({ kind: "wifi", off: true }, "", true, 48, -1), "Controls: Not connected, sound off");
    assert.strictEqual(B.words({ kind: "cable", off: false }, "", false, 0, 5), "Controls: Cable connected, volume 0 percent, battery 5 percent");
});
