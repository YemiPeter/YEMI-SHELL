// The resting island's "idle life" (qi/yemi/idle/idlelife.js): which scene shows when, and how
// the eyes move.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/idle/idlelife.js"), "utf8").replace(".pragma library", "");
const L = {};
vm.runInNewContext(src + "\nthis.scene=scene;this.clockText=clockText;this.timerText=timerText;this.timerDone=timerDone;this.nextLook=nextLook;this.followCursor=followCursor;this.nextBlink=nextBlink;this.nextMood=nextMood;", L);

const MIN = 60000;
// A moment well inside no window: 2 minutes 10 s past a 5-minute mark (date window is the first 8 s,
// glance window 20..28 s of each 45 s cycle, eye peek 60..72 s of each 90 s cycle).
const base = 1000 * 60 * 60 * 24 * 1000; // a whole number of minutes
const quiet = base + 2 * MIN + 10000;
const glances = [{ key: "weather", text: "12° rain" }, { key: "battery", text: "61%" }];

test("a quiet moment shows the clock", () => {
    assert.equal(L.scene({ now: quiet, o: {}, glances }).name, "clock");
});

test("the clock rolls over to the date for 8 s every 5 minutes", () => {
    assert.equal(L.scene({ now: base + 5 * MIN + 1000, o: { face: "mix" }, glances }).name, "date");
    assert.equal(L.scene({ now: base + 5 * MIN + 7999, o: { face: "mix" }, glances }).name, "date");
    assert.notEqual(L.scene({ now: base + 5 * MIN + 8000, o: { face: "mix" }, glances }).name, "date");
    assert.notEqual(L.scene({ now: base + 5 * MIN + 1000, o: { face: "mix", dateEveryMin: 0 }, glances }).name, "date");
    assert.equal(L.scene({ now: base + 60 * MIN + 1000, o: { face: "mix", dateEveryMin: 60 }, glances }).name, "date");
});

test("glances show one after another, then the clock comes back", () => {
    const cycleStart = base + 45000 * 100; // a whole glance cycle
    const at = (s) => L.scene({ now: cycleStart + s * 1000, o: { dateEveryMin: 0 }, glances });
    assert.equal(at(19.9).name, "clock");
    assert.equal(at(20).glance.key, "weather");
    assert.equal(at(23.9).glance.key, "weather");
    assert.equal(at(24).glance.key, "battery");
    assert.equal(at(28).name, "clock");
    assert.equal(L.scene({ now: cycleStart + 21000, o: { dateEveryMin: 0, glance: false }, glances }).name, "clock");
    assert.equal(L.scene({ now: cycleStart + 21000, o: { dateEveryMin: 0 }, glances: [{ key: "w", text: "" }] }).name, "clock");
});

test("in mix the eyes peek for 12 s every 90 s; eyes face always, clock face never", () => {
    const c = base + 90000 * 1000;
    const o = { face: "mix", dateEveryMin: 0, glance: false };
    assert.equal(L.scene({ now: c + 61000, o }).name, "eyes");
    assert.equal(L.scene({ now: c + 73000, o }).name, "clock");
    assert.equal(L.scene({ now: c + 10000, o: { ...o, face: "eyes" } }).name, "eyes");
    assert.equal(L.scene({ now: c + 61000, o: { ...o, face: "clock" } }).name, "clock");
});

test("a running timer wins over everything; plugging in shows charging for 6 s", () => {
    const t = { running: true, leftSec: 90, total: 300 };
    assert.equal(L.scene({ now: base + 1000, o: {}, glances, timer: t }).name, "timer");
    assert.equal(L.scene({ now: quiet, o: {}, chargingSince: quiet - 5000 }).name, "charge");
    assert.equal(L.scene({ now: quiet, o: {}, chargingSince: quiet - 6000 }).name, "clock");
    assert.equal(L.scene({ now: quiet, o: {}, chargingSince: 0 }).name, "clock");
});

