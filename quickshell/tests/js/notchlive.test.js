// The island's Live activities page (qi/yemi/notchlive/notchlive.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchlive/notchlive.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.L={LOOKS,look,size,KINDS,clock,build,pick,find,KEYS,endsLine};", C);
const L = C.L;
const J = v => JSON.parse(JSON.stringify(v));

test("looks: the list (B) by default, the big card (C) to choose", () => {
    assert.strictEqual(L.look(undefined), "list");
    assert.strictEqual(L.look("hero"), "hero");
    assert.strictEqual(L.look("tiles"), "list");
});

test("nothing running: an empty list", () => {
    assert.strictEqual(L.build({}).length, 0);
    assert.strictEqual(L.build(null).length, 0);
    assert.strictEqual(L.build({ music: { has: true, playing: false, title: "" } }).length, 0);   // a player with nothing loaded
});

const busy = {
    tray: 2, dnd: true,
    music: { has: true, playing: true, title: "Feel Good Inc.", artist: "Gorillaz", app: "Spotify", pos: 151, len: 222 },
    timer: { running: true, paused: false, firing: false, remainingMs: 760000, totalMs: 1500000, endsAt: 1 },
    recording: { on: true, time: "0:42" },
    meeting: { title: "Team sync", when: "in 8 min", progress: 0.7, link: "https://meet.example/x" },
    focus: { on: true, running: false, phase: "work", remainingMs: 1080000, totalMs: 1500000, cycles: 1 },
    stopwatch: { running: false, elapsedMs: 0 },
    awake: { on: true, minutesLeft: 45 },
    apps: [{ id: "a1", title: "Build", subtitle: "cargo", progress: 0.3 }]
};

test("the most urgent first: recording, meeting, timer, focus, music...", () => {
    const order = J(L.build(busy).map(a => a.kind));
    assert.deepStrictEqual(order, ["rec", "meeting", "timer", "focus", "music", "app", "awake", "dnd", "tray"]);
});

test("what each says and which keys it has", () => {
    const list = L.build(busy);
    const t = L.find(list, "timer");
    assert.strictEqual(t.big, "12:40");
    assert.strictEqual(t.line, "of 25 min");
    assert.ok(Math.abs(t.progress - (1500000 - 760000) / 1500000) < 1e-9);
    assert.deepStrictEqual(J(t.keys), ["pause", "cancel"]);
    const f = L.find(list, "focus");
    assert.strictEqual(f.line, "Paused · 1 done");
    assert.deepStrictEqual(J(f.keys), ["play", "skip"]);
    const m = L.find(list, "music");
    assert.strictEqual(m.line, "Spotify · 2:31 / 3:42");
    assert.deepStrictEqual(J(m.keys), ["pause", "next"]);
    assert.deepStrictEqual(J(L.find(list, "rec").keys), ["stop"]);
    assert.strictEqual(L.find(list, "meeting").link, "https://meet.example/x");
    assert.strictEqual(L.find(list, "tray").big, "2 files");
    const awake = L.find(list, "awake");
    assert.deepStrictEqual(J(awake.keys), ["off", "open"]);   // Open: the full Stay awake page
    assert.strictEqual(awake.page, 12);
    assert.strictEqual(L.find(list, "app-a1").big, "30%");
    for (const a of list) for (const k of a.keys) assert.ok(L.KEYS[k], a.kind + " key " + k);
});

test("a ringing timer jumps up and only dismisses; a stopped stopwatch stays until reset", () => {
    const list = L.build({ music: busy.music, timer: { firing: true }, stopwatch: { running: false, elapsedMs: 65000 } });
    assert.strictEqual(list[0].kind, "ringing");
    assert.deepStrictEqual(J(list[0].keys), ["dismiss"]);
    const paused = L.find(L.build({ timer: { running: false, paused: true, remainingMs: 60000, totalMs: 300000 } }), "timer");
    assert.deepStrictEqual(J(paused.keys), ["play", "cancel"]);
    assert.strictEqual(paused.line, "Paused · of 5 min");
    const w = L.find(list, "stopwatch");
    assert.strictEqual(w.big, "1:05");
    assert.deepStrictEqual(J(w.keys), ["play", "reset"]);
});

test("pick: the chosen one while it runs, else the most urgent", () => {
    const list = L.build(busy);
    assert.strictEqual(L.pick(list, "music"), "music");
    assert.strictEqual(L.pick(list, "gone"), "rec");
    assert.strictEqual(L.pick([], "music"), "");
});

test("clock and the end time", () => {
    assert.strictEqual(L.clock(0), "0:00");
    assert.strictEqual(L.clock(3725000), "1:02:05");
    assert.strictEqual(L.endsLine(0), "");
    assert.match(L.endsLine(Date.UTC(2026, 11, 25, 18, 12)), /^Ends at \d\d:\d\d$/);
});
