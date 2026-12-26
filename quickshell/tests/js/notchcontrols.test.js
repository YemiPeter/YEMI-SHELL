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
    assert.strictEqual(N.normKind("wifi"), "wifi");
    assert.strictEqual(N.normKind("bluetooth"), "bluetooth");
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

test("the Power card: tap or hold, the pill's commands, modes and the battery line", () => {
    const P = {}; vm.runInNewContext(src + "\nthis.N={HOLD_MS,ACTIONS,TILES,tileRows,actionArgv,modesFor,hm,batteryLine,batteryTint};", P);
    const X = P.N;
    assert.deepStrictEqual(J(X.TILES), ["lock", "sleep", "hibernate", "restart", "shutdown"]);
    assert.deepStrictEqual(J(X.tileRows(true)), [["lock", "sleep", "hibernate"], ["restart", "shutdown"]]);
    assert.deepStrictEqual(J(X.tileRows(false)), [["lock", "sleep"], ["restart", "shutdown"]]);
    assert.ok(X.ACTIONS.hibernate.hold);
    assert.deepStrictEqual(J(X.actionArgv("hibernate", "/h/.config")), ["systemctl", "hibernate"]);
    assert.ok(!X.ACTIONS.lock.hold && !X.ACTIONS.sleep.hold);
    assert.ok(X.ACTIONS.restart.hold && X.ACTIONS.shutdown.hold && X.ACTIONS.logout.hold);
    assert.ok(X.HOLD_MS >= 800);
    assert.deepStrictEqual(J(X.actionArgv("shutdown", "/h/.config")), ["systemctl", "poweroff"]);
    assert.deepStrictEqual(J(X.actionArgv("restart", "/h/.config")), ["systemctl", "reboot"]);
    assert.deepStrictEqual(J(X.actionArgv("sleep", "/h/.config")), ["systemctl", "suspend"]);
    assert.deepStrictEqual(J(X.actionArgv("lock", "/h/.config")), ["/h/.config/hypr/scripts/lock.sh"]);
    assert.deepStrictEqual(J(X.actionArgv("logout", "/h/.config", "niri")), ["bash", "/h/.config/quickshell/scripts/logout.sh", "niri"]);
    assert.deepStrictEqual(J(X.actionArgv("nope", "/h")), []);
    assert.strictEqual(X.modesFor(true).length, 3);
    assert.deepStrictEqual(J(X.modesFor(false).map(m => m.key)), ["saver", "balanced"]);
    assert.strictEqual(X.hm(12000), "3 h 20");
    assert.strictEqual(X.hm(3600), "1 h");
    assert.strictEqual(X.hm(2700), "45 min");
    assert.strictEqual(X.batteryLine(false, 12000, 0, 78), "3 h 20 left");
    assert.strictEqual(X.batteryLine(true, 0, 1800, 60), "30 min to full");
    assert.strictEqual(X.batteryLine(true, 0, 0, 100), "Full");
    assert.strictEqual(X.batteryLine(false, 0, 0, 50), "On battery");
    assert.strictEqual(X.batteryTint(8, false), "#ff6b6b");
    assert.strictEqual(X.batteryTint(8, true), "#69db7c");
});

test("the liquid: rises from the bottom or pours from the left, calm when empty or full", () => {
    const L = {}; vm.runInNewContext(src + "\nthis.N={liquid};", L);
    const up = L.N.liquid(100, 80, 0.5, 0, 6, "up");
    assert.deepStrictEqual(J(up[0]), { x: 0, y: 80 });
    assert.deepStrictEqual(J(up[up.length - 1]), { x: 100, y: 80 });
    const surf = up.slice(1, -1).map(p => p.y);
    assert.ok(Math.max(...surf) - Math.min(...surf) > 1, "a wavy surface");
    assert.ok(Math.abs(surf.reduce((a, b) => a + b, 0) / surf.length - 40) < 6, "about half full");
    const empty = L.N.liquid(100, 80, 0, 0, 6, "up").slice(1, -1).map(p => p.y);
    assert.ok(empty.every(y => y === 80), "empty: nothing shows");
    const full = L.N.liquid(100, 80, 1, 0, 6, "up").slice(1, -1).map(p => p.y);
    assert.ok(full.every(y => y === 0), "full: flat to the top");
    const right = L.N.liquid(200, 40, 0.25, 1, 5, "right");
    assert.deepStrictEqual(J(right[0]), { x: 0, y: 0 });
    const xs = right.slice(1, -1).map(p => p.x);
    assert.ok(Math.abs(xs.reduce((a, b) => a + b, 0) / xs.length - 50) < 8, "a quarter of the way along");
});

test("the Log out pour: a rounded front that bulges forward in the middle, and a countdown", () => {
    const P = {}; vm.runInNewContext(src + "\nthis.N={pour,pourFront,countdown,HOLD_MS};", P);
    const pts = P.N.pour(300, 44, 0.5, 0, 14, 0);
    const front = pts.slice(1, -1);
    const mid = front[Math.floor(front.length / 2)].x, top = front[0].x, bottom = front[front.length - 1].x;
    assert.ok(mid > top + 10 && mid > bottom + 10, "the middle bulges forward");
    assert.ok(Math.abs(top - bottom) < 0.5, "top and bottom level");
    assert.ok(Math.abs(mid - 157) < 3, "about half way (with the bulge)");
    assert.ok(P.N.pour(300, 44, 1, 0, 14, 3).slice(1, -1).every(p => p.x === 300), "full: flat to the end");
    assert.ok(P.N.pour(300, 44, 0, 0, 14, 3).every(p => p.x === 0), "empty: nothing");
    assert.strictEqual(P.N.countdown(0, 1200), "Logging out in 1.2 s");
    assert.strictEqual(P.N.countdown(0.5, 1200), "Logging out in 0.6 s");
    assert.strictEqual(P.N.countdown(1, 1200), "Logging out in 0.0 s");
});
