// The exact size of the closed island (qi/yemi/notchsize/size.js; docs/ISLAND-PILL.md).
const test = require("node:test"), assert = require("node:assert/strict"), path = require("path");
const { load } = require("./load");
const S = load("size.js", path.join(__dirname, "../../qi/yemi/notchsize"));
const B = load("bar.js", path.join(__dirname, "../../qi/yemi/bar"));

test("the owner's screen: the four exact sizes", () => {
    const at = (s, w) => { const z = S.size(s, w, 1080); return [z.w, z.h, z.r]; };
    assert.deepEqual(at("notch", "small"), [356, 36, 14]);
    assert.deepEqual(at("notch", "mid"), [440, 97, 22]);
    assert.deepEqual(at("capsule", "small"), [196, 36, 18]);
    assert.deepEqual(at("capsule", "mid"), [344, 78, 39]);
});
test("it sits on the bar's line on that screen", () => assert.equal(S.height(1080), B.HEIGHT));
test("another screen gets its own size, always in the same proportions", () => {
    const small = S.size("notch", "small", 900), big = S.size("notch", "small", 1260);
    assert.ok(small.h < 36 && big.h > 36);
    for (const z of [small, big]) assert.ok(Math.abs(z.w / z.h - 356 / 36) < 0.1, `${z.w} x ${z.h}`);
});
test("never too low to read, never higher than the strip kept free of windows; no screen known: 1080", () => {
    assert.equal(S.height(600), 30); assert.equal(S.height(2160), 44); assert.ok(S.height(4320) <= B.ZONE);
    assert.equal(S.height(undefined), 36); assert.equal(S.height(0), 36);
});
test("a capsule's ends are half circles, a notch's corners are not; only the notch runs out into the edge", () => {
    for (const h of [768, 1080, 1440]) for (const w of ["small", "mid"]) {
        const c = S.size("capsule", w, h), n = S.size("notch", w, h);
        assert.equal(c.r, c.h / 2); assert.equal(c.top, 0); assert.ok(n.r < n.h / 2); assert.ok(n.top > 0);
        assert.equal(c.w % 2, 0); assert.equal(n.w % 2, 0);
    }
});
test("closed: one width whatever is in it; a message may be wider, never narrower", () => {
    const s = S.size("notch", "small", 1080);
    for (const wanted of [0, 111, 289, 900]) assert.equal(S.width(s, false, wanted), 356);
    assert.equal(S.width(s, true, 150), 356); assert.equal(S.width(s, true, 420), 420);
});
test("what is in it is made smaller to fit, never larger", () => {
    const c = S.size("capsule", "small", 1080), room = c.w - 2 * c.pad;
    assert.equal(S.fit(c, 100), 1); assert.equal(S.fit(c, room), 1);
    assert.ok(Math.abs(S.fit(c, room * 2) - 0.5) < 1e-9); assert.equal(S.fit(c, 0), 1);
});
test("the corner: exact when closed, the pop-up's own when open, between on the way", () => {
    const n = S.size("notch", "small", 1080), c = S.size("capsule", "small", 1080);
    assert.equal(S.corner(n, true, 36, 18, 0), 14); assert.equal(S.corner(n, true, 160, 34, 1), 34);
    assert.equal(S.corner(n, true, 90, 34, 0.5), 24);
    assert.equal(S.corner(c, false, 36, 18, 0), 18); assert.equal(S.corner(c, false, 40, 12, 0), 20);
    assert.equal(S.corner(n, true, 36, 18, -0.1), 14); assert.equal(S.corner(n, true, 160, 34, 1.1), 34);
    assert.equal(S.corner(n, true, 10, 5, 0), 5);
});
test("from notch to capsule: exact at both ends, one way all through, no jump; the curves are in before it lets go of the edge", () => {
    for (const w of ["small", "mid"]) for (const [p, s] of [[1, "notch"], [0, "capsule"]]) { const { shape, ...got } = S.between(p, w, 1080); assert.deepEqual({ ...got }, { ...S.size(s, w, 1080) }); assert.equal(shape, p); }
    assert.equal(S.hang(1), 1); assert.equal(S.hang(0), 0);
    let was = S.between(1, "small", 1080), hung = 1;
    for (let p = 1 - 1 / 29; p > -1e-9; p -= 1 / 29) {          // a frame each
        const now = S.between(Math.max(0, p), "small", 1080), h = S.hang(p);
        assert.ok(now.w <= was.w && was.w - now.w < 14, "w at " + p); assert.ok(h <= hung && hung - h < 0.12, "hang at " + p); assert.ok(now.top <= was.top && was.top - now.top < 1.3, "top at " + p);
        if (now.top > 0.5) assert.ok(h > 0.99, "it hangs under the edge with its curves out, at " + p);
        was = now; hung = h;
    }
});
