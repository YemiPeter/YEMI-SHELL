// How a message comes onto the closed island (qi/yemi/notchflip/flip.js).
const { test } = require("node:test");
const assert = require("node:assert");
const path = require("node:path");
const { load } = require("./load.js");
const lib = () => load("flip.js", path.resolve(__dirname, "../../qi/yemi/notchflip"));
const F = lib(), near = (a, b, e = 1e-6) => assert.ok(Math.abs(a - b) <= e, a + " is not " + b);

test("one of the four at random, never the same twice in a row", () => {
    assert.strictEqual(F.WAYS.length, 4);
    for (const last of ["", ...F.WAYS]) {
        const got = new Set(); for (let r = 0; r <= 1; r += 0.01) got.add(F.pick(last, r));
        assert.deepStrictEqual([...got].sort(), [...F.WAYS].filter(w => w !== last).sort(), "after " + last);
    }
    assert.ok(F.WAYS.includes(F.pick("roll", 1)));
});

test("two screens show the same one; the next message has another", () => {
    const G = lib(), a = G.choose(5000, 0.1);
    assert.strictEqual(G.choose(5020, 0.9), a);
    const b = G.choose(9000, 0.1); assert.notStrictEqual(b, a);
    assert.notStrictEqual(G.choose(100, 0.1), b);        // the computer's clock was set back
});

test("it waits, still, while the message has the island; then shrinks and flips back", () => {
    let t = 0, n = 0; while (F.moves(t, false)) { t = F.step(t, 1 / 60, false); assert.ok(++n < 1000); }
    assert.strictEqual(t, F.HOLD); assert.strictEqual(F.step(t, 5, false), F.HOLD);
    t = F.step(t, 1 / 60, true); assert.strictEqual(t, F.SHUT);
    n = 0; while (t < F.END) { t = F.step(t, 1 / 60, true); n++; } assert.ok(n > 120 && n < 130, n);
    // gone after half a second: it is still seen whole before it leaves
    let peak = 0; t = 0.5; while (t < F.SHUT) { peak = Math.max(peak, F.turn(t)); assert.ok(t < F.READY + 0.1); t = F.step(t, 1 / 60, true); } near(peak, 90);
    assert.strictEqual(F.moves(-1, true), false);
});

test("nothing jumps: what is skipped looks the same all through", () => {
    for (const f of ["open", "turn", "words", "run", "coin"]) for (const t of [F.READY, 2.4, F.HOLD, F.SHUT]) near(F[f](t), F[f](F.HOLD), 1e-9);
    for (const i of [0, 1, 2, 3]) near(F.edge(F.READY, i), F.edge(F.SHUT, i), 1e-9);
    for (const f of ["open", "turn", "run", "coin"]) { near(F[f](0), 0); near(F[f](F.END), 0); near(F[f](F.HOLD), f === "turn" ? 90 : f === "coin" ? 180 : 1); }
    near(F.edge(0, 1), 90); near(F.edge(F.HOLD, 3), 0); near(F.edge(F.END, 1), 90);
    for (let t = 0; t < F.END; t += 1 / 60) for (const [f, most] of [["open", 0.1], ["turn", 5], ["run", 0.1], ["coin", 18]]) assert.ok(Math.abs(F[f](t + 1 / 60) - F[f](t)) < most, f + " at " + t);
});

test("the outline only grows, never past its size nor below", () => {
    for (let t = -1; t < 7; t += 0.01) assert.ok(F.open(t) >= 0 && F.open(t) <= 1, t);
    for (let t = 0; t < F.HOLD; t += 0.01) assert.ok(F.open(t + 0.01) >= F.open(t));
    // the small row stands alone for a while before the bot is back
    near(F.open(F.SHUT + 0.5), 0); near(F.turn(F.SHUT + 0.5), 90);
});

test("the bot: its own face, then what it thinks of the message, then glad, then its own", () => {
    assert.deepStrictEqual([0, 0.2, 2, F.BACK, F.END - 0.3, F.END - 0.1].map(t => F.mood(t, "whistle", "uneasy")), ["whistle", "uneasy", "uneasy", "happy", "happy", "whistle"]);
});

test("the colours have a battery and a number each", () => { for (const k of ["charge", "low", "plain"]) for (const c of ["tone", "ink", "back"]) assert.match(F.TONES[k][c], /^#[0-9a-f]{6}$/); });
