// The island's Stay awake page (qi/yemi/notchawake/notchawake.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchawake/notchawake.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.A={LOOKS,look,size,MIN,MAX,PRESETS,DIAL_TURN,clamp,presetLabel,presetWords,countdown,left,length,until,rulerDrag,rulerTap,dialMinutes,angleAt,dialPart,cupFill,today,sessionsLine};", C);
const A = C.A;

test("looks: the ruler (A) by default, the dial (B) and the cup (C) to choose", () => {
    assert.strictEqual(A.look(undefined), "ruler");
    assert.strictEqual(A.look("dial"), "dial");
    assert.strictEqual(A.look("cup"), "cup");
    assert.strictEqual(A.look("x"), "ruler");
});

test("minutes stay between 1 and 8 hours; quick times", () => {
    assert.strictEqual(A.clamp(0), 1);
    assert.strictEqual(A.clamp(999), 480);
    assert.strictEqual(A.clamp(44.6), 45);
    assert.strictEqual(A.presetLabel(45), "45m");
    assert.strictEqual(A.presetLabel(120), "2h");
    assert.strictEqual(A.presetLabel(-1), "\u221e");
    assert.strictEqual(A.presetWords(60), "1 hour");
    assert.strictEqual(A.presetWords(-1), "Always");
    assert.ok(A.PRESETS.includes(-1));
});

test("countdown, time left, a length, until", () => {
    assert.strictEqual(A.countdown(2652000), "0:44:12");
    assert.strictEqual(A.countdown(3725000), "1:02:05");
    assert.strictEqual(A.countdown(-5), "0:00:00");
    assert.strictEqual(A.left(2652000), "45 min left");
    assert.strictEqual(A.left(3900000), "1 h 5 min left");
    assert.strictEqual(A.left(7200000), "2 h left");
    assert.strictEqual(A.length(90), "1 h 30 min");
    assert.strictEqual(A.length(45), "45 min");
    assert.strictEqual(A.until(0), "");
    assert.match(A.until(Date.UTC(2026, 11, 25, 18, 52)), /^until \d\d:\d\d$/);
});

test("the ruler: drag left for more, a tap moves to the minute under it", () => {
    assert.strictEqual(A.rulerDrag(45, -100, 10), 55);
    assert.strictEqual(A.rulerDrag(45, 100, 10), 35);
    assert.strictEqual(A.rulerDrag(5, 1000, 10), 1);
    assert.strictEqual(A.rulerTap(45, 300, 400, 10), 55);
    assert.strictEqual(A.rulerTap(45, 200, 400, 10), 45);
});

test("the dial: angle to minutes on a 5-minute grid, a full turn is two hours", () => {
    assert.strictEqual(A.dialMinutes(90), 30);
    assert.strictEqual(A.dialMinutes(180), 60);
    assert.strictEqual(A.dialMinutes(181), 60);
    assert.strictEqual(A.dialMinutes(0), 120);         // the top is a full turn, never zero
    assert.strictEqual(A.dialMinutes(-90), 90);
    assert.strictEqual(Math.round(A.angleAt(10, 0, 0, 0)), 90);   // right of the centre
    assert.strictEqual(Math.round(A.angleAt(0, -10, 0, 0)), 0);   // above
    assert.strictEqual(Math.round(A.angleAt(0, 10, 0, 0)), 180);  // below
    assert.strictEqual(A.dialPart(60), 0.5);
    assert.strictEqual(A.dialPart(240), 1);
});

test("the cup: empty when off, full when always on, drains with the time", () => {
    assert.strictEqual(A.cupFill(1000, 2000, false, false), 0);
    assert.strictEqual(A.cupFill(0, 0, true, true), 1);
    assert.strictEqual(A.cupFill(500, 2000, true, true), 1);    // always on: full, whatever was set before
    assert.strictEqual(A.cupFill(1000, 2000, true, false), 0.5);
    assert.strictEqual(A.cupFill(0, 2000, true, false), 0.04);   // a last drop until it stops
    assert.strictEqual(A.cupFill(5000, 2000, true, false), 1);
});

test("today", () => {
    assert.strictEqual(A.today(0), "none yet");
    assert.strictEqual(A.today(40 * 60000), "40 min");
    assert.strictEqual(A.today(135 * 60000), "2 h 15 min");
    assert.strictEqual(A.sessionsLine(1), "kept awake, in 1 session");
    assert.strictEqual(A.sessionsLine(3), "kept awake, in 3 sessions");
});
