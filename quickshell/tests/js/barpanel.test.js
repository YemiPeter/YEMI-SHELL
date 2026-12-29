// The rules of the bar's controls panel (qi/yemi/barpanel/barpanel.js; docs/BAR.md).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const P = load("barpanel.js", path.resolve(__dirname, "../../qi/yemi/barpanel"));
const plain = x => JSON.parse(JSON.stringify(x));
const at = (h, m) => new Date(2026, 11, 28, h, m).getTime();

test("the buttons: all by default, one can be switched off and on again, missing ones never show", () => {
    const all = plain(P.shown([], []));
    assert.deepStrictEqual(all, ["wifi", "bluetooth", "display", "volume", "awake", "quiet", "battery"]);
    assert.deepStrictEqual(plain(P.shown(null, null)), all);
    const off = P.switched(P.switched([], "quiet", false), "wifi", false);
    assert.deepStrictEqual(plain(off), ["wifi", "quiet"]);
    assert.deepStrictEqual(plain(P.shown(off, ["battery"])), ["bluetooth", "display", "volume", "awake"]);
    assert.deepStrictEqual(plain(P.switched(off, "quiet", true)), ["wifi"]);
    assert.deepStrictEqual(plain(P.switched(["nonsense"], "wifi", true)), []);
});
test("what the buttons say", () => {
    assert.deepStrictEqual([P.wifiState(false, "Home"), P.wifiState(true, ""), P.wifiState(true, "Home")], ["Off", "Not connected", "Home"]);
    assert.deepStrictEqual([P.bluetoothState(false, ["A"]), P.bluetoothState(true, []), P.bluetoothState(true, ["Buds"]), P.bluetoothState(true, ["A", "B"])],
                           ["Off", "Nothing connected", "Buds", "2 connected"]);
    assert.deepStrictEqual([P.displayState(true, 64, true), P.displayState(true, 64, false), P.displayState(false, 0, true)], ["64%, Night light on", "64%", "Night light on"]);
    assert.deepStrictEqual([P.volumeState(true, 48), P.volumeState(false, 48)], ["Muted", "48%"]);
    assert.deepStrictEqual([P.awakeState(false, 0), P.awakeState(true, 0), P.awakeState(true, at(9, 28))], ["Off", "On", "Until 09:28"]);
    assert.strictEqual(P.hint("display", true), "Hold to turn Night light off");
    assert.strictEqual(P.hint("volume", false), "Hold to turn the sound on");
});
test("the battery's words", () => {
    const b = o => Object.assign({ pct: 82, plugged: true, charging: true, full: false, toEmpty: 0, toFull: 2100 }, o);
    assert.strictEqual(P.batteryLeft(b({})), "Full in 35 min");
    assert.strictEqual(P.batteryState(b({}), false), "82%, full in 35 min");
    assert.strictEqual(P.batteryState(b({}), true), "82%, Saver on");
    assert.strictEqual(P.batteryLeft(b({ toFull: 0 })), "Charging");
    assert.strictEqual(P.batteryLeft(b({ charging: false })), "Plugged in");
    assert.strictEqual(P.batteryLeft(b({ full: true })), "Full");
    assert.strictEqual(P.batteryLeft(b({ plugged: false, charging: false, toEmpty: 15000 })), "4 h 10 min left");
    assert.strictEqual(P.batteryLeft(b({ plugged: false, charging: false, toEmpty: 7200 })), "2 h left");
    assert.strictEqual(P.batteryLeft(b({ plugged: false, charging: false })), "On battery");
});
test("the radar: every dot inside, none on another or on the middle, stronger nearer, the same place after a scan", () => {
    const names = ["Home", "Studio", "Cafe", "Library", "Attic", "Zoo", "n7", "n8", "n9", "n10", "n11", "n12", "n13"];
    const nets = names.map((ssid, i) => ({ ssid, pct: 95 - i * 7 }));
    for (let n = 1; n <= nets.length; n++) {
        const d = P.dots(nets.slice(0, n));
        assert.strictEqual(d.length, Math.min(n, 12)); assert.strictEqual(d.filter(q => q.named).length, Math.min(n, 6));
        for (const q of d) {
            assert.ok(q.x > 40 && q.x < 304 && q.y > 8 && q.y < 254, n + " " + q.x + "," + q.y);
            assert.ok(Math.hypot(q.x - 172, q.y - 131) > 60, "on the middle");
            for (const w of d) if (w !== q) assert.ok(Math.hypot(q.x - w.x, q.y - w.y) > 28, n + ": two dots touch");
        }
    }
    const far = q => Math.hypot(q.x - 172, q.y - 131);
    const [a, b] = P.dots([{ ssid: "a", pct: 90 }, { ssid: "b", pct: 20 }]); assert.ok(far(a) < far(b));
    const one = P.dots(nets.slice(0, 4)), two = P.dots(nets.slice(0, 4).reverse());
    for (const q of one) { const w = two.find(x => x.net.ssid === q.net.ssid); assert.deepStrictEqual([q.x, q.y], [w.x, w.y]); }
});
test("a dot swells as the sweep passes it", () => {
    assert.ok(P.ping(90, 0) > 1.5, "the sweep points right at 90, where 0 degrees is");
    assert.ok(P.ping(130, 0) < 1.55 && P.ping(130, 0) > 1); assert.strictEqual(P.ping(89, 0), 1); assert.strictEqual(P.ping(300, 0), 1);
});
test("what the radar says about a network", () => {
    const n = o => Object.assign({ ssid: "x", pct: 80, active: false, saved: false, secure: true }, o);
    assert.strictEqual(P.netNote(null), "Pick a dot on the radar");
    assert.strictEqual(P.netNote(n({ active: true })), "Connected, strong signal");
    assert.strictEqual(P.netNote(n({ active: true, pct: 30 })), "Connected, weak signal");
    assert.strictEqual(P.netNote(n({})), "Needs a password"); assert.strictEqual(P.netNote(n({ saved: true })), "Saved"); assert.strictEqual(P.netNote(n({ secure: false })), "Open, no password");
    assert.strictEqual(P.netNote(n({}), "x"), "Joining…"); assert.strictEqual(P.netNote(n({}), "", "Wrong password"), "Wrong password");
});
test("the sky and the sun follow the brightness and stay in the picture", () => {
    for (const b of [0, 0.3, 0.64, 1]) { const s = P.sun(b), t = P.tileSun(b); assert.ok(s.x > 90 && s.x < 300 && s.y > 30 && s.y < 120, "card " + b); assert.ok(t.x > 50 && t.x < 140 && t.y > 20 && t.y < 70, "tile " + b); }
    assert.ok(P.sun(0.9).x > P.sun(0.1).x); assert.ok(P.skyTop(1)[2] > P.skyTop(0)[2]);
    assert.strictEqual(P.veil(false, 1), 0); assert.ok(P.veil(true, 1) > P.veil(true, 0) && P.veil(true, 0) > 0);
});
test("the wave's bars", () => {
    const b = P.bars(40); assert.strictEqual(b.length, 40); assert.strictEqual(b[0].f, 0); assert.strictEqual(b[39].f, 1);
    assert.ok(b.every(q => q.h > 0 && q.h <= 1 && q.ms >= 900 && q.start >= 0 && q.start < 1));
    assert.ok(P.driftMs(1) < P.driftMs(0));
});
test("Stay awake: 5-minute steps to 4 hours, the slider and the cup agree", () => {
    assert.deepStrictEqual([P.slideSteps(0), P.slideSteps(1), P.slideSteps(2)], [1, 48, 48]);
    for (const s of [1, 12, 48]) assert.strictEqual(P.slideSteps(P.awakeSlide(s * 5)), s);
    assert.deepStrictEqual([P.awakeBig(false, 30), P.awakeBig(false, 60), P.awakeBig(false, 95), P.awakeBig(true, 0), P.awakeBig(false, 0.2), P.awakeBig(false, 59.2)], ["30 min", "1:00 h", "1:35 h", "No end", "1 min", "1:00 h"]);
    assert.deepStrictEqual([P.cupFill(true, 0), P.cupFill(false, 240), P.cupFill(false, 60)], [1, 1, 0.25]);
    assert.deepStrictEqual([P.awakeLine(false, 0), P.awakeLine(true, 0), P.awakeLine(true, at(18, 5))], ["The screen sleeps as usual", "Awake until you stop it", "Awake until 18:05"]);
});
test("Do not disturb and the battery's modes", () => {
    assert.deepStrictEqual([P.quietLine(false, 3), P.quietLine(true, 0), P.quietLine(true, 1), P.quietLine(true, 3)], ["Everything pops up", "Nothing held back", "1 notification held back", "3 notifications held back"]);
    assert.deepStrictEqual(plain(P.modes(false).map(m => m.key)), ["saver", "balanced"]); assert.strictEqual(P.modes(true).length, 3);
    assert.strictEqual(P.modeLine("performance"), "Everything at full speed");
});
test("every icon a button, mode or device names is there", () => {
    for (const k of ["wifi", "wifi2", "cable", "volume", "mute", "back", "next", "note", "sun", "moon", "cup", "bell"]) assert.ok(P.ICONS[k], k);
    for (const m of P.MODES) assert.ok(P.ICONS[m.icon], m.icon);
    for (const w of ["Headphones", "Mouse", "Keyboard", "Game controller", "Phone", "Watch", "Speaker", "Computer", "Device"]) assert.ok(P.ICONS[P.deviceIcon(w)], w);
});

