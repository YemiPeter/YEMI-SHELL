// Tests for qi/yemi/barclock/barclock.js (the date and time on the bar).
const test = require("node:test");
const assert = require("node:assert/strict");
const B = require("../../qi/yemi/barclock/barclock.js");

test("the owner's six designs and four fonts, the first of each the default", () => {
    assert.deepEqual(B.DESIGNS.map(d => d.key), ["twotone", "tiles", "light", "badge", "split", "plain"]);
    assert.deepEqual(B.FONTS.map(f => f.family), ["Space Grotesk", "Oxanium", "Roboto Condensed", "JetBrainsMono Nerd Font"]);
    for (const bad of [undefined, "", "day", 3]) { assert.equal(B.design(bad), "twotone"); assert.equal(B.font(bad).key, "grotesk"); }
    assert.equal(B.design("plain"), "plain");
    assert.equal(B.label("plain"), "No pill"); assert.equal(B.label("nonsense"), "Two tones");
    assert.equal(B.font("mono").key, "mono");
});
test("sizes are whole pixels (QML refuses others)", () => { for (const f of B.FONTS) assert.ok(Number.isInteger(f.size)); });
test("only the narrow designs leave the month out", () => {
    assert.deepEqual(B.DESIGNS.filter(d => B.dateFormat(d.key) === "ddd d").map(d => d.key), ["light", "badge"]);
});
