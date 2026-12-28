// The bell beside the date (qi/yemi/bar/bell.js; docs/BAR.md, step 3).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const B = load("bell.js", path.resolve(__dirname, "../../qi/yemi/bar"));
const film = f => Array.from({ length: B.RING + 101 }, (_, ms) => f(ms));

test("it swings to both sides, less each time, and ends hanging still", () => {
    const s = film(B.swing), tops = s.filter((v, i) => i && i < s.length - 1 && Math.abs(v) > 0.3 && Math.abs(v) >= Math.abs(s[i - 1]) && Math.abs(v) > Math.abs(s[i + 1]));
    assert.ok(tops.length >= 5, "swings: " + tops.length);
    tops.forEach((v, i) => { if (i) { assert.ok(Math.sign(v) !== Math.sign(tops[i - 1])); assert.ok(Math.abs(v) < Math.abs(tops[i - 1])); } });
    assert.ok(Math.abs(tops[0]) > 14 && Math.abs(tops[0]) < 26);
    assert.strictEqual(B.swing(0), 0); assert.strictEqual(B.swing(B.RING), 0); assert.strictEqual(B.swing(-5), 0);
    for (let i = 1; i < s.length; i++) assert.ok(Math.abs(s[i] - s[i - 1]) < 0.6, "jumps at " + i);
});
test("the clapper follows a little later, to the other side, and stays under the bell", () => {
    const c = film(B.clap), s = film(B.swing), first = a => a.findIndex((v, i) => Math.abs(v) > Math.abs(a[i + 1]));
    assert.strictEqual(first(c) - first(s), B.LATE);
    assert.ok(c[first(c)] * s[first(s)] < 0); assert.ok(Math.max(...c.map(Math.abs)) < 3);
});
test("a new one goes on from where the bell is", () => {
    assert.strictEqual(B.angle(0, 11), 11); assert.ok(Math.abs(B.angle(400, 11) - B.swing(400)) < 0.2);
    assert.ok(B.again(0, false)); assert.ok(!B.again(100, true)); assert.ok(B.again(B.AGAIN, true));
    assert.strictEqual(B.angle(B.RING, 11), 0);
});
test("3 px from the date's pill, whose item keeps an empty edge", () => {
    assert.strictEqual(B.gap("twotone") + B.EDGE, 3); assert.strictEqual(B.gap("plain"), 3);
});
test("the words", () => { assert.strictEqual(B.words(1), "1 new notification"); assert.strictEqual(B.words(12), "12 new notifications"); });
