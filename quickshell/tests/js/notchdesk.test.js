// The bot changes the workspace (qi/yemi/notchdesk/desk.js).
const { test } = require("node:test");
const assert = require("node:assert");
const path = require("node:path");
const { load } = require("./load.js");
const lib = () => load("desk.js", path.resolve(__dirname, "../../qi/yemi/notchdesk"));
const D = lib(), near = (a, b, e = 0.02) => assert.ok(Math.abs(a - b) <= e, a + " is not " + b);
const each = f => { for (const w of [...D.WAYS, "plain"]) for (const back of [false, true]) f(w, back, w + (back ? " back" : "")); };

test("one of the four at random, never twice running; the same on two screens; or the one asked for", () => {
    for (const last of ["", ...D.WAYS]) {
        const got = new Set(); for (let r = 0; r <= 1; r += 0.01) got.add(D.pick(last, r));
        assert.deepStrictEqual([...got].sort(), [...D.WAYS].filter(w => w !== last).sort(), "after " + last);
    }
    const G = lib(), a = G.choose("random", 5000, 0.1);
    assert.strictEqual(G.choose("random", 5020, 0.9), a);
    assert.notStrictEqual(G.choose("random", 9000, 0.1), a);
    for (const w of D.WAYS) assert.strictEqual(G.choose(w, 9000, 0.1), w);
});

test("a workspace is its name, or its number", () => {
    assert.strictEqual(D.label(3, "3"), "3"); assert.strictEqual(D.label(3, ""), "3");
    assert.strictEqual(D.label(3, undefined), "3"); assert.strictEqual(D.label(3, " Code "), "Code");
});

test("the old number until the moment it changes, the new one from then on, in its place at the end", () => {
    each((w, back, why) => {
        const a = D.old(w, back, 0), b = D.now(w, back, 3, 1, false);
        assert.deepStrictEqual([a.x, a.y, a.size, a.seen].map(v => Math.round(v * 100) / 100 + 0), [0, 0, 1, 1], why);
        for (const v of [b.x, b.y, b.turn]) near(v, 0); near(b.size, 1); near(b.seen, 1);
        near(D.old(w, back, 1).seen, 0);
        assert.strictEqual(D.now(w, back, 0, 0, false).seen, 0, why + ": the new one is there at once");
    });
});

test("the bot stands as it stood before and after, and never leaves the island", () => {
    each((w, back, why) => {
        for (const a of [-0.1, 0, 1.4, 3]) { const p = D.bot(w, back, a); for (const v of [p.x, p.y, p.turn]) near(v, 0); near(p.size, 1); }
        for (let a = 0; a < 2; a += 0.01) { const p = D.bot(w, back, a); assert.ok(p.x > -16 && p.x < 5 && Math.abs(p.y) < 4 && p.size < 1.2, why + " at " + a); }
    });
});

test("no jumps: the bot and the numbers move a little on every frame", () => {
    each((w, back, why) => {
        let b = D.bot(w, back, 0), n = null;
        for (let a = 0.005; a < 2; a += 0.005) {
            const c = D.bot(w, back, a), m = D.now(w, back, a, a, false);
            assert.ok(Math.hypot(c.x - b.x, c.y - b.y) < 2 && Math.abs(c.size - b.size) < 0.03, why + ": the bot jumps at " + a); b = c;
            if (n && n.seen > 0.05 && m.seen > 0.05) assert.ok(Math.hypot(m.x - n.x, m.y - n.y) < 3, why + ": the number jumps at " + a); n = m;
        }
    });
});

test("the small things stay near and are gone at the end", () => {
    let seen = 0;
    for (let a = 0; a < 3; a += 0.01) {
        const l = [D.bomb(a)];
        for (let i = 0; i < D.SPARKS; i++) l.push(D.spark(i, a));
        for (let i = 0; i < D.BITS; i++) l.push(D.bit(i, a));
        for (let i = 0; i < D.RAYS; i++) l.push(D.ray("bump", i, a, false), D.ray("swallow", i, a, false));
        for (const q of l) if (q) { seen++; assert.ok(a < 1.6, "still there at " + a); assert.ok(Math.abs(q.x) < 42 && Math.abs(q.y) < 27, [q.x, q.y].join()); }
        if (a > 1.6) for (const w of D.WAYS) { assert.strictEqual(D.glow(w, a), null); assert.strictEqual(D.bubble(w, a), 0); }
    }
    assert.ok(seen > 500); assert.strictEqual(D.ray("bump", 0, 0.35, true), null);
});

test("several changes quickly are one trick, and the number follows", () => {
    const r = D.change(null, "1", "2", 1, "bomb", true);
    assert.deepStrictEqual([r.from, r.to, r.a, r.quick], ["1", "2", 0, false]);
    const early = D.change({ ...r, a: 0.2, since: 0.2 }, "2", "3", 1, "spell", true);
    assert.deepStrictEqual([early.from, early.to, early.way, early.a, early.since, early.quick], ["1", "3", "bomb", 0.2, 0, false]);
    const late = D.change({ ...r, a: 0.7, since: 0.7 }, "2", "3", 1, "spell", true);
    assert.deepStrictEqual([late.from, late.to, late.way, late.quick], ["1", "3", "bomb", true]);
    assert.ok(D.now("bomb", false, 0.8, 0, true).x > 5); near(D.now("bomb", false, 1.5, 0.3, true).x, 0);
    const next = D.change({ ...late, a: 1.2, since: 0.5 }, "x", "2", -1, "spell", true);
    assert.deepStrictEqual([next.from, next.to, next.way, next.back, next.a], ["3", "2", "spell", true, 0]);
    near(next.held, 1); near(D.here(0, 0, next.held), 1);
});

test("where there was no bot it comes first; the number stays a while and goes", () => {
    assert.strictEqual(D.change(null, "1", "2", 1, "spell", false).a, -D.LEAD);
    near(D.here(1, 1, 0), 1); near(D.here(3, D.STAY + D.GONE, 0), 0);
    assert.ok(!D.over(D.STAY + 0.1) && D.over(D.STAY + D.GONE));
    assert.strictEqual(D.mood("spell", 0, 0, ""), ""); assert.strictEqual(D.mood("spell", 0.2, 0.2, ""), "star");
    assert.strictEqual(D.mood("spell", 0.6, D.STAY + 0.1, ""), ""); assert.strictEqual(D.mood("plain", 0.6, 0.6, ""), "");
});
