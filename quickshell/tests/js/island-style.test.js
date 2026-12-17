// Tests for modules/island/lib/style.js (which bar style the shell loads).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const S = load("style.js", ISLAND);

test("normalizeBarStyle accepts the two styles and falls back to pill", () => {
    assert.equal(S.normalizeBarStyle("island"), "island");
    assert.equal(S.normalizeBarStyle("pill"), "pill");
    for (const v of [undefined, null, "", "Island", "notch", 1]) assert.equal(S.normalizeBarStyle(v), "pill");
});

test("pillShown: in island style the pill draws only for a surface or quick record", () => {
    assert.equal(S.pillShown(false, false, "rest"), true);
    assert.equal(S.pillShown(false, false, "toast"), true);
    assert.equal(S.pillShown(true, false, "rest"), false);
    assert.equal(S.pillShown(true, false, "toast"), false);
    assert.equal(S.pillShown(true, false, "osd"), false);
    assert.equal(S.pillShown(true, true, "settings"), true);
    assert.equal(S.pillShown(true, false, "quickChoose"), true);
    assert.equal(S.pillShown(true, false, "quickCount"), true);
});

test("islandReserve: the strip fits the small island (gap + pill); nothing in fullscreen", () => {
    assert.equal(S.islandReserve(8, 36, false), 44);
    assert.equal(S.islandReserve(12, 54, false), 66);
    assert.equal(S.islandReserve(8, 36, true), 0);
});
