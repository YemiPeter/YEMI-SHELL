// The bar at the screen's edge: its sun, moon and speaker (qi/yemi/notchosd/side.js).
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const C = {};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchosd/side.js"), "utf8").replace(".pragma library", "") + "\nthis.S={COLUMN,INSIDE,FOOT,MARK,RAY,DARK,MOON,WAVES,cl,sun,dark,moon,wave,arc};", C);
const S = C.S;
const nums = d => d.match(/-?\d+(\.\d+)?/g).map(Number);

test("the sun: disc and rays shrink with the level, down to dots, and stay in their room", () => {
    let was = null;
    for (let i = 0; i <= 20; i++) {
        const s = S.sun(i / 20);
        assert.ok(s.end <= S.MARK / 2 && s.ray >= S.RAY && s.end - s.ray > s.core + 3, "at " + i / 20);
        if (was) assert.ok(s.core > was.core && s.end > was.end && s.ray >= was.ray);
        was = s;
    }
    assert.strictEqual(S.sun(0).ray, S.RAY); assert.ok(S.sun(1).ray > 3 * S.RAY);
    assert.deepStrictEqual({ ...S.sun(9) }, { ...S.sun(1) });
});
test("everything fits in the column, clear of its edges", () => {
    const half = S.MARK / 2 * S.INSIDE;
    assert.ok(half + S.COLUMN.edge < S.COLUMN.w / 2 && half < S.FOOT && S.FOOT < S.COLUMN.h / 3);
});
test("the moon comes at the very bottom and does not flicker at the border", () => {
    assert.strictEqual(S.dark(0.01, false), true); assert.strictEqual(S.dark(0.2, true), false);
    assert.strictEqual(S.dark(0.07, false), false); assert.strictEqual(S.dark(0.07, true), true);
});
test("the bite: a whole disc first, then a crescent open to the upper right", () => {
    assert.strictEqual((S.moon(0).match(/A25,25/g) || []).length, 2);
    const p = nums(S.moon(1)), lower = [p[0], p[1]], upper = [p[7], p[8]];
    for (const [x, y] of [lower, upper]) assert.ok(Math.abs(Math.hypot(x, y) - S.MOON.r) < 0.1, "the tips lie on the disc");
    assert.ok(lower[0] > 0 && upper[1] < 0 && lower[0] > upper[0] && lower[1] > upper[1]);
    assert.strictEqual(p[5], 1, "the long way round the outside"); assert.ok(!S.moon(1.1).includes("NaN") && !S.moon(0.5).includes("NaN"));
});
test("the speaker's waves come one after the other, each a dot at first", () => {
    assert.strictEqual(S.wave(0, 0.2).on > 0.5, true); assert.strictEqual(S.wave(1, 0.2).on, 0); assert.strictEqual(S.wave(2, 0.5).on, 0);
    for (let i = 0; i < 3; i++) { assert.strictEqual(S.wave(i, 1).on, 1); assert.ok(S.wave(i, 0).half <= 1); const n = nums(S.arc(i, 1)); assert.ok(n[0] === n[7] && n[1] === -n[8] && n[1] < 0 && n[0] < S.MARK / 2); }
    assert.ok(S.WAVES[0] < S.WAVES[1] && S.WAVES[1] < S.WAVES[2]);
});
