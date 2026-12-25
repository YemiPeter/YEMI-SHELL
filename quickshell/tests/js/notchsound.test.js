// The island's Sound sources page (qi/yemi/notchsound/notchsound.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchsound/notchsound.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.S={LOOKS,normLook,size,appStreams,devices,deviceName,deviceKind,kindLine,kindGlyph,appName,maxVolume,clamp,percent,volumeText,volumeGlyph,emptyText};", C);
const S = C.S;
const J = v => JSON.parse(JSON.stringify(v));

const nodes = [
    { id: 1, isStream: true, isSink: true, audio: {}, name: "spotify" },
    { id: 2, isStream: true, isSink: false, audio: {}, name: "discord-mic" },
    { id: 3, isStream: false, isSink: true, audio: {}, name: "alsa_output.pci.analog", description: "Laptop speakers" },
    { id: 4, isStream: false, isSink: true, audio: {}, name: "bluez_output.AA_BB.1", description: "Galaxy Buds2 Pro" },
    { id: 5, isStream: false, isSink: false, audio: {}, name: "alsa_input.pci.analog", description: "Laptop mic" },
    { id: 6, isStream: false, isSink: false, audio: {}, name: "alsa_output.pci.analog.monitor" },
    { id: 7, isStream: true, isSink: true, audio: {}, name: "output.qi-send-x" },
    { id: 8, isStream: true, isSink: true, audio: null, name: "midi" }
];

test("three looks, B (devices) by default", () => {
    assert.deepStrictEqual(J(S.LOOKS), ["devices", "desk", "list"]);
    assert.strictEqual(S.normLook(undefined), "devices");
    assert.strictEqual(S.normLook("desk"), "desk");
    assert.deepStrictEqual(J(S.size(1)), { width: 800, height: 300 });
});

test("app streams: playing apps, or apps using a mic", () => {
    assert.deepStrictEqual(J(S.appStreams(nodes, false).map(n => n.id)), [1]);
    assert.deepStrictEqual(J(S.appStreams(nodes, true).map(n => n.id)), [2]);
    assert.deepStrictEqual(J(S.appStreams(null, false)), []);
});

test("devices: outputs or mics, the current one first, no monitors", () => {
    assert.deepStrictEqual(J(S.devices(nodes, nodes[3], false).map(n => n.id)), [4, 3]);
    assert.deepStrictEqual(J(S.devices(nodes, null, true).map(n => n.id)), [5]);
    assert.strictEqual(S.deviceName(nodes[3]), "Galaxy Buds2 Pro");
    assert.strictEqual(S.deviceName(null), "");
    assert.strictEqual(S.deviceKind(nodes[3]), "bluetooth");
    assert.strictEqual(S.deviceKind(nodes[2]), "speaker");
    assert.strictEqual(S.deviceKind({ name: "alsa_output.hdmi-stereo" }), "hdmi");
    assert.strictEqual(S.deviceKind({ name: "x", description: "USB Headset" }), "usb");
    assert.strictEqual(S.kindLine("bluetooth"), "Bluetooth");
    assert.strictEqual(S.kindLine("nope"), "Built in");
    assert.ok(S.kindGlyph("hdmi") && S.kindGlyph("nope"));
});

test("names and volumes", () => {
    assert.strictEqual(S.appName({ name: "Quickintosh" }), "Shell sounds");
    assert.strictEqual(S.appName({ name: "Spotify" }), "Spotify");
    assert.strictEqual(S.appName(null), "App");
    assert.strictEqual(S.maxVolume(false), 1);
    assert.strictEqual(S.maxVolume(true), 2);
    assert.strictEqual(S.clamp(1.6, false), 1);
    assert.strictEqual(S.clamp(1.6, true), 1.6);
    assert.strictEqual(S.clamp(-1, true), 0);
    assert.strictEqual(S.percent(0.724), 72);
    assert.strictEqual(S.volumeText(0.5, false), "50%");
    assert.strictEqual(S.volumeText(0.5, true), "Muted");
    assert.strictEqual(S.volumeGlyph(0.8, false, false), "\u{f057e}");
    assert.strictEqual(S.volumeGlyph(0.3, false, false), "\u{f057f}");
    assert.strictEqual(S.volumeGlyph(0.8, true, false), "\u{f075f}");
    assert.strictEqual(S.volumeGlyph(0.8, true, true), "\u{f036d}");
    assert.strictEqual(S.emptyText(true), "No app is using a microphone");
});
