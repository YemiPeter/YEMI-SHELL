// Tests for the small pure helpers in modules/pill/lib: keychord.js, fuzzy.js.
const test = require("node:test");
const assert = require("node:assert/strict");
const { load } = require("./load");
const K = load("keychord.js");
const F = load("fuzzy.js");
const plain = x => JSON.parse(JSON.stringify(x));

const SUPER = 0x10000000, CTRL = 0x04000000, ALT = 0x08000000, SHIFT = 0x02000000;

test("chord: letters, digits, named keys, function keys", () => {
    assert.equal(K.chord(0x4b, SUPER), "SUPER + K");
    assert.equal(K.chord(0x31, 0), "1");
    assert.equal(K.chord(0x01000004, SUPER | SHIFT), "SUPER + SHIFT + Return");
    assert.equal(K.chord(0x20, ALT), "ALT + Space");
    assert.equal(K.chord(0x01000030, 0), "F1");
    assert.equal(K.chord(0x01000052, 0), "F35");
    assert.equal(K.chord(0x2e, CTRL), "CTRL + period");
});

test("chord: modifier order is stable and a bare modifier returns null", () => {
    assert.equal(K.chord(0x41, SUPER | CTRL | ALT | SHIFT), "SUPER + CTRL + ALT + SHIFT + A");
    for (const k of [0x01000020, 0x01000021, 0x01000022, 0x01000023, 0x01000024])
        assert.equal(K.chord(k, SUPER), null);
    assert.equal(K.chord(0x7fffffff, 0), null);          // unknown key
});

const E = [
    { id: "a", name: "Firefox", genericName: "Web Browser", keywords: ["internet", "www"] },
    { id: "b", name: "Files", keywords: ["folder"] },
    { id: "c", name: "Fish shell terminal" },
    { id: "d", name: "Hidden", noDisplay: true },
    { id: "e", name: "Calculator" }
];
const names = list => plain(list.map(e => e.name));

test("rank: empty query lists visible entries by usage, then name", () => {
    assert.deepEqual(names(F.rank(E, "", {})), ["Calculator", "Files", "Firefox", "Fish shell terminal"]);
    assert.deepEqual(names(F.rank(E, "  ", { c: 5, e: 1 })), ["Fish shell terminal", "Calculator", "Files", "Firefox"]);
});

test("rank: prefix beats substring beats subsequence; hidden entries never appear", () => {
    assert.equal(F.rank(E, "fi", {})[0].name, "Files");               // prefix matches first, name order
    assert.deepEqual(names(F.rank(E, "fi", {})).slice(0, 3), ["Files", "Firefox", "Fish shell terminal"]);
    assert.equal(F.rank(E, "hidden", {}).length, 0);
    assert.deepEqual(names(F.rank(E, "brow", {})), ["Firefox"]);       // generic name
    assert.deepEqual(names(F.rank(E, "www", {})), ["Firefox"]);        // keyword
    assert.deepEqual(names(F.rank(E, "fx", {})), ["Firefox"]);         // subsequence
    assert.equal(F.rank(E, "zzzz", {}).length, 0);
});

test("rank: usage breaks ties within the same match quality", () => {
    assert.equal(F.rank(E, "fi", { a: 9 })[0].name, "Firefox");
});

test("rank: tolerates missing usage and odd entries", () => {
    assert.equal(F.rank(E, "calc").length, 1);
    assert.equal(F.rank([{ name: "X" }], "x", null).length, 1);
    assert.deepEqual(plain(F.rank([], "x")), []);
});
