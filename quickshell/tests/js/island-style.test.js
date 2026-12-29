// Tests for modules/island/lib/style.js (which bar style the shell loads).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const S = load("style.js", ISLAND);

test("normalizeBarStyle accepts the three styles and falls back to pill", () => {
    assert.equal(S.normalizeBarStyle("island"), "island");
    assert.equal(S.normalizeBarStyle("mac"), "mac");
    assert.equal(S.normalizeBarStyle("quick" + "intosh"), "mac");      // how it was saved until 2026-12-28
    assert.equal(S.normalizeBarStyle("yemi-shell"), "mac");           // what the Mac tile in Settings saved by mistake, until 2026-12-29
    assert.equal(S.normalizeBarStyle("pill"), "pill");
    for (const v of [undefined, null, "", "Island", "notch", "YEMI SHELL", 1]) assert.equal(S.normalizeBarStyle(v), "pill");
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

test("the date and time are on the bar or on the island, never both (Mac); always on the island where there is no bar", () => {
    assert.equal(S.islandShowsTime("mac", false, "twotone"), false);
    assert.equal(S.islandShowsTime("mac", undefined, "twotone"), false);
    assert.equal(S.islandShowsTime("mac", true, "day"), true);
    // resting clock off: the island has nowhere to show them, so the bar keeps them
    assert.equal(S.islandShowsTime("mac", true, "off"), false);
    for (const on of [true, false]) assert.equal(S.islandShowsTime("island", on, "twotone"), true);
});
