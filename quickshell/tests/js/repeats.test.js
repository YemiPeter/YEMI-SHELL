// Repeating events of the island's own (owner, 2026-12-23): services/repeats.js
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../services/repeats.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.P={expand,REPEATS,repeatLabel,windowAround};", C);
const P = C.P;
const dates = list => JSON.stringify(list.map(e => e.date));

test("a one-off event passes through untouched", () => {
    const e = { id: 1, date: "2026-12-28", text: "Dentist" };
    const out = P.expand([e], "2026-12-01", "2027-01-31");
    assert.strictEqual(out.length, 1);
    assert.strictEqual(out[0], e);
    assert.strictEqual(P.expand([e], "2027-01-01", "2027-01-31").length, 1, "outside the window: still passed (old behaviour)");
});

test("daily, weekly and monthly repeat inside the window, from their first day", () => {
    const d = P.expand([{ id: 2, date: "2026-12-30", repeat: "daily", text: "Run" }], "2026-12-29", "2027-01-02");
    assert.strictEqual(dates(d), JSON.stringify(["2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02"]));
    const w = P.expand([{ id: 3, date: "2026-12-02", repeat: "weekly", text: "Gym" }], "2026-12-10", "2026-12-31");
    assert.strictEqual(dates(w), JSON.stringify(["2026-12-16", "2026-12-23", "2026-12-30"]));
    const m = P.expand([{ id: 4, date: "2026-10-31", repeat: "monthly", text: "Rent" }], "2026-10-01", "2027-03-31");
    assert.strictEqual(dates(m), JSON.stringify(["2026-10-31", "2026-12-31", "2027-01-31", "2027-03-31"]), "months without a 31st are skipped");
});

test("instances keep the event's id (edit and delete act on the series) and its fields", () => {
    const d = P.expand([{ id: 5, date: "2026-12-01", repeat: "weekly", time: "09:00", remind: 15, text: "Standup" }], "2026-12-08", "2026-12-08");
    assert.strictEqual(d.length, 1);
    assert.strictEqual(d[0].id, 5);
    assert.strictEqual(d[0].time, "09:00");
    assert.strictEqual(d[0].remind, 15);
    assert.strictEqual(d[0].seriesDate, "2026-12-01");
    assert.strictEqual(d[0].endDate, "");
});

test("bad input never throws", () => {
    assert.strictEqual(P.expand(undefined, "2026-12-01", "2026-12-31").length, 0);
    assert.strictEqual(P.expand([null, { id: 6, repeat: "weekly" }], "2026-12-01", "2026-12-31").length, 1);
});

test("labels, choices and the window around today", () => {
    assert.strictEqual(JSON.stringify(P.REPEATS), JSON.stringify(["", "daily", "weekly", "monthly"]));
    assert.strictEqual(P.repeatLabel(""), "Never");
    assert.strictEqual(P.repeatLabel("weekly"), "Weekly");
    const w = P.windowAround(new Date(2026, 11, 23));
    assert.strictEqual(w.from, "2026-10-22");
    assert.strictEqual(w.to, "2027-07-01");
});
