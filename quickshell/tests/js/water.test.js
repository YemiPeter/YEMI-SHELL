// The battery's water behaves like water (qi/yemi/barpanel/water.js; docs/BAR.md).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const W = load("water.js", path.resolve(__dirname, "../../qi/yemi/barpanel"));
const mean = s => s.y.reduce((a, b) => a + b, 0) / s.y.length, peak = s => Math.max(...s.y.map(Math.abs));
const cell = level => { const s = W.make(292, 112, level); let n = 1; s.rand = () => (n = n * 16807 % 2147483647) / 2147483647; return s; };
const go = (s, sec, plugged) => { for (let i = 0; i < sec * 120; i++) W.step(s, 1 / 120, plugged); };

test("the surface stands as high as the battery is full", () => {
    for (const f of [0.25, 0.5, 0.82]) assert.ok(Math.abs(W.make(292, 112, f).top - 112 * (1 - f)) < 0.01, "level " + f);
    assert.ok(W.make(292, 112, 1).top > 5, "a full one still has room for a wave");
    assert.ok(W.make(292, 112, 0).top < 112, "an empty one still shows some water");
});
test("a push makes a wave that travels and bounces, and the amount of water never changes", () => {
    const s = cell(0.6); W.push(s, 0.1, 300, 0.05); go(s, 0.05);
    assert.ok(Math.abs(s.y[7]) > 1, "it moves where it was pushed");
    const far = Math.abs(s.y[68]); go(s, 0.8);
    assert.ok(Math.max(Math.abs(s.y[68]), far) > 0.2, "it reaches the other side");
    assert.ok(Math.abs(mean(s)) < 1e-9, "mean " + mean(s));
});
test("gravity: a tilted surface levels out and comes to rest", () => {
    const s = cell(0.6); W.tilt(s, 0.9);
    assert.ok(!W.settled(s)); go(s, 20, false);
    const q = cell(0.6); q.bubbles.push({}); assert.ok(!W.settled(q), "a bubble is still on its way");
    assert.ok(W.settled(s), "peak " + peak(s));
});
test("while it charges it keeps moving, bubbles rise and pop, drops fall back, nothing leaves the cell", () => {
    const s = cell(0.82); let bubbles = 0, drops = 0, popped = 0;
    for (let i = 0; i < 20 * 120; i++) {
        const had = s.bubbles.length; W.step(s, 1 / 120, true);
        bubbles = Math.max(bubbles, s.bubbles.length); drops = Math.max(drops, s.drops.length); if (s.bubbles.length < had) popped++;
        assert.ok(peak(s) <= s.top, "over the rim"); assert.ok(peak(s) <= s.h - s.top, "below the floor");
        for (const d of s.drops) assert.ok(d.x >= 0 && d.x <= s.w);
    }
    assert.ok(bubbles > 1 && bubbles < 60 && popped > 20 && drops > 0, [bubbles, popped, drops].join());
    assert.ok(!W.settled(s));
    go(s, 20, false); assert.ok(W.settled(s) && s.bubbles.length === 0, "unplugged it settles");
});
test("a nearly empty and a full battery stay inside too", () => {
    for (const f of [0, 0.03, 1]) { const s = cell(f); for (let i = 0; i < 1200; i++) { W.step(s, 1 / 120, true); assert.ok(peak(s) <= Math.min(s.top, s.h - s.top) + 1e-9, "level " + f); } }
});
test("a long gap (the panel was closed) is not caught up all at once", () => {
    const s = cell(0.5); W.run(s, 60000, true); assert.ok(s.t <= 0.0501);
    const q = cell(0.5); for (let i = 0; i < 60; i++) W.run(q, 1000 / 60, true); assert.ok(Math.abs(q.t - 1) < 0.02, "real time: " + q.t);
});
test("colours: green while charging, warnings when low", () => {
    assert.strictEqual(W.colours(5, true).rim, "#b9f7a0");
    const b = p => W.colours(p, false).body[1];
    assert.ok(b(10) !== b(11) && b(20) !== b(21) && b(21) === b(100));
});
