// Music on the closed island (qi/yemi/notchtune/tune.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const read = (f) => fs.readFileSync(path.join(__dirname, "../../qi/yemi", f), "utf8").replace(".pragma library", "");
const C = {}; vm.runInNewContext(read("notchtune/tune.js") + "\nthis.M={SAY,REST,SETTLE,IN,FULL,SHUT,bars,cover,open,words,key,change,name,starts,dance,light,readable,LIGHT,place,hit};", C);
const Z = {}; vm.runInNewContext(read("notchsize/size.js") + "\nthis.S={size,height};", Z);
const M = C.M, S = Z.S;

test("it starts and ends exactly small, opens fully, and never leaves 0 to 1", () => {
    assert.deepStrictEqual([M.bars(0), M.cover(0), M.open(0, 0), M.words(0, 0), M.key(0, 0, 0)], [0, 0, 0, 0, 0]);
    for (const v of [M.bars(1), M.cover(1), M.cover(1, true), M.open(M.FULL, 0), M.words(M.FULL, 0), M.key(M.FULL, 0, 0), M.key(M.FULL, 0, 1)]) assert.ok(v > 0.999, String(v));
    for (const v of [M.open(M.FULL, M.SHUT), M.words(M.FULL, M.SHUT), M.key(M.FULL, M.SHUT, 1), M.cover(0, true)]) assert.ok(v < 0.001);
    assert.ok(M.cover(0.3, true) < 0.2 && M.cover(0.7) > 0.8, "it rolls in fast and slows down; it leaves slowly at first");
    let last = -1;
    for (let s = 0; s <= M.FULL; s += 0.01) { const v = M.open(s, 0); assert.ok(v >= last && v <= 1); last = v; }
    assert.ok(M.open(0.3, 0) > 0.3 && M.words(0.3, 0) === 0, "the island grows before the words come");
    assert.ok(M.open(M.FULL, 0.2) > 0.5 && M.words(M.FULL, 0.2) < 0.01, "the words go before it is small");
    assert.ok(M.key(0.6, 0, 0) > M.key(0.6, 0, 1), "one key after the other");
});

test("another song, more about the same one, or nothing", () => {
    const a = { title: "Night Drive", artist: "The Lanterns", art: "a.png" };
    assert.strictEqual(M.change(a, { ...a }), "");
    assert.strictEqual(M.change(a, { ...a, title: " Night  Drive " }), "");
    assert.strictEqual(M.change(a, { ...a, art: "b.png" }), "same");
    assert.strictEqual(M.change({ ...a, artist: "" }, a), "same", "the artist came later");
    assert.strictEqual(M.change(a, { ...a, artist: "" }), "same");
    assert.strictEqual(M.change({ title: "", artist: "", art: "" }, a), "same", "the name came later");
    assert.strictEqual(M.change(a, { ...a, title: "Paper Boats" }), "next");
    assert.strictEqual(M.change(a, { ...a, artist: "Ada Rowe" }), "next", "a song of the same name");
    assert.strictEqual(M.change(a, { title: "", artist: "", art: "" }), "", "the player went away: what was there stays");
    assert.notStrictEqual(M.name(a), M.name({ ...a, artist: "Ada Rowe" }));
});

test("everything is inside and nothing touches, notch and capsule, on three screens", () => {
    for (const shape of ["notch", "capsule"]) for (const screen of [900, 1080, 1440]) {
        const H = S.height(screen), n = shape === "notch" ? 1 : 0, small = S.size(shape, "small", screen), mid = S.size(shape, "mid", screen), why = shape + " " + screen;
        const a = M.place(n, 0, small.w, small.h, H), b = M.place(n, 1, mid.w, mid.h, H);
        assert.ok(a.cover.x >= small.h * 0.2 && a.cover.y >= 3 && a.cover.y + a.cover.s <= small.h - 3, why + " small");
        assert.ok(Math.abs(a.cover.y + a.cover.s / 2 - small.h / 2) < 1, why + ": the small cover is in the middle");
        assert.ok(a.cover.s / small.h > 0.6 && a.cover.s / small.h < 0.7, why + ": 0.6 to 0.7 of the height, as in the pictures");
        assert.ok(b.keys.x + 2 * b.keys.s + b.keys.gap < mid.w - 10 && b.keys.m + b.keys.s / 2 < mid.h - 8, why + ": the keys");
        assert.ok(b.words.w > 110 && b.words.x + b.words.w < b.keys.x, why + ": the words " + b.words.w);
        if (n) assert.ok(b.keys.m - b.keys.s / 2 > H && Math.abs(b.cover.y - a.cover.y) < 0.01 && Math.abs(b.cover.x - a.cover.x) < 0.01 && Math.abs(b.cover.s - a.cover.s) < 0.01, why + ": the small row stays, the rest is under it");
        else assert.ok(b.cover.x + b.cover.s < b.words.x && Math.abs(b.keys.m - mid.h / 2) < 0.01 && b.cover.y >= 8, why + ": one row");
    }
});

test("a moment without a player between two songs is not a new start", () => {
    assert.strictEqual(M.starts(500), false); assert.strictEqual(M.starts(9000), false);
    assert.strictEqual(M.starts(11000), true); assert.strictEqual(M.starts(Date.now()), true, "never played before");
});

test("a press finds its key, and only its key", () => {
    const at = M.place(1, 1, 440, 97, 36).keys, y = at.m;
    assert.strictEqual(M.hit(at, at.x + 2, y), 0);
    assert.strictEqual(M.hit(at, at.x + at.s + at.gap + 2, y), 1);
    assert.strictEqual(M.hit(at, at.x + at.s + 1, y), 0);
    assert.strictEqual(M.hit(at, at.x + at.s + at.gap - 1, y), 1);
    assert.strictEqual(M.hit(at, at.x - 20, y), -1);
    assert.strictEqual(M.hit(at, at.x + 2 * at.s + 3 * at.gap, y), -1);
    assert.strictEqual(M.hit(at, at.x + 2, 10), -1, "the small row above");
});

test("the bars dance between nothing and their height, each its own way", () => {
    for (let i = 0; i < 5; i++) { let lo = 1, hi = 0; for (let t = 0; t < 20; t += 0.04) { const v = M.dance(i, t); lo = Math.min(lo, v); hi = Math.max(hi, v); } assert.ok(lo >= 0 && lo < 0.1 && hi > 0.8 && hi <= 1, i + ": " + lo + " " + hi); }
    assert.notStrictEqual(M.dance(0, 1), M.dance(1, 1));
});

test("the cover's colour can be read on the dark island, and stays itself when it can already", () => {
    assert.deepStrictEqual(Array.from(M.readable(1, 0.6, 0.35)), [1, 0.6, 0.35]);
    for (const c of [[0, 0, 0], [0.1, 0.05, 0.3], [0.5, 0, 0], [0, 0, 1]]) { const r = M.readable(...c); assert.ok(M.light(...r) >= M.LIGHT, String(r)); }
    const blue = M.readable(0, 0, 1); assert.ok(blue[2] > blue[0], "still blue");
});
