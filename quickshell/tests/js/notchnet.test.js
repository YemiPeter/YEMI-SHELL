// The island's Wi-Fi and Bluetooth cards (qi/yemi/notchnet/notchnet.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchnet/notchnet.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={normWifiLook,normBtLook,signalPct,bars,signalWord,wifiGlyph,networks,savedOf,tag,tapAction,radarSpot,radarOrder,bytes,rate,parseStats,connectedLine,batteryPct,kindWord,devices,mainDevice,action,status,statusLine,adapterLine,connectedCount};", C);
const N = C.N;
const J = v => JSON.parse(JSON.stringify(v));

test("looks: radar for Wi-Fi and device for Bluetooth by default", () => {
    assert.strictEqual(N.normWifiLook(undefined), "radar");
    assert.strictEqual(N.normWifiLook("glow"), "glow");
    assert.strictEqual(N.normWifiLook("tiles"), "radar");
    assert.strictEqual(N.normBtLook(""), "device");
    assert.strictEqual(N.normBtLook("tiles"), "tiles");
    assert.strictEqual(N.normBtLook("radar"), "device");
});

test("signal: 0..1 or 0..100, four bars", () => {
    assert.strictEqual(N.signalPct(0.84), 84);
    assert.strictEqual(N.signalPct(84), 84);
    assert.strictEqual(N.signalPct(140), 100);
    assert.deepStrictEqual([0, 10, 30, 55, 80].map(N.bars), [0, 1, 2, 3, 4]);
    assert.strictEqual(N.signalWord(0.8), "Strong");
    assert.strictEqual(N.signalWord(45), "Fair");
    assert.strictEqual(N.signalWord(20), "Weak");
    assert.notStrictEqual(N.wifiGlyph(80, true), N.wifiGlyph(80, false));
});

test("networks: the one in use, then saved, then strongest; tags and taps", () => {
    const list = [
        { ssid: "Cafe", strength: 0.9, isSecure: false, active: false },
        { ssid: "", strength: 1, isSecure: true, active: false },
        { ssid: "Home", strength: 0.5, isSecure: true, active: true },
        { ssid: "Office", strength: 0.3, isSecure: true, active: false },
        { ssid: "Neighbour", strength: 0.95, isSecure: true, active: false }];
    const n = N.networks(list, ["Office"]);
    assert.deepStrictEqual(J(n.map(x => x.ssid)), ["Home", "Office", "Neighbour", "Cafe"]);
    assert.deepStrictEqual(J(n.map(N.tag)), ["Connected", "Saved", "", "Open"]);
    assert.deepStrictEqual(J(n.map(N.tapAction)), ["disconnect", "join", "password", "join"]);
    assert.strictEqual(N.networks(null, null).length, 0);
});

test("radar: stronger sits nearer the middle; dots spread round; a name keeps its place", () => {
    const strong = N.radarSpot("Home", 95, 100, 0, 4), weak = N.radarSpot("Home", 10, 100, 0, 4);
    const d = p => Math.hypot(p.x, p.y);
    assert.ok(d(strong) < d(weak));
    assert.ok(d(weak) <= 100 && d(strong) >= 30);
    assert.deepStrictEqual(J(N.radarSpot("Home", 60, 100, 1, 4)), J(N.radarSpot("Home", 60, 100, 1, 4)));
    // four dots at the same strength are a quarter turn apart, give or take the nudge
    const spots = [0, 1, 2, 3].map(i => N.radarSpot("N" + i, 50, 100, i, 4));
    for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++)
        assert.ok(Math.hypot(spots[i].x - spots[j].x, spots[i].y - spots[j].y) > 40, i + "-" + j);
    assert.deepStrictEqual(J(N.radarOrder([{ ssid: "b" }, { ssid: "a" }])), ["a", "b"]);
});

test("traffic words and the stats line", () => {
    assert.strictEqual(N.bytes(500), "500 B");
    assert.strictEqual(N.bytes(1.2 * 1024 ** 3), "1.2 GB");
    assert.strictEqual(N.rate(10.75e6), "86 Mb/s");
    assert.strictEqual(N.rate(100), "800 b/s");
    assert.deepStrictEqual(J(N.parseStats("1000 2000 192.168.1.24/24")), { rx: 1000, tx: 2000, ip: "192.168.1.24" });
    assert.deepStrictEqual(J(N.parseStats("")), { rx: 0, tx: 0, ip: "" });
    assert.strictEqual(N.connectedLine("5 GHz", 80), "Connected  ·  5 GHz  ·  Strong");
    assert.strictEqual(N.connectedLine("", 0), "Connected");
});

test("Bluetooth: batteries, kinds, order, the big device and the key", () => {
    assert.strictEqual(N.batteryPct({ battery: 0.78 }), 78);
    assert.strictEqual(N.batteryPct({ battery: 0 }), -1);
    assert.strictEqual(N.batteryPct({ battery: 0.5, batteryAvailable: false }), -1);
    assert.strictEqual(N.kindWord("audio-headset"), "Headphones");
    assert.strictEqual(N.kindWord("input-mouse"), "Mouse");
    assert.strictEqual(N.kindWord("weird"), "Device");
    const list = N.devices([
        { name: "", address: "AA:BB", paired: false },
        { name: "Mouse", icon: "input-mouse", paired: true, connected: true, battery: 0.4 },
        { name: "Buds", icon: "audio-headset", paired: true, connected: true, battery: 0.78 },
        { name: "Keys", icon: "input-keyboard", paired: true },
        { name: "Pixel", icon: "phone" }]);
    assert.deepStrictEqual(J(list.map(d => d.name)), ["Buds", "Mouse", "Keys", "Pixel", "AA:BB"]);
    assert.strictEqual(N.mainDevice(list).name, "Buds");                       // audio first
    assert.strictEqual(N.mainDevice(list.filter(d => !d.connected)), null);
    assert.deepStrictEqual(J(list.map(N.action)), ["Disconnect", "Disconnect", "Connect", "Pair", "Pair"]);
    assert.strictEqual(N.statusLine(list[0]), "Connected  ·  78%");
    assert.strictEqual(N.statusLine(list[2]), "Paired");
    assert.strictEqual(N.connectedCount(list), 2);
    assert.strictEqual(N.adapterLine(true, 2), "On  ·  2 connected");
    assert.strictEqual(N.adapterLine(false, 2), "Off");
});

test("the saved networks, as nmcli tells them", () => {
    const text = "u-1\n900\nStudio\n\nu-2\n0\nAT&T: $Home\n\nu-3\n1200\nLibrary\n\nu-4\n\n\n";
    assert.deepStrictEqual(J(N.savedOf(text)), [{ uuid: "u-3", last: 1200, ssid: "Library" }, { uuid: "u-1", last: 900, ssid: "Studio" }, { uuid: "u-2", last: 0, ssid: "AT&T: $Home" }]);
    assert.deepStrictEqual(J(N.savedOf("")), []);
});

test("saved is what NetworkManager knows, not what a profile is called", () => {
    const l = J(N.networks([{ ssid: "Home", strength: 60, isSecure: true, known: true }, { ssid: "Cafe", strength: 50, known: false }, { ssid: "Old", strength: 40 }, { ssid: "Work", strength: 30, isSecure: true, needsUser: true }], ["Cafe", "Old"]));
    assert.deepStrictEqual(l.map(n => [n.ssid, n.saved, n.user]), [["Home", true, false], ["Old", true, false], ["Cafe", false, false], ["Work", false, true]]);
});
