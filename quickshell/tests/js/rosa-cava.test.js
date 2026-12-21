// rosa's island visualiser bridge (qi/rosa/services/CavaBars.js): the shell's cava frame folds
// into rosa's 12 bars between 0 and 1.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/rosa/services/CavaBars.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.fold=fold;this.ease=ease;this.zeros=zeros;", C);

test("50 bars of 0..1000 fold into 12 bars of 0..1", () => {
    const pts = Array.from({ length: 50 }, (_, i) => (i < 25 ? 0 : 1000));
    const out = C.fold(pts, 12, 1000);
    assert.equal(out.length, 12);
    assert.equal(out[0], 0);
    assert.equal(out[11], 1);
    assert.ok(out.every(v => v >= 0 && v <= 1));
    assert.equal(C.fold(Array(50).fill(500), 12, 1000)[5], 0.5);
});

test("empty frame gives zeros; values above max are capped", () => {
    assert.deepEqual(Array.from(C.fold([], 12, 1000)), Array(12).fill(0));
    assert.equal(C.fold([5000, 5000], 2, 1000)[0], 1);
});

test("easing moves part of the way", () => {
    assert.deepEqual(Array.from(C.ease([0, 1], [1, 0], 0.5)), [0.5, 0.5]);
});
