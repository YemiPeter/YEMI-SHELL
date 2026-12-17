// Tests for modules/island/lib/wave.js (the media page's wavy progress line).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const W = load("wave.js", ISLAND);

const pts = d => (d.match(/-?\d+(\.\d+)?/g) || []).map(Number);

test("wavePath: starts at the left on the centre line, ends where the played part ends", () => {
    const d = W.wavePath(200, 20, 0.5, 3, 14, 0);
    const p = pts(d);
    assert.equal(d[0], "M");
    assert.deepEqual(p.slice(0, 2), [0, 10]);
    assert.ok(Math.abs(p[p.length - 2] - 100) < 1e-6, "ends at x=100, got " + p[p.length - 2]);
});

test("wavePath: stays within the amplitude around the centre", () => {
    const p = pts(W.wavePath(300, 20, 1, 3, 14, 1.3));
    for (let i = 1; i < p.length; i += 2) assert.ok(p[i] >= 7 - 1e-6 && p[i] <= 13 + 1e-6, "y " + p[i]);
});

test("wavePath: amplitude 0 is a flat line (paused)", () => {
    const p = pts(W.wavePath(120, 20, 1, 0, 14, 2));
    for (let i = 1; i < p.length; i += 2) assert.equal(p[i], 10);
});

test("wavePath: nothing played is just a point; progress is clamped", () => {
    assert.equal(W.wavePath(200, 20, 0, 3, 14, 0), "M0 10");
    const p = pts(W.wavePath(200, 20, 2, 3, 14, 0));
    assert.ok(Math.abs(p[p.length - 2] - 200) < 1e-6);
});

test("wavePath: the phase moves the wave (it travels while playing)", () => {
    // wavelength 8: at x=2 the wave is a quarter turn in. Phase 0 -> crest; phase pi/2 -> centre.
    const a = pts(W.wavePath(200, 20, 1, 3, 8, 0)), b = pts(W.wavePath(200, 20, 1, 3, 8, Math.PI / 2));
    assert.equal(a[2], 2); assert.ok(Math.abs(a[3] - 13) < 0.01, "crest " + a[3]);
    assert.ok(Math.abs(b[3] - 10) < 0.01, "centre " + b[3]);
});
