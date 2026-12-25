// The island's power displays (qi/yemi/notchpower/notchpower.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchpower/notchpower.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.P={STEPS,lowStep,shouldWarn,minutesText,lowText,lowLife,batteryTone,AUTO_SAVER_MS,autoSaver};", C);
const P = C.P;

test("warning steps: 20, 10, 5; none plugged in or without a battery", () => {
    assert.strictEqual(P.lowStep(64, false, true), 0);
    assert.strictEqual(P.lowStep(21, false, true), 0);
    assert.strictEqual(P.lowStep(20, false, true), 20);
    assert.strictEqual(P.lowStep(11, false, true), 20);
    assert.strictEqual(P.lowStep(10, false, true), 10);
    assert.strictEqual(P.lowStep(6, false, true), 10);
    assert.strictEqual(P.lowStep(5, false, true), 5);
    assert.strictEqual(P.lowStep(1, false, true), 5);
    assert.strictEqual(P.lowStep(4, true, true), 0);
    assert.strictEqual(P.lowStep(4, false, false), 0);
});

test("each step warns once on the way down", () => {
    assert.strictEqual(P.shouldWarn(0, 20), true);
    assert.strictEqual(P.shouldWarn(20, 20), false);
    assert.strictEqual(P.shouldWarn(20, 10), true);
    assert.strictEqual(P.shouldWarn(10, 20), false);   // charging back up a little does not warn again
    assert.strictEqual(P.shouldWarn(10, 5), true);
    assert.strictEqual(P.shouldWarn(5, 0), false);
});

test("the card's words, louder each step", () => {
    assert.strictEqual(P.minutesText(900), "About 15 min left");
    assert.strictEqual(P.minutesText(5400), "About 1h 30m left");
    assert.strictEqual(P.minutesText(0), "");
    const a = P.lowText(20, 2700), b = P.lowText(10, 900), c = P.lowText(5, 300);
    assert.strictEqual(a.sub, "About 45 min left · plug in soon");
    assert.strictEqual(a.saver, false);
    assert.strictEqual(b.sub, "About 15 min left");
    assert.strictEqual(b.saver, true);
    assert.strictEqual(c.title, "Battery critical");
    assert.strictEqual(c.sub, "Save your work · plug in now");
    assert.strictEqual(c.stays, true);
    assert.strictEqual(P.lowText(10, 0).sub, "Plug in soon");
    assert.strictEqual(P.lowLife(20), 4000);
    assert.strictEqual(P.lowLife(10), 6000);
    assert.strictEqual(P.lowLife(5), 0);
});

test("the owner's bar battery colours", () => {
    assert.strictEqual(P.batteryTone(64, true), "teal");
    assert.strictEqual(P.batteryTone(64, false), "cream");
    assert.strictEqual(P.batteryTone(25, false), "amber");
    assert.strictEqual(P.batteryTone(15, false), "red");
});

test("the safety net: an ignored 10 % or 5 % warning turns power saver on after 30 s", () => {
    assert.strictEqual(P.AUTO_SAVER_MS, 30000);
    assert.strictEqual(P.autoSaver(10, false, false, false), true);
    assert.strictEqual(P.autoSaver(5, false, false, false), true);
    assert.strictEqual(P.autoSaver(20, false, false, false), false);   // no Saver key at 20 %
    assert.strictEqual(P.autoSaver(0, false, false, false), false);
    assert.strictEqual(P.autoSaver(10, true, false, false), false);    // plugged in
    assert.strictEqual(P.autoSaver(10, false, true, false), false);    // already on
    assert.strictEqual(P.autoSaver(5, false, false, true), false);     // the owner chose
});