test("earbuds are known by their name: Bluetooth calls them headphones", () => {
    for (const n of ["Buds Pro", "Galaxy Buds2", "AirPods Pro", "TWS", "TWS-i12", "Redmi Buds 4", "Nothing Ear (2)", "soundcore Liberty earphones", "OnePlus earbud"]) assert.strictEqual(P.deviceIcon("Headphones", n), "buds", n);
    for (const n of ["WH-1000XM5", "JBL Tune 510BT", "Heart Beats", "Podium", "", undefined]) assert.strictEqual(P.deviceIcon("Headphones", n), "head", n);
    // a speaker is one by its kind, or by its name when it says it is a headset
    for (const n of ["JBL Flip 6", "JBL Charge 5", "Bose SoundLink Mini", "Sony SRS-XB13", "Wonderboom", "Samsung Soundbar", "Living room speaker", "HomePod mini", "Echo Dot"]) assert.strictEqual(P.deviceIcon("Headphones", n), "speaker", n);
    for (const n of ["Bose SoundLink On-Ear", "SoundLink around-ear II", "Boomers", "JBL Tune 510BT"]) assert.strictEqual(P.deviceIcon("Headphones", n), "head", n);
    assert.strictEqual(P.deviceIcon("Speaker", "Anything"), "speaker"); assert.strictEqual(P.deviceIcon("Speaker", "Echo Buds"), "buds"); assert.strictEqual(P.deviceIcon("Mouse", "Boom"), "mouse"); assert.ok(P.WHOLE.speaker && P.SOLID.speaker);
    assert.strictEqual(P.deviceIcon("Mouse", "Buds mouse"), "mouse"); assert.notStrictEqual(P.deviceIcon("Speaker", "HomePod mini"), "buds");
    assert.ok(P.ICONS.buds && P.SOLID.buds && P.SOLID.head);
});

