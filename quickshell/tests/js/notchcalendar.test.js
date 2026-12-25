// The Calendar's month card: its four looks (qi/yemi/notchhome/notchhome.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchhome/notchhome.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={CAL_LOOKS,CAL_LOOK_NAMES,normLook,nextLook,isoWeek,mondayRows,dayCounts,busyLevel,monthWeeks,openWeek,agendaDays};", C);
const N = C.N;
const J = v => JSON.parse(JSON.stringify(v));

test("four looks; the look button steps through them and wraps", () => {
    assert.deepStrictEqual(J(N.CAL_LOOKS), ["clean", "busy", "weeks", "agenda"]);
    assert.strictEqual(N.normLook("nope"), "clean");
    assert.strictEqual(N.normLook(undefined), "clean");
    assert.strictEqual(N.nextLook("clean"), "busy");
    assert.strictEqual(N.nextLook("agenda"), "clean");
    assert.strictEqual(N.nextLook("bogus"), "busy");
    N.CAL_LOOKS.forEach(l => assert.ok(N.CAL_LOOK_NAMES[l]));
});

test("ISO week numbers", () => {
    assert.strictEqual(N.isoWeek(2026, 11, 25), 52);
    assert.strictEqual(N.isoWeek(2026, 11, 28), 53);   // 2026 has 53 weeks
    assert.strictEqual(N.isoWeek(2027, 0, 1), 53);
    assert.strictEqual(N.isoWeek(2027, 0, 4), 1);
});

test("Monday-first month rows", () => {
    const r = N.mondayRows(2026, 11, "2026-12-25");
    assert.strictEqual(r.length, 6);
    // December 2026 starts on a Tuesday
    assert.strictEqual(r[0].days[0].iso, "2026-11-30");
    assert.strictEqual(r[0].days[1].iso, "2026-12-01");
    assert.strictEqual(r[0].days[0].inMonth, false);
    assert.strictEqual(r[0].week, 49);
    const today = r.flatMap(x => x.days).filter(d => d.isToday);
    assert.strictEqual(today.length, 1);
    assert.strictEqual(today[0].iso, "2026-12-25");
    assert.strictEqual(r[3].days[5].weekend, true);
    assert.strictEqual(r[3].days[4].weekend, false);
});

test("event counts per day and how busy a day looks", () => {
    const ev = [{ date: "2026-12-24", endDate: "2026-12-26" }, { date: "2026-12-25" }, { date: "2026-12-25" }, { text: "no date" }];
    const c = N.dayCounts(ev, ["2026-12-24", "2026-12-25", "2026-12-27"]);
    assert.deepStrictEqual(J(c), { "2026-12-24": 1, "2026-12-25": 3, "2026-12-27": 0 });
    assert.deepStrictEqual([0, 1, 2, 3, 9, -1].map(N.busyLevel), [0, 1, 2, 3, 3, 0]);
});

test("weeks of the month, which one is open", () => {
    const rows = N.mondayRows(2026, 11, "2026-12-25");
    const isos = rows.flatMap(x => x.days.map(d => d.iso));
    const counts = N.dayCounts([{ date: "2026-12-25" }, { date: "2026-12-31" }], isos);
    const w = N.monthWeeks(rows, counts);
    assert.strictEqual(w.length, 5);                     // the sixth row is all January
    assert.strictEqual(w[0].label, "Nov 30 – Dec 6");
    assert.strictEqual(w[4].label, "Dec 28 – Jan 3");
    assert.strictEqual(w[3].isThis, true);
    assert.strictEqual(w[3].count, 1);
    assert.strictEqual(N.openWeek(w, "", "2026-12-25"), 3);
    assert.strictEqual(N.openWeek(w, "2026-12-02", "2026-12-25"), 0);
    assert.strictEqual(N.openWeek(w, "", "2027-02-01"), 0);
});

test("the agenda: the next days with their events", () => {
    const a = N.agendaDays([{ date: "2026-12-26", text: "Boxing Day" }], "2026-12-25", "2026-12-25", 7);
    assert.strictEqual(a.length, 7);
    assert.strictEqual(a[0].dow, "FRI");
    assert.strictEqual(a[0].isToday, true);
    assert.strictEqual(a[1].items.length, 1);
    assert.strictEqual(a[1].items[0].title, "Boxing Day");
    assert.strictEqual(a[6].iso, "2026-12-31");
});
