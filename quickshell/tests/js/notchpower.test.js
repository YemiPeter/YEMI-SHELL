// The island's power messages (qi/yemi/notchpower/notchpower.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchpower/notchpower.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.P={LEVELS,STEPS,levels,toggled,levelWord,levelsLine,isLow,speaks,lowStep,shouldWarn,timeText,message,CHARGE_MS,lowLife,batteryTone,AUTO_SAVER_MS,autoSaver,shine,beat};", C);
const P = C.P;

test("the level it is at: 50, 20, 10, 5 at first; none plugged in or without a battery", () => {
    assert.strictEqual(P.lowStep(64, false, true), 0);
    assert.strictEqual(P.lowStep(50, false, true), 50);
    assert.strictEqual(P.lowStep(21, false, true), 50);
    assert.strictEqual(P.lowStep(20, false, true), 20);
    assert.strictEqual(P.lowStep(11, false, true), 20);
    assert.strictEqual(P.lowStep(10, false, true), 10);
    assert.strictEqual(P.lowStep(6, false, true), 10);
    assert.strictEqual(P.lowStep(5, false, true), 5);
    assert.strictEqual(P.lowStep(1, false, true), 5);
    assert.strictEqual(P.lowStep(4, true, true), 0);
    assert.strictEqual(P.lowStep(4, false, false), 0);
});

test("the levels are picked in Settings; 5 % is always there", () => {
    const J = x => JSON.parse(JSON.stringify(x));
    assert.deepStrictEqual(J(P.levels(undefined)), [50, 20, 10, 5]);
    assert.deepStrictEqual(J(P.levels([5, 80, 33, "x", 20])), [80, 20, 5]);         // in order, only the known ones
    assert.deepStrictEqual(J(P.levels([])), [5]);
    assert.deepStrictEqual(J(P.toggled([50, 20, 10, 5], 50)), [20, 10, 5]);
    assert.deepStrictEqual(J(P.toggled([20, 5], 80)), [80, 20, 5]);
    assert.deepStrictEqual(J(P.toggled([20, 5], 5)), [20, 5]);
    assert.strictEqual(P.levelsLine([20, 80]), "80%, 20%, 5%");
    assert.deepStrictEqual(Array.from(P.LEVELS, P.levelWord), ["Still plenty", "Half", "Getting lower", "Low battery", "Low battery", "Last call: always on, and it stays until you plug in"]);
    assert.strictEqual(P.lowStep(18, false, true, [10, 5]), 0);
    assert.strictEqual(P.lowStep(45, false, true, [80, 10]), 80);
    assert.deepStrictEqual([80, 50, 30, 20, 10, 5, 0].map(P.isLow), [false, false, false, true, true, true, false]);
});

test("a mid level is news only when the battery came down to it; a low one always", () => {
    assert.strictEqual(P.speaks(0, 50, 100, 50), true);
    assert.strictEqual(P.speaks(0, 50, 51, 48), true);
    assert.strictEqual(P.speaks(0, 80, 100, 64), false);   // picked in Settings now, passed long ago
    assert.strictEqual(P.speaks(0, 50, 50, 49), false);        // the charger went out at 50, or below
    assert.strictEqual(P.speaks(0, 50, 48, 48), false);
    assert.strictEqual(P.speaks(50, 50, 100, 49), false);      // said already
    assert.strictEqual(P.speaks(0, 20, 18, 12), true);
    assert.strictEqual(P.speaks(20, 20, 100, 18), false);
});

test("each step warns once on the way down", () => {
    assert.strictEqual(P.shouldWarn(0, 20), true);
    assert.strictEqual(P.shouldWarn(20, 20), false);
    assert.strictEqual(P.shouldWarn(20, 10), true);
    assert.strictEqual(P.shouldWarn(10, 20), false);   // charging back up a little does not warn again
    assert.strictEqual(P.shouldWarn(10, 5), true);
    assert.strictEqual(P.shouldWarn(5, 0), false);
});

test("what the island says: one layout for the charger, full, unplugged and low", () => {
    assert.deepStrictEqual([3900, 3600, 300, 20, 0, undefined].map(P.timeText), ["1 h 5 min", "1 h", "5 min", "", "", ""]);
    const say = (kind, b) => { const m = P.message(kind, { pct: 47, plugged: false, full: false, step: 0, toFull: 0, toEmpty: 0, ...b }); return [m.title, m.sub, m.value, m.bolt, m.tone, m.mood]; };
    assert.deepStrictEqual(say("power", { plugged: true, toFull: 3900 }), ["Charging", "Full in 1 h 5 min", "47%", true, "charge", "excited"]);
    assert.deepStrictEqual(say("power", { plugged: true }), ["Charging", "Plugged in", "47%", true, "charge", "excited"]);     // the time is not known at once
    assert.deepStrictEqual(say("power", { plugged: true, full: true, pct: 100 }), ["Fully Charged", "You can unplug", "100%", true, "charge", "excited"]);
    assert.deepStrictEqual(say("power", { toEmpty: 5400 }), ["", "", "47%", false, "plain", "calm"]);      // the charger out: only the percentage
    assert.deepStrictEqual(say("low", { pct: 50, step: 50, toEmpty: 5400 }), ["Half Battery", "1 h 30 min left", "50%", false, "mid", "calm"]);
    assert.deepStrictEqual(say("low", { pct: 30, step: 30 }), ["30% Battery", "On battery", "30%", false, "mid", "calm"]);
    assert.deepStrictEqual(say("low", { pct: 20, step: 20 }), ["Low Battery", "Plug in soon", "20%", false, "low", "uneasy"]);
    assert.deepStrictEqual(say("low", { pct: 5, step: 5 }), ["Low Battery", "Plug in now", "5%", false, "low", "uneasy"]);
    assert.strictEqual(say("low", { pct: 5, plugged: true })[0], "Charging");      // the charger goes in while it warns
    assert.strictEqual(P.message("low", { pct: 20 }).level, 0.2);
    assert.strictEqual(P.message("low", { pct: 130 }).level, 1);
    assert.deepStrictEqual([20, 10, 5].map(P.lowLife), [4000, 6000, 0]);
    assert.ok(P.CHARGE_MS > 1900 && P.CHARGE_MS < 5000);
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
    assert.strictEqual(P.autoSaver(20, false, false, false), false);   // not at 20 % yet
    assert.strictEqual(P.autoSaver(0, false, false, false), false);
    assert.strictEqual(P.autoSaver(10, true, false, false), false);    // plugged in
    assert.strictEqual(P.autoSaver(10, false, true, false), false);    // already on
    assert.strictEqual(P.autoSaver(5, false, false, true), false);     // the owner chose
});

test("the charging movement at a moment: the shine crosses the level and rests, the bolt beats", () => {
    const near = (a, b) => assert.ok(Math.abs(a - b) < 1e-9, a + " is not " + b);
    near(P.shine(0), -0.3); near(P.shine(0.6), 0.5); near(P.shine(1.2), 1.3); near(P.shine(1.59), 1.3); near(P.shine(1.6), -0.3);
    near(P.beat(0), 1); near(P.beat(0.4), 1.2); near(P.beat(0.8), 1); near(P.beat(1.2), 1.2);
    let was = P.shine(0);
    for (let t = 0.05; t < 1.6; t += 0.05) { const now = P.shine(t); assert.ok(now >= was - 1e-9 && now - was < 0.12, "a jump at " + t); was = now; }
    for (let t = 0; t < 1.6; t += 0.05) { const b = P.beat(t); assert.ok(b >= 1 - 1e-9 && b <= 1.2 + 1e-9, "beat " + b); }
});