test("the coffee stays inside the cup, stands as high as the time left, and its wave repeats every 60 px", () => {
    const pts = p => p.slice(1, -1).split("L").map(q => q.split(" ").map(Number));
    for (const fill of [0, 0.05, 0.3, 1]) for (const shift of [0, 17, 44]) {
        const list = pts(P.coffee(fill, shift));
        for (const [x, y] of list) assert.ok(x >= 20 && x <= 106 && y >= 50 && y <= P.cupFloor(x) + 0.01, fill + ": " + x + "," + y);
    }
    const top = fill => Math.min(...pts(P.coffee(fill, 0)).map(q => q[1]));
    assert.ok(top(1) < 54 && top(0.5) > 82 && top(0.5) < 90 && top(0) > 115);
    assert.strictEqual(P.coffee(0.6, 60), P.coffee(0.6, 0)); assert.notStrictEqual(P.coffee(0.6, 20), P.coffee(0.6, 0));
    assert.ok(Math.abs(P.cupFloor(63) - 128) < 1e-9 && Math.abs(P.cupFloor(20) - 94) < 1e-9);
});

test("with many outputs the first ones show, and the one in use always does", () => {
    const o = JSON.parse(JSON.stringify([P.fewOuts(["a", "b", "c"], "b", 2), P.fewOuts(["a", "b", "c"], "c", 2), P.fewOuts(["a"], "a", 5), P.fewOuts(["a", "b", "c"], "x", 2)]));
    assert.deepStrictEqual(o, [["a", "b"], ["a", "c"], ["a"], ["a", "b"]]);
});

