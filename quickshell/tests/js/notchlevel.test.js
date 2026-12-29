// Volume and brightness on the closed island: which of the two moves it, the level, the drops, the bot.
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), vm = require("vm"), path = require("path");
const L = {}; vm.createContext(L);
vm.runInContext(fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchlevel/level.js"), "utf8").replace(/^\.pragma.*$/m, ""), L);
const usual = { saver: false, battery: false, pct: 80, speed: 1, loops: true }, w = o => L.way(Object.assign({}, usual, o));

test("the straw is the normal one; plugged in, a low battery changes nothing", () => {
    assert.equal(w({}), "straw"); assert.equal(w({ battery: true }), "straw"); assert.equal(w({ battery: true, pct: 21 }), "straw"); assert.equal(w({ pct: 4 }), "straw"); assert.equal(w({ speed: 1.5 }), "straw");
});
test("the toss when power is saved, the battery is low, or the animations are turned down", () => {
    for (const o of [{ saver: true }, { battery: true, pct: 20 }, { battery: true, pct: 3 }, { speed: 0.9 }, { speed: 0.6 }, { loops: false }]) assert.equal(w(o), "toss", JSON.stringify(o));
});
test("the low battery is the one of the battery message", () => {
    const P = {}; vm.createContext(P); vm.runInContext(fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchpower/notchpower.js"), "utf8").replace(/^\.(pragma|import).*$/gm, ""), P); assert.equal(L.LOW, P.LOW);
});
test("the strip fits between the number and the bot, and runs to the end without a bot", () => {
    for (const [n, wide, mid] of [[1, 356, 325], [0, 196, 167]]) for (const s of ["straw", "toss"]) { const r = L.room(n, wide, mid, true, s); assert.ok(r.from >= 66 && r.to <= mid - 22 && r.to - r.from > 60); assert.ok(L.room(n, wide, mid, false, s).to === wide - 16); }
});
test("it comes, stays and goes; coming back while it goes does not blink", () => {
    assert.equal(L.here(0, -1, 0), 0); assert.equal(L.here(1, -1, 0), 1); assert.equal(L.here(1, L.GO, 0), 0); assert.equal(L.here(0, -1, 0.6), 0.6); assert.ok(L.over(L.GO) && !L.over(0.1));
});
test("the level gets exactly there, never past it, whatever the frame rate", () => {
    for (const dt of [1 / 144, 1 / 60, 1 / 20]) { let v = 0.2, t = 0; while (v !== 0.7 && t < 3) { const n = L.follow(v, 0.7, dt); assert.ok(n > v && n <= 0.7); v = n; t += dt } assert.ok(t < 0.6, dt + ": " + t); }
});
test("the front of the fluid leans the way it goes, is calm later and never leaves the strip", () => {
    assert.ok(L.lean(1, 1, 0.1, 100) > 3); assert.ok(L.lean(-1, -1, 0.1, 100) < -3); assert.ok(Math.abs(L.lean(0, 1, 2.5, 100)) < 1e-9); assert.equal(L.lean(2, 1, 0.1, 0), 0); assert.ok(L.lean(9, 1, 0.1, 100) <= 9);
});
test("bubbles stay in the fluid; air only while it is blown back", () => {
    for (let i = 0; i < 7; i++) for (let t = 0; t < 9; t += 0.31) { const b = L.bubble(i, t, 0.5); assert.ok(b.p >= 0 && b.p < 1 && b.y > 2.5 && b.y < 8 && b.seen >= 0 && b.seen <= 0.55); }
    assert.equal(L.air(0, 1, 1, 0.1), null); assert.equal(L.air(0, 1, -1, 0.6), null); assert.ok(L.air(0, 1, -1, 0.1).p >= 0);
});
test("one drop for each press; held keys throw no more than eleven a second, and nothing piles up", () => {
    let d = L.thrown([], 0, 1, 0.45); d = L.thrown(d, 0.2, 1, 0.5); assert.equal(d.length, 2);
    d = L.thrown([], 0, 1, 0.45); d = L.thrown(d, 0.03, 1, 0.5); assert.equal(d.length, 1); assert.equal(d[0].to, 0.5); assert.equal(d[0].at, 0);
    d = L.thrown(d, 0.05, -1, 0.45); assert.equal(d.length, 2);
    let h = [], n = 0, last = -1; for (let t = 0; t < 2; t += 0.033) { h = L.thrown(h, t, 1, t); assert.ok(h.length <= L.DROPS); const at = h[h.length - 1].at; if (at !== last) { n++; last = at } } assert.ok(n >= 12 && n <= 23, String(n));
    let z = []; for (let i = 0; i < 40; i++) { z = L.thrown(z, i * 0.005, i % 2 ? 1 : -1, 0.5); assert.ok(z.length <= L.DROPS); }
});
test("up, the level waits for the drop; down, it leaves at once; at the end it is the real one", () => {
    const d = L.thrown([], 0, 1, 0.5); assert.equal(L.landed(d, 0.05, 0.4, 0.5), 0.4); assert.equal(L.landed(d, L.LAND, 0.4, 0.5), 0.5);
    const e = L.thrown(d, 0.1, 1, 0.55); assert.equal(L.landed(e, 0.12, 0.4, 0.55), 0.4); assert.equal(L.landed(e, 0.2, 0.4, 0.55), 0.5); assert.equal(L.landed(e, 0.4, 0.4, 0.55), 0.55);
    assert.equal(L.landed(L.thrown([], 0, -1, 0.3), 0.01, 0.4, 0.3), 0.3);
});
test("a drop flies from the bot to the front, or back into its mouth, inside the island", () => {
    const up = { at: 0, dir: 1 }, down = { at: 0, dir: -1 };
    assert.ok(Math.abs(L.drop(up, 0, 100, 300).x - 300) < 1); assert.ok(Math.abs(L.drop(up, 0.2399, 100, 300).x - 100) < 1); assert.ok(Math.abs(L.drop(down, 0, 100, 300).x - 100) < 1); assert.ok(Math.abs(L.drop(down, 0.2399, 100, 300).x - 300) < 1);
    assert.equal(L.drop(up, L.FLY, 100, 300), null); assert.equal(L.drop(null, 0, 1, 2), null);
    for (let t = 0; t < L.FLY; t += 0.01) { const y = 18 + L.drop(up, t, 100, 300).y; assert.ok(y > 6 && y < 30); }
    assert.equal(L.splash(0, 1, 0.1), null); assert.ok(L.splash(0, 1, 0.3)); assert.equal(L.splash(0, -1, 0.3), null); assert.equal(L.splash(0, 1, 0.6), null);
});
test("the bot drinks, blows, throws and eats; muted or at nothing it sleeps", () => {
    assert.equal(L.mood("straw", 1, 0.1, 0.5), "whistle"); assert.equal(L.mood("straw", -1, 0.1, 0.5), "pout"); assert.equal(L.mood("toss", 1, 0.1, 0.5), "excited"); assert.equal(L.mood("toss", -1, 0.1, 0.5), "whistle");
    assert.equal(L.mood("straw", 1, 1, 0.5), "calm"); assert.equal(L.mood("straw", 1, 1, 1), "happy"); assert.equal(L.mood("toss", 1, 1, 1), "star"); assert.equal(L.mood("toss", 1, 0.1, 0.5, true), "sleepy"); assert.equal(L.mood("straw", -1, 0.1, 0), "sleepy");
    for (const s of ["straw", "toss"]) for (const d of [1, -1]) { const p = L.bot(s, d, 1), q = L.bot(s, d, 0.1); assert.ok(Math.abs(p.x) + Math.abs(p.y) + Math.abs(p.turn) + Math.abs(p.size - 1) < 1e-9); assert.ok(Math.abs(q.x) + Math.abs(q.y) + Math.abs(q.turn) > 0.5); }
});
test("the toss stands still between two presses, the straw's fluid does not", () => {
    assert.equal(L.moves("toss", 1, 0.8, -1, true), false); assert.equal(L.moves("toss", 1, 0.8, -1, false), true); assert.equal(L.moves("toss", 0.1, 0.8, -1, true), true); assert.equal(L.moves("toss", 1, 0.8, 0.1, true), true); assert.equal(L.moves("toss", 1, 0.3, -1, true), true); assert.equal(L.moves("straw", 1, 9, -1, true), true);
});
test("what is written", () => { assert.equal(L.amount(0.449), "45"); assert.equal(L.amount(1.2), "120"); assert.equal(L.amount(-1), "0"); assert.equal(L.amount(0.5, true), "Off"); });
