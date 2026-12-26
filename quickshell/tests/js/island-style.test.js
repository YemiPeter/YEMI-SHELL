// Tests for modules/island/lib/style.js (which bar style the shell loads).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const S = load("style.js", ISLAND);

test("normalizeBarStyle accepts the three styles and falls back to pill", () => {
    assert.equal(S.normalizeBarStyle("island"), "island");
    assert.equal(S.normalizeBarStyle("quickintosh"), "quickintosh");
    assert.equal(S.normalizeBarStyle("pill"), "pill");
    for (const v of [undefined, null, "", "Island", "notch", "Quickintosh", 1]) assert.equal(S.normalizeBarStyle(v), "pill");
});

test("islandReserve: the strip fits the small island (gap + pill); nothing in fullscreen", () => {
    assert.equal(S.islandReserve(8, 36, false), 44);
    assert.equal(S.islandReserve(12, 54, false), 66);
    assert.equal(S.islandReserve(8, 36, true), 0);
});

test("the Original Island is parked: the Island and Mac styles always show the Dynamic Mac Island", () => {
    assert.equal(S.ORIGINAL_ISLAND_PARKED, true);
    for (const v of ["island", "notch", "rosa", undefined, ""]) assert.equal(S.islandKind(v), "rosa");
});
