// The island's material: solid grey, or dynamic (leaning to the wallpaper) (qi/yemi/islandtint.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/islandtint.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.T={MATERIALS,normMaterial,mix,colours,LEAN};", C);
const T = C.T;
const base = { island: "#17181b", islandTop: "#1b1c20", pop: "#1c1d21", cardTop: "#393a41", cardBottom: "#24252a",
               pill: "#2b2c32", pillHover: "#3d3e45", well: "#1f2024", track: "#2a2b30" };
const green = { surface_container: "#071807", surface_container_high: "#0a240a", surface_container_highest: "#0d300d" };

test("two materials so far, dynamic by default", () => {
    assert.deepStrictEqual(JSON.parse(JSON.stringify(T.MATERIALS)), ["solid", "dynamic"]);
    assert.strictEqual(T.normMaterial("solid"), "solid");
    assert.strictEqual(T.normMaterial("glass"), "dynamic");
    assert.strictEqual(T.normMaterial(undefined), "dynamic");
});

test("mixing: ends, middle, a colour with alpha, a bad colour", () => {
    assert.strictEqual(T.mix("#000000", "#ffffff", 0), "#000000");
    assert.strictEqual(T.mix("#000000", "#ffffff", 1), "#ffffff");
    assert.strictEqual(T.mix("#000000", "#ffffff", 0.5), "#808080");
    assert.strictEqual(T.mix("#ff17181b", "#17181b", 0.5), "#17181b");
    assert.strictEqual(T.mix("#17181b", "nope", 0.5), "#17181b");
});

test("solid keeps the greys; dynamic leans toward the wallpaper, never all the way", () => {
    assert.deepStrictEqual(JSON.parse(JSON.stringify(T.colours("solid", base, green))), base);
    const d = T.colours("dynamic", base, green);
    assert.notStrictEqual(d.island, base.island);
    const g = h => parseInt(h.slice(3, 5), 16), r = h => parseInt(h.slice(1, 3), 16);
    assert.ok(g(d.island) - r(d.island) > 3, "greener than it is red: " + d.island);
    assert.ok(d.island !== green.surface_container_high, "not the deep scheme colour");
    assert.strictEqual(d.island, T.mix(base.island, green.surface_container_high, T.LEAN));
    assert.deepStrictEqual(JSON.parse(JSON.stringify(T.colours("dynamic", base, null))), base);   // no scheme yet: the greys
});