test("a network listed twice is one dot", () => {
    const n = (ssid, pct) => ({ ssid, pct });
    assert.strictEqual(P.dots([n("Home", 80), n("Cafe", 50), n("Home", 40)]).map(d => d.net.ssid + d.net.pct).sort().join(), "Cafe50,Home80");
});

// The sentences are Quickshell's own (src/network/enums.cpp, ConnectionFailReason::toString).
test("why a network could not be joined", () => {
    assert.strictEqual(P.failWhy("Secrets were required but not provided", true), "password");
    for (const r of ["Wi-Fi supplicant disconnected", "Wi-Fi supplicant failed", "Wi-Fi connection took too long to authenticate"]) { assert.strictEqual(P.failWhy(r, true), "password"); assert.strictEqual(P.failWhy(r, false), "late"); }
    assert.strictEqual(P.failWhy("Wi-Fi network could not be found", true), "far");
    assert.strictEqual(P.failWhy("Timeout", true), "late");
    for (const r of ["Unknown", "", undefined, "Connection failed (exit 4)"]) assert.strictEqual(P.failWhy(r, true), "other");
    for (const w of ["password", "far", "late", "other", "nonsense"]) assert.ok(P.failLine(w).length > 10);
});

test("what can be a Wi-Fi password", () => {
    for (const t of ["12345678", "a".repeat(63), "0123456789abcdefABCDEF".repeat(3).slice(0, 64)]) assert.ok(P.passwordFits(t), t);
    for (const t of ["", "1234567", "g".repeat(64), "a".repeat(65), undefined]) assert.ok(!P.passwordFits(t), String(t));
});

test("the saved networks: the one in use, those in reach, the others; each once", () => {
    const l = P.savedList([{ ssid: "Hotel" }, { ssid: "Cafe" }, { ssid: "Home" }, { ssid: "Cafe" }], [{ ssid: "Home", active: true }, { ssid: "Cafe" }, { ssid: "New" }]);
    assert.strictEqual(l.map(s => s.ssid + " " + s.note).join(), "Home Connected,Cafe In reach,Hotel Out of reach");
});

test("the list grows with its tiles, then scrolls; the radar says how many it left out", () => {
    assert.deepStrictEqual([0, 1, 2, 3, 6, 7, 30].map(P.listHeight), [0, 54, 54, 116, 178, 223, 223]);
    assert.deepStrictEqual([0, 12, 13, 20].map(n => P.beyond(Array(n).fill({}))), [0, 0, 1, 8]);
});

test("Power: Lock and Sleep on a press, the rest held, each with the island's command", () => {
    const N = load("notchcontrols.js", path.resolve(__dirname, "../../qi/yemi/notchcontrols"));
    assert.deepStrictEqual(plain(P.QUICK).map(a => a.key), ["lock", "sleep"]);
    assert.deepStrictEqual(plain(P.heldRows(true)).map(r => r.map(a => a.key)), [["hibernate", "logout"], ["restart", "shutdown"]]);
    assert.deepStrictEqual(plain(P.heldRows(false)).map(r => r.map(a => a.key)), [["logout"], ["restart", "shutdown"]]);
    for (const a of P.QUICK.concat(P.HELD)) {
        assert.ok(P.ICONS[a.icon], a.icon);
        assert.ok(N.actionArgv(a.key, "/home/x/.config", "hyprland").length, a.key + " runs something");
        assert.strictEqual(N.ACTIONS[a.key].hold, P.HELD.indexOf(a) >= 0, a.key + " is held here as on the island");
        assert.strictEqual(N.ACTIONS[a.key].name, a.name);
    }
    assert.deepStrictEqual(['s "yes"', 's "challenge"', 's "no"', 's "na"', "", null].map(x => P.canHibernate(x)), [true, true, false, false, false, false]);
});
test("Power opens a card but is not a button that Settings can hide", () => {
    assert.strictEqual(P.button("power").card, "Power");
    assert.ok(!plain(P.shown([], [])).includes("power"));
    assert.strictEqual(P.button("nonsense"), null);
    for (const k of ["power", "gear"]) assert.ok(P.ICONS[k], k);
});
