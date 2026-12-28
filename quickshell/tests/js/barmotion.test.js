// How the pictures of the bar's controls move (qi/yemi/barpanel/motion.js; docs/BAR.md).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const M = load("motion.js", path.resolve(__dirname, "../../qi/yemi/barpanel"));
const near = (a, b, e = 1e-9) => assert.ok(Math.abs(a - b) <= e, a + " is not " + b);

test("a loop repeats, starts where it is told and never jumps", () => {
    near(M.phase(3.6, 3.6), 0); near(M.phase(0.9, 3.6), 0.25); near(M.phase(0, 2, 0.75), 0.75); near(M.phase(0, 2, -0.25), 0.75);
    near(M.swing(0, 4), 0); near(M.swing(2, 4), 1); near(M.swing(4, 4), 0);
    for (const f of ["note", "twinkle", "steam"]) for (let i = 0; i < 100; i++) {
        const a = M[f](i / 100), b = M[f]((i + 1) / 100);
        for (const k in a) assert.ok(Math.abs(a[k] - b[k]) < 1.2, f + "." + k + " jumps at " + i);
    }
});
test("what fades out ends invisible, and starts invisible when it loops", () => {
    for (const f of ["wave", "ring", "note", "steam", "shoot"]) near(M[f](1).opacity, 0);
    for (const f of ["note", "steam", "shoot"]) near(M[f](0).opacity, 0);
    assert.deepStrictEqual([M.twinkle(0).opacity, M.twinkle(1).opacity], [1, 1]); near(M.twinkle(0.45).opacity, 0.1);
    assert.ok(M.shoot(0.5).opacity === 0 && M.shoot(0.66).opacity > 0.9 && M.shoot(0.9).opacity === 0);
});
test("keyframes pass through their points", () => {
    const k = [[0, 5], [0.4, 9], [1, 1]];
    near(M.keys(0, k), 5); near(M.keys(0.4, k), 9); near(M.keys(1, k), 1); near(M.keys(0.2, k), 7);
});
test("rings grow outward; a bar dips and comes back; a hop lands", () => {
    assert.ok(M.wave(0.8).scale > M.wave(0.2).scale); near(M.ring(1).scale, 1.35); near(M.wave(1).scale, 1.45);
    near(M.dip(0, 900, 0), 1); near(M.dip(0.45, 900, 0), 0.62);
    near(M.hop(0.4).y, -5); near(M.hop(1).y, 0);
});
test("a slanted gradient runs from corner to corner", () => {
    const d = M.slope(100, 50, 180); near(d.y1, 0); near(d.y2, 50); near(d.x1, 50);
    const r = M.slope(100, 50, 90); near(r.x1, 0, 1e-6); near(r.x2, 100, 1e-6);
    const s = M.slope(167, 124, 150); assert.ok(s.x1 < s.x2 && s.y1 < s.y2);
});
test("the bouncy icons: they start at nothing, go a little too far, and end exactly in place", () => {
    const run = f => Array.from({ length: 101 }, (_, i) => f(i / 100));
    near(M.spring(0), 0); near(M.spring(1), 1); near(M.leave(0), 1); near(M.leave(1), 0);
    const up = run(M.spring), out = run(M.leave);
    assert.ok(Math.max(...up) > 1.12 && Math.max(...up) < 1.4 && Math.min(...up) >= 0); assert.ok(Math.max(...out) > 1.15 && Math.min(...out) >= 0);
    for (const l of [up, out]) for (let i = 1; i < l.length; i++) assert.ok(Math.abs(l[i] - l[i - 1]) < 0.12, "jumps at " + i);
    // turned round halfway it goes on from where it is
    near(M.bounce(0.4, 1, 0), 0.4); near(M.bounce(0.4, 1, 1), 1); near(M.bounce(0.7, 0, 0), 0.7); near(M.bounce(0.7, 0, 1), 0); near(M.bounce(1, 1, 0.3), 1);
});
