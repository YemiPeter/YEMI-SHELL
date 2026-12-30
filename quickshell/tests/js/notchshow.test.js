// The 38 designs of the closed island, the plain part (qi/yemi/notchshow/show.js; owner, 2026-12-30).
const test = require("node:test");
const assert = require("node:assert");
const path = require("path");
const { load } = require("./load.js");
const S = load("show.js", path.resolve(__dirname, "../../qi/yemi/notchshow"));
const plain = x => JSON.parse(JSON.stringify(x));

test("38 designs, and every message has one", () => {
    assert.strictEqual(Object.keys(S.KINDS).length, 38);
    for (const k of new Set(Object.values(S.MESSAGES))) assert.ok(S.KINDS[k], k);
});

test("which one: a message first, then what runs, quiet things not beside music", () => {
    const w = o => S.pick(Object.assign({ kind: "clock" }, o));
    assert.strictEqual(w({ kind: "caps", timer: true }), "caps");
    assert.strictEqual(w({ kind: "alarm", alarm: true }), "alarm");
    assert.strictEqual(w({ kind: "alarm" }), "timerdone");
    assert.strictEqual(w({ kind: "net", vpn: true }), "vpn");
    assert.strictEqual(w({ kind: "net" }), "wifi");
    assert.strictEqual(w({ kind: "timer", stopwatch: true }), "stopwatch");
    assert.strictEqual(w({ kind: "timer" }), "");                 // switched off in Settings
    assert.strictEqual(w({ kind: "focus" }), "");
    assert.strictEqual(w({ kind: "notif", timer: true }), "");    // a notification has its own card
    assert.strictEqual(w({ held: true, timer: true }), "wifi");   // no internet stays
    assert.strictEqual(w({ meeting: true, dnd: true }), "meeting");
    assert.strictEqual(w({ dnd: true }), "dnd");
    assert.strictEqual(w({ dnd: true, music: true }), "");
    assert.strictEqual(w({ hot: true, music: true }), "hot");
    assert.strictEqual(w({}), "");
});

test("the clock: the bot makes way, it opens, it leaves, and what was here before comes back without all that", () => {
    let T = S.start(false);
    const go = (secs, c) => { for (let i = 0; i < Math.round(secs * 60); i++) T = S.step(T, 1 / 60, c) };
    go(0.5, { open: true }); assert.strictEqual(S.grow(T), 0);
    go(2.5, { open: true }); assert.strictEqual(S.grow(T), 1);
    go(1, { open: false }); assert.strictEqual(S.grow(T), 0);
    assert.strictEqual(S.gone(T), 0);
    go(2, { open: false, leaving: true }); assert.strictEqual(S.gone(T), 1); assert.strictEqual(S.bot(T), 1);
    T = S.start(true); assert.ok(T.t > S.INTRO); assert.ok(S.come(T) < 0.05); go(0.4, { open: false }); assert.strictEqual(S.come(T), 1);
    T = S.start(false); T = S.step(T, 1 / 60, { open: true, still: true }); assert.strictEqual(S.grow(T), 1);     // no movement: at once
});

test("nothing is drawn all the time while it stands still, and less on a little battery", () => {
    const T = Object.assign(S.start(true), { t: 60 });
    assert.strictEqual(S.moving(T, { open: false, leaving: false, roll: 1 }), false);
    assert.strictEqual(S.moving(T, { open: true, leaving: false, roll: 1 }), true);
    for (const k in S.KINDS) { const p = S.pace(k, T, false), e = S.pace(k, T, true); assert.ok(p === 0 || p >= 30, k + " " + p); assert.ok(e === 0 || e >= p, k + " easy " + e) }
});

test("which open, and for how long the island keeps a message", () => {
    assert.ok(S.opens("timer", {}) && S.opens("shot", {}));
    assert.ok(!S.opens("caps", {}) && !S.opens("call", { live: true }) && S.opens("call", {}));
    assert.ok(!S.opens("clock", {}) && S.opens("clock", { hour: true }));
    assert.strictEqual(S.life("shot", 1), 6500); assert.strictEqual(S.life("notif", 1234), 1234); assert.strictEqual(S.life("caps", 1), S.SMALL_MS);
});

