// The small bot of the closed island (qi/yemi/notchbot/bot.js).
const { test } = require("node:test");
const assert = require("node:assert");
const path = require("node:path");
const { load } = require("./load.js");
const B = load("bot.js", path.resolve(__dirname, "../../qi/yemi/notchbot"));
const F = load("faces.js", path.resolve(__dirname, "../../qi/yemi/notchface"));
const plain = x => JSON.parse(JSON.stringify(x));

test("every expression the scripts can ask for has a small drawing, made of parts that exist", () => {
    assert.deepStrictEqual(Object.keys(B.LOOKS).sort(), plain(F.FACES.map(f => f[0])).sort());
    for (const [id, [eyes, mouth]] of Object.entries(B.LOOKS)) {
        assert.ok(B.EYES[eyes] && B.MOUTHS[mouth], id);
        for (const l of [...B.face(id).eyes, B.face(id).mouth]) assert.match(l.d, /^M[-0-9., MLHVQCAZmlhvqcaz]+$/, id);
    }
    assert.deepStrictEqual(plain(B.face("nobody")), plain(B.face("calm")));
});

test("the two faces of the picture: round eyes and a small v, tilted; lines for eyes and a smile", () => {
    const calm = B.face("calm"), happy = B.face("happy");
    assert.ok(calm.eyes[0].full && calm.eyes[0].blinks && calm.mouth.thin && B.pose(calm, -1).turn === 12);
    assert.ok(!happy.eyes[0].full && !happy.eyes[0].blinks && !happy.mouth.thin && B.pose(happy, -1).turn === 0);
    assert.strictEqual(calm.eyes[0].x, -calm.eyes[1].x);
    assert.ok(happy.eyes[1].x > calm.eyes[1].x);
    assert.notStrictEqual(B.face("flirty").eyes[0].d, B.face("flirty").eyes[1].d);       // a wink
    assert.deepStrictEqual([B.face("cry").tear, calm.tear], [true, false]);
});

test("only the happy, smiling faces blush", () => {
    assert.deepStrictEqual(Object.keys(B.LOOKS).filter(id => B.face(id).blush).sort(), ["cheeky", "excited", "flirty", "happy", "kiss", "love", "star"]);
    for (const id of ["left", "right", "nobody"]) assert.strictEqual(B.face(id).blush, false);
});

test("it tilts one way, then the other, comes round, and stays inside the island", () => {
    const calm = B.face("calm");
    assert.deepStrictEqual([B.pose(calm, 1).turn, B.pose(calm, 5).turn, B.pose(calm, 9).turn], [12, -12, 12]);
    for (const id of Object.keys(B.LOOKS)) for (let t = 0; t < 40; t += 0.05) {
        const p = B.pose(B.face(id), t); assert.ok(Math.abs(p.x) <= 4 && Math.abs(p.y) <= 4 && Math.abs(p.turn) <= 12.01 && p.lid > 0 && p.lid <= 1, id + " " + t);
    }
    assert.deepStrictEqual([B.pose(B.face("right"), 3).x, B.pose(B.face("left"), 3).x], [4, -4]);
});

test("a resting face is drawn seldom, a hopping one often", () => {
    const rate = id => { const f = B.face(id); let n = 0, t = 0; while (t < 32) { t += B.wait(f, t, 36 / 81) / 1000; n++; } return n / 32; };
    assert.ok(rate("calm") < 9, "calm " + rate("calm"));
    assert.ok(rate("happy") > 10, "happy " + rate("happy"));
    assert.ok(B.wait(B.face("calm"), 8 * 0.42, 36 / 81) < 200);         // the turn of the head is caught from its start
});

test("the bot stands at the right end of the notch and of the capsule, clear of the edge", () => {
    for (const [notch, w, pad] of [[true, 356, 15], [false, 196, 11]]) {
        const x = B.place(notch, w, 36), half = 24 * 36 / 81;
        assert.ok(w - x - half >= pad && w - x - half < 2.5 * pad, w + ": " + x);
    }
    assert.strictEqual(B.place(true, 712, 72), 2 * B.place(true, 356, 36));
});
