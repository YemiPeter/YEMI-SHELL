// Settings → Dynamic Island, "Island designs" (qi/yemi/settingspages/islanddesigns.js; owner, 2026-12-27).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.join(__dirname, "../..");
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const box = {};
vm.runInNewContext(read("qi/yemi/settingspages/islanddesigns.js").replace(".pragma library", "") + "\nthis.D={ROWS,current,label,columns};", box);
const D = box.D;
const flags = read("singletons/Flags.qml");
const listIn = (file, name) => JSON.parse(new RegExp("var " + name + " = (\\[[^\\]]*\\])").exec(read(file))[1]);
const REST = "qi/yemi/notchrest/notchrest.js";
const OWN = { clock: "LOOKS", music: "MUSIC", timer: "TIMERS", stopwatch: "STOPWATCHES", pomodoro: "POMODOROS", meeting: "MEETINGS", charge: "CHARGES", low: "CHARGES",
              hot: "HOTS", record: "RECORDS", miccam: "MICCAMS", progress: "PROGRESSES", waiting: "WAITINGS", dnd: "DNDS", awake: "AWAKES" };

test("every line offers exactly the designs the island has", () => {
    for (const r of D.ROWS) {
        const own = r.kind === "notif" ? listIn("qi/yemi/notchnotifpop/notifpop.js", "LOOKS") : listIn(REST, OWN[r.kind]);
        assert.deepStrictEqual(Array.from(r.designs, d => d[0]).sort(), own.sort(), r.kind);
    }
});

test("no closed-island design setting is left out", () => {
    const all = [...flags.matchAll(/property string (islandRest\w+|islandNotifPop): /g)].map(m => m[1]).sort();
    assert.deepStrictEqual(Array.from(D.ROWS, r => r.flag).sort(), all);
});

test("the first design is the setting's default", () => {
    for (const r of D.ROWS) assert.strictEqual(new RegExp("property string " + r.flag + ': "(\\w+)"').exec(flags)[1], r.designs[0][0], r.flag);
});

test("off, a saved design and an unknown one", () => {
    const by = k => D.ROWS.find(r => r.kind === k);
    assert.strictEqual(D.current(by("music"), "off"), "off");
    assert.strictEqual(D.current(by("music"), "glow"), "glow");
    assert.strictEqual(D.current(by("music"), "nope"), "clock");
    assert.strictEqual(D.current(by("notif"), "off"), "drop");
    assert.strictEqual(D.label(by("notif"), "glance"), "One line");
    assert.strictEqual(D.label(by("music"), "off"), "Off");
});

test("tiles to a line: a wide card, and the real page (434 inside)", () => {
    assert.deepStrictEqual([3, 4, 5].map(n => D.columns(n, 664)), [3, 4, 3]);
    assert.deepStrictEqual([3, 4, 5].map(n => D.columns(n, 434)), [3, 2, 3]);
    assert.strictEqual(D.columns(4, 100), 1);
});
