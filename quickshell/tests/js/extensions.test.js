// The island's Extensions page (qi/yemi/extensions/extensions.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/extensions/extensions.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.X={CATALOG,ORDER,ICON,CELL,CELL_H,VISIBLE,MARGIN,HEAD_H,TOOL_H,GAP,size,item,isTool,normalize,clock,stopwatch,TIMER_PRESETS,WARMTH,nearestWarmth,calcInput,calcAnswer,pomodoroLine,noteLine,toolHeight,shown,POMODORO,stepValue,progress,phaseName,timerMinutes,minutesLabel,addLap,fileTitle};", C);
const X = C.X;
const J = v => JSON.parse(JSON.stringify(v));

test("the owner's list: 1 to 17 without Screenshot, Wallpaper and Widgets", () => {
    assert.strictEqual(X.ORDER.length, 26);   // the owner's 14 (less Text grab) + Alarm, Sound, Display, Volume, Wi-Fi, Bluetooth, Power, Weather, Camera, Live, Stats, AI, Storage
    for (const gone of ["screenshot", "wallpaper", "widgets"]) assert.ok(!X.CATALOG[gone], gone);
    for (const k of X.ORDER) {
        const it = X.CATALOG[k];
        assert.ok(it && it.title && it.icon && it.tint.length === 2, k);
        assert.ok(["tool", "page", "view", "action"].includes(it.kind), k);
    }
    assert.strictEqual(X.CATALOG.clipboard.page, 7);
    assert.strictEqual(X.CATALOG.sound.page, 10);       // Sound sources
    // pages with no tab or Home card (2026-12-26)
    assert.strictEqual(X.CATALOG.stats.kind, "view");   // Home's stats view
    assert.strictEqual(X.CATALOG.stats.view, "stats");
    assert.deepStrictEqual(["weather", "camera", "live", "ai", "storage"].map(k => X.CATALOG[k].page), [1, 5, 11, 9, 14]);
    // every icon has a picture in ShelfIcon (an unknown name draws a blank document)
    const icon = fs.readFileSync(path.join(__dirname, "../../qi/island-shelf/ShelfIcon.qml"), "utf8");
    const pictures = JSON.parse(icon.match(/generated:\((\{.*?\})\)/)[1]);
    for (const k of X.ORDER) assert.ok(pictures[X.CATALOG[k].icon], k + " icon " + X.CATALOG[k].icon);
    assert.deepStrictEqual(J(Object.keys(X.CATALOG).sort()), J(X.ORDER.slice().sort()));
});

test("size: the row alone, or a tool on its own with its header", () => {
    const rest = X.size("", 1), open = X.size("timer", 1);
    assert.strictEqual(rest.width, X.VISIBLE * X.CELL + X.MARGIN);
    assert.strictEqual(rest.height, X.CELL_H + X.MARGIN);
    assert.strictEqual(open.height, X.HEAD_H + X.GAP + X.toolHeight("timer") + X.MARGIN);
    assert.strictEqual(X.toolHeight("notes"), X.TOOL_H);                         // a small tool: the usual card
    assert.ok(X.toolHeight("pomodoro") > X.toolHeight("timer") && X.toolHeight("timer") > X.TOOL_H);   // room to set lengths
    assert.strictEqual(open.width, rest.width);
    assert.strictEqual(X.size("clipboard", 1).height, rest.height);  // a page, not a tool
    assert.strictEqual(X.size("nope", 1).height, rest.height);
    assert.strictEqual(X.size("", 1.5).width, Math.round(rest.width * 1.5));
    assert.strictEqual(X.size("", 0).width, rest.width);
});

test("tools, pages and actions", () => {
    assert.strictEqual(X.isTool("record"), true);
    assert.strictEqual(X.isTool("clipboard"), false);
    assert.strictEqual(X.isTool("emoji"), false);
    assert.strictEqual(X.isTool(""), false);
    assert.strictEqual(X.item("zzz"), null);
});

test("a saved order: known keys once, new ones added at the end", () => {
    assert.deepStrictEqual(J(X.normalize(null)), J(X.ORDER));
    const n = X.normalize(["dnd", "record", "dnd", "screenshot"]);
    assert.deepStrictEqual(J(n.slice(0, 2)), ["dnd", "record"]);
    assert.strictEqual(n.length, 26);
    assert.strictEqual(new Set(n).size, 26);
    assert.deepStrictEqual(J(X.normalize({ length: 1, 0: "notes" }).slice(0, 1)), ["notes"]);  // a list from flags.json
});

test("clocks", () => {
    assert.strictEqual(X.clock(0), "0:00");
    assert.strictEqual(X.clock(65000), "1:05");
    assert.strictEqual(X.clock(25 * 60000), "25:00");
    assert.strictEqual(X.clock(3725000), "1:02:05");
    assert.strictEqual(X.clock(-5), "0:00");
    assert.strictEqual(X.stopwatch(65340), "1:05.3");
    assert.strictEqual(X.stopwatch(0), "0:00.0");
});

