// The island's Extensions page (qi/yemi/extensions/extensions.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/extensions/extensions.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.X={CATALOG,ORDER,ICON,CELL,CELL_H,VISIBLE,MARGIN,HEAD_H,TOOL_H,GAP,size,item,isTool,normalize,clock,stopwatch,TIMER_PRESETS,WARMTH,nearestWarmth,calcInput,calcAnswer,pomodoroLine,noteLine};", C);
const X = C.X;
const J = v => JSON.parse(JSON.stringify(v));

test("the owner's list: 1 to 17 without Screenshot, Wallpaper and Widgets", () => {
    assert.strictEqual(X.ORDER.length, 21);   // the owner's 14 + Sound, Weather, Camera, Live, Stats, AI, Storage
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
    assert.strictEqual(open.height, X.HEAD_H + X.GAP + X.TOOL_H + X.MARGIN);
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
    assert.strictEqual(n.length, 21);
    assert.strictEqual(new Set(n).size, 21);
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
