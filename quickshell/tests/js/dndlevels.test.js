// Do Not Disturb's levels (qi/yemi/dnd/dndlevels.js; owner, 2026-12-28).
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/dnd/dndlevels.js"), "utf8").replace(".pragma library", "");
const C = {}; vm.runInNewContext(src + "\nthis.X={LEVELS,level,passes};", C);
const X = C.X;
test("each level lets through what it says", () => {
    const kinds = [{}, { favourite: true }, { allowed: true }, { critical: true }];
    const table = { quiet: [1, 1, 1, 1], dnd: [0, 1, 1, 1], game: [0, 0, 0, 1], silent: [0, 0, 0, 0] };
    assert.deepStrictEqual([...X.LEVELS.map(l => l.key)], Object.keys(table));      // lightest first
    for (const k in table) {
        assert.deepStrictEqual(kinds.map(n => X.passes(true, k, n) ? 1 : 0), table[k], k);
        assert.ok(kinds.every(n => X.passes(false, k, n)), k + " while off");
    }
});
test("an unknown level is plain Do Not Disturb", () => {
    assert.strictEqual(X.level("x").key, "dnd");
    assert.strictEqual(X.passes(true, undefined, { favourite: true }), true);
    assert.strictEqual(X.passes(true, undefined, {}), false);
});