test("stay awake opens the full Stay awake page; night light words", () => {
    assert.strictEqual(X.isTool("awake"), false);
    assert.strictEqual(X.CATALOG.awake.kind, "page");
    assert.strictEqual(X.CATALOG.awake.page, 12);
    assert.strictEqual(X.nearestWarmth(2600), 0);
    assert.strictEqual(X.nearestWarmth(3400), 1);
    assert.strictEqual(X.nearestWarmth(6500), 2);
});

test("calculator: what goes to qalc, and its answer", () => {
    assert.strictEqual(X.calcInput("  2+2 \n"), "2+2");
    assert.strictEqual(X.calcInput(""), "");
    assert.strictEqual(X.calcInput("1".repeat(201)), "");
    assert.strictEqual(X.calcAnswer("2 + 2 = 4\n"), "4");
    assert.strictEqual(X.calcAnswer("12% × 340 = 40.8"), "40.8");
    assert.strictEqual(X.calcAnswer("sqrt(2) ≈ 1.4142136"), "1.4142136");
    assert.strictEqual(X.calcAnswer("error: oops"), "error: oops");
});

test("pomodoro and notes lines", () => {
    assert.strictEqual(X.pomodoroLine("work", 2, true), "Focus · 2 done");
    assert.strictEqual(X.pomodoroLine("break", 0, false), "Break · 0 done · paused");
    assert.strictEqual(X.pomodoroLine("longBreak", 4, true), "Long break · 4 done");
    assert.strictEqual(X.noteLine("Buy milk\nand eggs"), "Buy milk");
    assert.strictEqual(X.noteLine("x".repeat(80)).length, 60);
});

test("Pomodoro lengths step within their limits", () => {
    assert.strictEqual(X.stepValue(25, X.POMODORO.focus, 1), 30);
    assert.strictEqual(X.stepValue(90, X.POMODORO.focus, 1), 90);       // no more than 90 min
    assert.strictEqual(X.stepValue(5, X.POMODORO.focus, -1), 5);
    assert.strictEqual(X.stepValue(1, X.POMODORO.brk, -1), 1);
    assert.strictEqual(X.stepValue(4, X.POMODORO.rounds, 1), 5);
    assert.strictEqual(X.stepValue(8, X.POMODORO.rounds, 1), 8);
    assert.strictEqual(X.progress(15 * 60000, 25 * 60), 0.4);
    assert.strictEqual(X.progress(1, 0), 0);
    assert.strictEqual(X.phaseName("longBreak"), "Long break");
    assert.strictEqual(X.phaseName("work"), "Focus");
});

test("Timer minutes, laps and recording names", () => {
    assert.strictEqual(X.timerMinutes(10, 1), 11);
    assert.strictEqual(X.timerMinutes(1, -1), 1);
    assert.strictEqual(X.timerMinutes(600, 1), 600);
    assert.strictEqual(X.timerMinutes(undefined, 0), 10);
    assert.strictEqual(X.minutesLabel(45), "45 min");
    assert.strictEqual(X.minutesLabel(60), "1 h");
    assert.strictEqual(X.minutesLabel(75), "1 h 15 min");
    const laps = X.addLap(X.addLap([], 1000), 3500);
    assert.deepStrictEqual(J(laps), [{ n: 2, at: 3500, split: 2500 }, { n: 1, at: 1000, split: 1000 }]);
    assert.strictEqual(X.fileTitle("/home/y/Videos/Screen recording 2026-12-26 10-01-02.mp4"), "Screen recording 2026-12-26 10-01-02");
});

test("the Wi-Fi and Bluetooth cards: views of page 13", () => {
    assert.deepStrictEqual(J([X.CATALOG.wifi.page, X.CATALOG.wifi.view, X.CATALOG.bluetooth.page, X.CATALOG.bluetooth.view]), [13, "wifi", 13, "bluetooth"]);
    assert.ok(X.ORDER.indexOf("wifi") > X.ORDER.indexOf("volume") && X.ORDER.indexOf("bluetooth") === X.ORDER.indexOf("wifi") + 1);
});

test("the Display and Volume cards: views of page 13, shown unless their setting is turned off", () => {
    assert.deepStrictEqual(J([X.CATALOG.display.page, X.CATALOG.display.view, X.CATALOG.volume.view]), [13, "display", "volume"]);
    assert.strictEqual(X.shown(X.ORDER, { islandDisplayCard: true, islandVolumeCard: true }).length, 26);
    const off = X.shown(X.ORDER, { islandDisplayCard: false, islandVolumeCard: true });
    assert.ok(!off.includes("display") && off.includes("volume") && off.length === 25);
    assert.strictEqual(X.shown(X.ORDER, {}).length, 26);
    assert.ok(!X.shown(X.ORDER, { islandPowerCard: false }).includes("power"));
    assert.strictEqual(X.CATALOG.power.view, "power");
});
