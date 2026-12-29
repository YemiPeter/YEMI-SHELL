// The drawer a button of the bar pulls out (qi/yemi/barpanel/drawer.js; docs/BAR.md).
const test = require("node:test");
const assert = require("node:assert");
const { load } = require("./load.js");
const D = load("drawer.js", require("node:path").resolve(__dirname, "../../qi/yemi/barpanel"));
const TALL = 502, CTL = [1590, 1712, 1528, 1900], DATE = [1720, 1900, 1528, 1900];

function play(s, seconds, each, dt = 1 / 60) { for (let t = 0; t < seconds; t += dt) { D.step(s, dt); if (each) each(s, t + dt); } return s; }
// points on the outline; every command is absolute
function points(path) {
    const out = []; let x = 0, y = 0;
    for (const [, c, rest] of path.matchAll(/([MHVCAZ])([^MHVCAZ]*)/g)) {
        const n = rest.trim().split(/\s+/).map(Number); assert.ok(c === "Z" || n.every(Number.isFinite), c + rest);
        if (c === "C") for (let i = 1; i <= 24; i++) { const t = i / 24, u = 1 - t, f = (p, a, b, q) => u * u * u * p + 3 * u * u * t * a + 3 * u * t * t * b + t * t * t * q; out.push([f(x, n[0], n[2], n[4]), f(y, n[1], n[3], n[5])]); }
        if (c === "H") x = n[0]; else if (c === "V") y = n[0]; else if (c !== "Z") { x = n[n.length - 2]; y = n[n.length - 1]; }
        out.push([x, y]);
    }
    return out;
}
test("it opens in order: a little down, then the top spreads, then it runs down at full width", () => {
    let spread = 0, ran = 0, wideAt = 0;
    play(D.go(D.rest(false), true), 1, (s, t) => { if (!spread && s.a > 0.5) spread = t; if (!ran && s.b > 0.5) ran = t; if (!wideAt && s.b > 0.25) wideAt = s.a; });
    assert.ok(spread > 0 && spread < ran - 0.05, `spread ${spread}, ran ${ran}`);
    assert.ok(wideAt > 0.85, "it runs down while it is still narrow: " + wideAt);
});
test("open and closed are exact and in time", () => {
    const s = D.go(D.rest(false), true); let done = 0;
    play(s, 1.2, (z, t) => { if (!done && z.still) done = t; });
    assert.ok(done > 0.3 && done < 0.9, "open after " + done); assert.deepStrictEqual([s.a, s.b, s.c], [1, 1, 1]);
    assert.strictEqual(D.bottom(s, TALL), D.NECK + TALL);
    D.go(s, false); done = 0; play(s, 1, (z, t) => { if (!done && !D.out(z)) done = t; });
    assert.ok(done > 0.2 && done < 0.6, "closed after " + done); assert.deepStrictEqual([s.a, s.b, s.c], [0, 0, 0]);
});
test("it never shoots far past its place", () => {
    play(D.go(D.rest(false), true), 1, s => assert.ok(D.bottom(s, 760) <= D.NECK + 760 + 12 && s.a < 1.06));
});
test("the same on a slow computer: big steps land where small ones do", () => {
    const a = play(D.go(D.rest(false), true), 0.3, null, 1 / 60), b = play(D.go(D.rest(false), true), 0.3, null, 1 / 20);
    assert.ok(Math.abs(a.b - b.b) < 0.03 && Math.abs(a.a - b.a) < 0.03);
    const c = D.go(D.rest(false), true); D.step(c, 5); assert.ok(c.b < 0.1);     // after a long hang it still opens, it is not just there
});
test("turned round in the middle, nothing jumps", () => {
    for (const at of [0.08, 0.15, 0.22, 0.35]) {
        const s = play(D.go(D.rest(false), true), at); let last = D.bottom(s, TALL);
        const smooth = z => { const b = D.bottom(z, TALL); assert.ok(Math.abs(b - last) < 95, `${at}: ${last} to ${b}`); last = b; };
        D.go(s, false); smooth(s); play(s, 0.1, smooth); D.go(s, true); smooth(s); play(s, 1, smooth);
        assert.strictEqual(s.b, 1);
    }
});
test("switching: the second one waits until the first is nearly gone", () => {
    const one = D.rest(true), two = D.rest(false); D.go(one, false); D.go(two, true, D.SWAP);
    play(one, D.SWAP); play(two, D.SWAP - 0.01); assert.strictEqual(D.bottom(two, TALL), D.FOOT); assert.ok(one.b < 0.2);
    play(two, 1); assert.strictEqual(two.b, 1);
});
test("the outline: whole numbers of nothing, joined to the button, and clear of the button beside it", () => {
    for (const [x0, x1, left, right] of [CTL, DATE]) play(D.go(D.rest(false), true), 1, s => {
        const f = D.shape(s, TALL, x0, x1, left, right), p = points(f.path);
        assert.ok(f.left >= left - 12 && f.right <= right + 12);
        for (const [x, y] of p) {
            assert.ok(y >= D.FOOT - D.HALF - 0.01 && y <= f.bottom + 0.01, "too high or too low: " + y);
            assert.ok(x >= f.left - 0.01 && x <= f.right + 0.01, "outside itself: " + x);
            // the bell stands 3 px beside the date, and its end is round
            const free = 3 + D.HALF - Math.sqrt(Math.max(0, D.HALF ** 2 - (y - D.FOOT + D.HALF) ** 2));
            if (y < D.FOOT) assert.ok(x > x0 - free && x < x1 + free, `over the button beside it: ${x} ${y}`);
        }
    });
});
test("open it is as wide as the card, its top flat, straight where the card ends with the button", () => {
    const c = D.shape(D.rest(true), TALL, ...CTL), d = D.shape(D.rest(true), TALL, ...DATE);
    assert.deepStrictEqual([c.left, c.right, c.top, c.bottom], [1528, 1900, D.NECK, D.NECK + TALL]);
    assert.deepStrictEqual([d.left, d.right, d.top], [1528, 1900, D.NECK]);
    assert.ok(points(d.path).every(p => p[0] <= 1900.01));
    const bend = D.side(188); assert.ok(bend.bend >= 50 && bend.turn === D.RADIUS);          // the wide soft curve
});
test("closed it hides behind the button", () => {
    const f = D.shape(D.rest(false), TALL, ...CTL); assert.deepStrictEqual([f.left, f.right, f.bottom], [1590, 1712, D.FOOT]);
});
test("without a button it runs down on its own", () => {
    assert.strictEqual(D.shape(D.rest(false), TALL, 0, 0, 1528, 1900).path, "");
    const f = D.shape(D.rest(true), TALL, 0, 0, 1528, 1900); assert.deepStrictEqual([f.left, f.right, f.top, f.bottom], [1528, 1900, D.NECK, D.NECK + TALL]); points(f.path);
});
test("what is in it: seen only when it is wide enough, the upper rows a moment later, still at rest", () => {
    let most = 0;
    const s = play(D.go(D.rest(false), true), 1, z => {
        const f = D.shape(z, TALL, ...CTL);
        if (D.seen(z) > 0.02) assert.ok(f.left <= 1528 + 14 && f.right >= 1900 - 45, `seen at ${f.left}..${f.right}`);
        if (D.seen(z) > 0.6) assert.ok(f.right >= 1900 - 24, "cut off: " + f.right);
        const [a, b, c] = [0, 1, 2].map(i => D.pull(z, i, TALL)); assert.ok(a === 0 && b <= 0 && c <= b); most = Math.min(most, c);
    });
    assert.ok(most < -10 && most > -90, "the rows: " + most);
    assert.deepStrictEqual([D.seen(s), D.pull(s, 3, TALL)], [1, 0]);
    D.go(s, false); play(s, 0.5, z => assert.ok(D.pull(z, 3, TALL) === 0));                   // on the way up they do not run into each other
});
