// Tests for modules/island/lib/workspace.js (the small workspace tick in the island).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const W = load("workspace.js", ISLAND);

test("workspaceLabel: the name when it was given one, else the number", () => {
    assert.equal(W.workspaceLabel({ id: 3, name: "3" }), "3");
    assert.equal(W.workspaceLabel({ id: 4, name: "web" }), "web");
    assert.equal(W.workspaceLabel({ id: 5, name: "" }), "5");
    assert.equal(W.workspaceLabel({ id: -98, name: "special:magic" }), "magic");
    assert.equal(W.workspaceLabel(null), "");
});

test("the tick is short: quick roll, about a second on screen", () => {
    assert.ok(W.rollMs <= 200, "roll " + W.rollMs);
    assert.ok(W.holdMs >= 700 && W.holdMs <= 1200, "hold " + W.holdMs);
});
