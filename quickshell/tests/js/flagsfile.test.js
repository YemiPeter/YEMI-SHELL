// singletons/flagsfile.js: flags.json is taken in and written setting by setting.
const { test } = require("node:test");
const assert = require("node:assert");
const path = require("node:path");
const { load } = require("./load.js");
const F = load("flagsfile.js", path.resolve(__dirname, "../../singletons"));
const plain = x => JSON.parse(JSON.stringify(x));

test("what the other program changed is taken over, what changed here since is not undone", () => {
    const known = { a: 1, b: 1, c: [1] };
    assert.deepStrictEqual(plain(F.news({ a: 2, b: 1, c: [1] }, known, { a: 1, b: 1, c: [1] })), { a: 2 });
    assert.deepStrictEqual(plain(F.news({ a: 1, b: 2, c: [1] }, known, { a: 5, b: 1, c: [1] })), { b: 2 });       // a is newer here
    assert.deepStrictEqual(plain(F.news({ a: 1, b: 1, c: [1] }, known, { a: 1, b: 1, c: [1, 2] })), {});          // an old file, read late
    assert.deepStrictEqual(plain(F.news({ a: 1, b: 1, c: [1, 2] }, known, { a: 1, b: 1, c: [1] })), { c: [1, 2] });
});

test("a setting that is missing in the file, or that only the file has, changes nothing here", () => {
    assert.deepStrictEqual(Object.keys(F.news({ z: 1 }, {}, { a: 1 })), []);
    assert.deepStrictEqual(plain(F.news({ a: 2 }, {}, { a: 1 })), { a: 2 });                                       // never read before
});

test("a value of another kind is not taken", () => {
    const mine = { n: 1, s: "a", b: true, l: [1], o: {} };
    assert.deepStrictEqual(Object.keys(F.news({ n: "big", s: 7, b: "yes", l: 5, o: 3 }, {}, mine)), []);
    assert.deepStrictEqual(plain(F.news({ n: 1.5, s: "", b: false, l: [], o: { x: 1 } }, {}, mine)), { n: 1.5, s: "", b: false, l: [], o: { x: 1 } });
    assert.deepStrictEqual(plain(F.news({ n: null, l: null }, {}, mine)), { l: null });                            // put back to how it comes
    assert.deepStrictEqual(plain(F.news({ l: ["a"] }, {}, { l: null })), { l: ["a"] });
});

test("what is written has every setting, and the ones this version does not know", () => {
    assert.deepStrictEqual(plain(F.whole({ a: 1, later: 7 }, { a: 2, b: 3 })), { a: 2, later: 7, b: 3 });
    assert.strictEqual(F.text({ b: 1, a: [true] }), '{\n    "a": [\n        true\n    ],\n    "b": 1\n}\n');
    assert.deepStrictEqual(plain(F.parse(F.text({ b: 1, a: { y: 1, x: 2 } }))), { a: { y: 1, x: 2 }, b: 1 });
});

test("half a file, or something else than settings, is not taken", () => {
    for (const t of ["", "{\"a\": 1", "[1]", "null", "7"]) assert.strictEqual(F.parse(t), null, t);
});