test("clock, date and timer texts", () => {
    const d = new Date(2026, 11, 21, 9, 5);
    assert.equal(L.clockText(d, false), "09:05");
    assert.equal(L.clockText(d, true), "Mon 21 Dec");
    assert.equal(L.timerText(245), "4:05");
    assert.equal(L.timerText(3723), "1:02:03");
    assert.equal(L.timerText(-3), "0:00");
    assert.equal(L.timerDone(75, 300), 0.75);
    assert.equal(L.timerDone(10, 0), 0);
});

test("eyes look around in small moves, sometimes far, sometimes back to centre", () => {
    const centre = L.nextLook(0.9, 0.9, 0.1);
    assert.deepEqual([centre.x, centre.y], [0, 0]);
    const small = L.nextLook(1, 1, 0.5);
    assert.ok(small.x <= 0.55 && small.y <= 0.35, JSON.stringify(small));
    const far = L.nextLook(1, 0, 0.9);
    assert.equal(far.x, 1);
    assert.equal(far.y, -0.7);
    for (const r of [[0, 0, 0.3], [1, 1, 0.99], [0.5, 0.5, 0.5]]) {
        const l = L.nextLook(...r);
        assert.ok(l.holdMs >= 600 && l.holdMs <= 2600, "hold " + l.holdMs);
        assert.ok(Math.abs(l.x) <= 1 && Math.abs(l.y) <= 1);
    }
});

test("eyes follow a nearby cursor and ignore a far one", () => {
    assert.equal(L.followCursor(300, 0, 200), null);
    const right = L.followCursor(150, 0, 200);
    assert.equal(right.x, 1);
    assert.equal(right.y, 0);
    const near = L.followCursor(30, 0, 200);
    assert.ok(near.x > 0 && near.x < 1, JSON.stringify(near));
    const up = L.followCursor(0, -150, 200);
    assert.equal(up.y, -0.7);
});

test("blinks come every 1.8 to 6 s, one in five doubled; moods", () => {
    assert.deepEqual(L.nextBlink(0, 0.5), { inMs: 1800, double: false });
    assert.deepEqual(L.nextBlink(1, 0.1), { inMs: 6000, double: true });
    assert.equal(L.nextMood(0.05, 1000), "happy");
    assert.equal(L.nextMood(0.15, 1000), "curious");
    assert.equal(L.nextMood(0.5, 1000), "normal");
    assert.equal(L.nextMood(0.05, 6 * MIN), "sleepy");
});

test("time and date face: the reference look, no date roll; 12-hour time", () => {
    const o = { face: "datetime", glance: false };
    assert.equal(L.scene({ now: base + 5 * MIN + 1000, o }).name, "clock");
    assert.equal(L.scene({ now: base + 90000 * 1000 + 61000, o }).name, "clock"); // no eye peeks either
    assert.equal(L.clockText(new Date(2026, 11, 7, 23, 38), false, true), "11:38 PM");
    assert.equal(L.clockText(new Date(2026, 11, 7, 0, 5), false, true), "12:05 AM");
    assert.equal(L.clockText(new Date(2026, 11, 7, 12, 0), false, true), "12:00 PM");
    assert.equal(L.clockText(new Date(2026, 11, 7, 9, 5), false, true), "9:05 AM");
    assert.equal(L.clockText(new Date(2026, 11, 7, 23, 38), true, true), "Mon 7 Dec");
});

test("a workspace switch rolls the number in for 0.9 s, over everything", () => {
    const t = { running: true, leftSec: 90, total: 300 };
    assert.equal(L.scene({ now: quiet, o: {}, workspaceAt: quiet - 500, timer: t }).name, "workspace");
    assert.equal(L.scene({ now: quiet, o: {}, workspaceAt: quiet - 900 }).name, "clock");
    assert.equal(L.scene({ now: quiet, o: {}, workspaceAt: 0 }).name, "clock");
});
