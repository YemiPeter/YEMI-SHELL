// The island's Display and Volume cards (qi/yemi/notchcontrols/notchcontrols.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchcontrols/notchcontrols.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={normKind,normDisplayLook,normVolumeLook,size,brightness,percent,stepped,PRESETS,presetAt,warmthOf,kelvinOf,kelvinText,nightLine,warmthAt,dialValue,dialAngle,sunAt,wave,volumeLine,appsLine};", C);
const N = C.N;
const J = v => JSON.parse(JSON.stringify(v));

test("kinds and looks: C is the default for both cards", () => {
    assert.strictEqual(N.normKind("volume"), "volume");
    assert.strictEqual(N.normKind("x"), "display");
    assert.strictEqual(N.normDisplayLook(undefined), "horizon");
    assert.strictEqual(N.normDisplayLook("faders"), "faders");
    assert.strictEqual(N.normDisplayLook("wave"), "horizon");
    assert.strictEqual(N.normVolumeLook(undefined), "wave");
    assert.strictEqual(N.normVolumeLook("dial"), "dial");
    assert.strictEqual(N.normVolumeLook("horizon"), "wave");
    assert.deepStrictEqual(J(N.size(1)), { width: 800, height: 300 });
});

test("levels: brightness never black, 5 % steps, presets", () => {
    assert.strictEqual(N.brightness(0), 0.01);
    assert.strictEqual(N.brightness(2), 1);
    assert.strictEqual(N.percent(0.624), 62);
    assert.strictEqual(N.stepped(0.62, 1), 0.65);
    assert.strictEqual(N.stepped(0.62, -1), 0.55);
    assert.strictEqual(N.stepped(0.98, 1), 1);
    assert.strictEqual(N.stepped(0.02, -1), 0);
    assert.strictEqual(N.presetAt(0.45), 1);
    assert.strictEqual(N.presetAt(0.99), 2);
    assert.strictEqual(N.presetAt(0.3), -1);
    assert.strictEqual(N.PRESETS[0].name, "Night");
});

test("night light warmth: kelvin both ways, the words", () => {
    assert.strictEqual(N.warmthOf(6000), 0);
    assert.strictEqual(N.warmthOf(2500), 1);
    assert.strictEqual(N.kelvinOf(0), 6000);
    assert.strictEqual(N.kelvinOf(1), 2500);
    assert.strictEqual(N.kelvinOf(0.5), 4300);
    assert.strictEqual(N.kelvinText(3400), "3 400 K");
    assert.strictEqual(N.nightLine(true, 4500), "On  ·  4 500 K");
    assert.strictEqual(N.nightLine(false, 4500), "Off");
    assert.strictEqual(N.warmthAt(3400), 1);
});

test("the dial: a point on the arc gives its value; the gap snaps to the nearer end", () => {
    const at = deg => [Math.cos(deg * Math.PI / 180), Math.sin(deg * Math.PI / 180)];
    assert.ok(Math.abs(N.dialValue(...at(135)) - 0) < 1e-9);
    assert.ok(Math.abs(N.dialValue(...at(270)) - 0.5) < 1e-9);     // straight up
    assert.ok(Math.abs(N.dialValue(...at(45)) - 1) < 1e-9);
    assert.strictEqual(N.dialValue(...at(80)), 1);                  // the gap, nearer the end
    assert.strictEqual(N.dialValue(...at(100)), 0);                 // the gap, nearer the start
    assert.ok(Math.abs(N.dialAngle(0.5) - 1.5 * Math.PI) < 1e-9);
});

test("the horizon sun rises with the level; the wave is fixed and taller in the middle", () => {
    const lo = N.sunAt(0, 700, 150), hi = N.sunAt(1, 700, 150), mid = N.sunAt(0.5, 700, 150);
    assert.ok(lo.x < mid.x && mid.x < hi.x);
    assert.ok(mid.y < lo.y);
    const w = N.wave(60);
    assert.strictEqual(w.length, 60);
    assert.deepStrictEqual(J(w), J(N.wave(60)));
    assert.ok(w.every(h => h >= 0.16 && h <= 1));
    assert.strictEqual(N.volumeLine(true, "Speakers"), "Muted");
    assert.strictEqual(N.volumeLine(false, ""), "No output");
    assert.strictEqual(N.appsLine(1), "1 app playing");
    assert.strictEqual(N.appsLine(3), "3 apps playing");
});

test("app tiles: a steady colour and the first letter", () => {
    const C2 = {}; vm.runInNewContext(src + "\nthis.N={appTint,appLetter,TINTS};", C2);
    assert.strictEqual(C2.N.appTint("Spotify"), C2.N.appTint("Spotify"));
    assert.ok(C2.N.TINTS.includes(C2.N.appTint("Firefox")));
    assert.strictEqual(C2.N.appLetter("firefox"), "F");
    assert.strictEqual(C2.N.appLetter(""), "?");
});
