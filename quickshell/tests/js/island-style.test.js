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
