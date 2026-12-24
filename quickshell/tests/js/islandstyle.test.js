// The island's one design as shared values (qi/yemi/islandstyle.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

function load(rel, names) {
    const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/" + rel), "utf8").replace(".pragma library", "");
    const C = {};
    vm.runInNewContext(src + "\nthis.X={" + names + "};", C);
    return C.X;
}
const S = load("islandstyle.js", "C,R,S,SHADOW,T,step,ICON_FONT");
const W = load("notchwidgets/notchwidgets.js", "CARD_R,CARD_H,PAD,GAP");
const N = load("notchhome/notchhome.js", "CARD_PAD,CARD_GAP");

test("the cards and Home use the shared values", () => {
    assert.strictEqual(W.CARD_R, S.R.card);
    assert.strictEqual(W.PAD, S.S.margin);
    assert.strictEqual(W.GAP, S.S.gap);
    assert.strictEqual(N.CARD_PAD, S.S.pad);
    assert.strictEqual(N.CARD_GAP, S.S.gap);
});

test("rounded rectangles, never ovals", () => {
    assert.ok(S.R.card * 2 < W.CARD_H / 2, "a card's corners stay small next to its height");
    assert.ok(S.R.island > S.R.card);
});

test("the card is lit from the top and still lighter than the island", () => {
    const lum = h => { const n = parseInt(h.slice(1, 7), 16); return ((n >> 16) & 255) + ((n >> 8) & 255) + (n & 255); };
    assert.ok(lum(S.C.cardTop) > lum(S.C.cardBottom));
    assert.ok(lum(S.C.cardBottom) > lum(S.C.island));
    assert.ok(lum(S.C.pill) > lum(S.C.island));
});

test("one short text scale; old sizes map to the nearest step", () => {
    const sizes = Object.values(S.T);
    assert.ok(sizes.length <= 8);
    assert.deepStrictEqual(sizes.slice().sort((a, b) => a - b), sizes);
    assert.strictEqual(S.step(9.5), "xs");
    assert.strictEqual(S.step(11.5), "md");     // halves go up
    assert.strictEqual(S.step(12.5), "lg");
    assert.strictEqual(S.step(14), "lg");
    assert.strictEqual(S.step(17), "xl");
    assert.strictEqual(S.step(44), "d3");
    assert.strictEqual(S.step(26), "d1");
});