test("the round keys: on the island, never on each other, and a press beside them is none", () => {
    for (const [notch, w, h] of [[true, 440, 97], [false, 344, 78]])
        for (const k in S.KINDS) {
            const D = k === "miccam" ? { mic: true, cam: true } : k === "meeting" ? { join: true, link: "https://meet.google.com/x" } : { link: "x" }, all = S.places(k, D, notch, w);
            all.forEach((p, i) => {
                const wide = p.k === "join" ? 2 * p.r : p.r;
                assert.ok(p.x - p.r >= 0 && p.x + p.r <= w && p.y - p.r >= 0 && p.y + p.r <= h, k + " " + p.k + " is outside");
                assert.strictEqual(S.hit(all, p.x, p.y), p.k);
                for (const q of all.slice(i + 1)) assert.ok(Math.hypot(p.x - q.x, p.y - q.y) >= p.r + q.r, k + ": " + p.k + " on " + q.k);
            });
            assert.strictEqual(S.hit(all, w / 2, 2), "", k);
        }
});

test("words: times, sizes, files", () => {
    assert.deepStrictEqual([S.clock(65), S.clock(3725), S.clock(-4), S.left(0.4)], ["1:05", "1:02:05", "0:00", "0:01"]);
    assert.deepStrictEqual([S.bytes(84e6), S.bytes(1.2e9), S.bytes(512)], ["84 MB", "1.2 GB", "512 B"]);
    assert.deepStrictEqual([S.many(1, "message"), S.many(3, "message")], ["1 message", "3 messages"]);
    assert.deepStrictEqual([S.file("/a/b c.zip"), S.folder("/home/x/Downloads/a", "/home/x"), S.folder("/home/x/a", "/home/x")], ["b c.zip", "Downloads", "Home"]);
    assert.deepStrictEqual([S.took(40), S.took(134), S.took(3660)], ["40 s", "2 min 14 s", "1 h 1 min"]);
});

test("nothing says undefined, whatever is missing", () => {
    const bad = [];
    for (const k in S.KINDS) for (const s of [undefined, {}]) {
        const D = S.data(k, k === "meeting" ? { at: 9e5, now: 0 } : k === "hot" ? { temp: 80 } : k === "clock" || k === "away" ? { now: new Date(2026, 11, 30, 9, 5) } : s);
        if (/undefined|NaN|\[object/.test(JSON.stringify(D))) bad.push(k + " " + JSON.stringify(D));
    }
    assert.deepStrictEqual(bad, []);
    assert.strictEqual(S.data("away", { now: new Date() }).sub, "Nothing new");
    assert.strictEqual(S.data("screen", { name: "Dell" }).sub, "");
    assert.strictEqual(S.data("screen", { w: 2560, h: 1440, port: "HDMI" }).sub, "2560 x 1440, HDMI");
    assert.strictEqual(S.data("wifi", { kind: "disconnected" }).text, "Disconnected");
});

test("a Bluetooth device has the icon of what it is, from its real kind and name", () => {
    const look = (kind, name) => S.data("bluetooth", { on: true, device: { name, kind, battery: 0.8, parts: [] } }).look;
    assert.deepStrictEqual([look("audio-headset", "Pixel Buds"), look("audio-headset", "WH-1000XM5"), look("audio-headset", "JBL Flip 6"), look("audio-card", "Box"), look("input-mouse", "MX"), look("input-keyboard", "K3"), look("phone", "Pixel"), look("", "")],
        ["buds", "phones", "speaker", "speaker", "mouse", "keyboard", "other", "other"]);
});

test("today's events, and the next one", () => {
    const now = new Date(2026, 11, 30, 14, 20), ev = [{ date: "2026-12-30", time: "15:30", text: "Review https://meet.google.com/x" }, { date: "2026-12-30", time: "09:00", text: "Early" }, { date: "2026-12-31", time: "10:00", text: "Tomorrow" }];
    assert.strictEqual(S.today(ev, now).length, 2);
    assert.strictEqual(S.next(S.today(ev, now), now).title, "Review");
    assert.deepStrictEqual(plain(S.today(null, now)), []);
});

test("the second screen's command: only a plain name gets into it", () => {
    const c = S.screenCommand("mirror", 'HDMI-A-1" })os.execute("x', "eDP-1");
    assert.deepStrictEqual(plain(c.slice(0, 2)), ["hyprctl", "eval"]);
    assert.ok(!/execute\(|\bos\./.test(c[2].replace(/"[^"]*"/g, '""')), c[2]);
    assert.strictEqual((c[2].match(/"/g) || []).length % 2, 0);
    assert.ok(/mirror = "eDP-1"/.test(c[2])); assert.ok(!/mirror/.test(S.screenCommand("extend", "HDMI-A-1", "eDP-1")[2]));
});
