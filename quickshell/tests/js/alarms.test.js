// The island's alarms (qi/yemi/alarm/alarms.js; owner, 2026-12-28).
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/alarm/alarms.js"), "utf8").replace(".pragma library", "");
const C = {}; vm.runInNewContext(src + "\nthis.X={LATE,due,nextAt,nextText,daysText,sorted,timeText,wrap,toggleDay};", C);
const X = C.X, J = v => JSON.parse(JSON.stringify(v));
const at = (d, h, m, s = 0) => new Date(2026, 11, d, h, m, s).getTime();      // 28 December 2026 is a Monday
const al = (hour, minute, repeatDays = [], enabled = true) => ({ hour, minute, repeatDays, enabled });

test("rings once, in the look that covers its time", () => {
    const a = al(7, 30);
    assert.strictEqual(X.due([a], at(28, 7, 29, 55), at(28, 7, 30)).length, 1);
    assert.strictEqual(X.due([a], at(28, 7, 30), at(28, 7, 30, 5)).length, 0);
    assert.strictEqual(X.due([a], at(28, 7, 29, 50), at(28, 7, 29, 55)).length, 0);
    assert.strictEqual(X.due([al(7, 30, [], false)], at(28, 7, 29), at(28, 7, 31)).length, 0);
    assert.strictEqual(X.due(null, 0, 1).length, 0);
});
test("missed while asleep: rings up to 10 minutes late, not later, and across midnight", () => {
    assert.strictEqual(X.due([al(7, 30)], at(28, 1, 0), at(28, 7, 39)).length, 1);
    assert.strictEqual(X.due([al(7, 30)], at(28, 1, 0), at(28, 7, 41)).length, 0);
    assert.strictEqual(X.due([al(23, 58, [1])], at(28, 23, 0), at(29, 0, 3)).length, 1);      // Monday's, seen on Tuesday
    assert.strictEqual(X.due([al(23, 58, [2])], at(28, 23, 0), at(29, 0, 3)).length, 0);
});
test("only on its days", () => {
    assert.strictEqual(X.due([al(7, 30, [1, 2])], at(28, 7, 29), at(28, 7, 30)).length, 1);
    assert.strictEqual(X.due([al(7, 30, [0, 6])], at(28, 7, 29), at(28, 7, 30)).length, 0);
});
test("when it rings next", () => {
    assert.strictEqual(X.nextText(al(7, 30), at(28, 0, 0)), "Rings today, in 7 h 30 min");
    assert.strictEqual(X.nextText(al(7, 30), at(28, 23, 30)), "Rings tomorrow, in 8 h");
    assert.strictEqual(X.nextText(al(7, 30), at(28, 7, 30)), "Rings tomorrow, in 1 day");
    assert.strictEqual(X.nextText(al(7, 30, [4]), at(28, 7, 0)), "Rings Thursday, in 3 days");
    assert.strictEqual(X.nextText(al(7, 30, [1]), at(28, 8, 0)), "Rings Monday, in 7 days");
    assert.strictEqual(X.nextText(al(7, 30, [], false), at(28, 8, 0)), "Off");
});
test("words, order and steps", () => {
    assert.deepStrictEqual([[], [0, 1, 2, 3, 4, 5, 6], [5, 4, 3, 2, 1], [0, 6], [3, 1]].map(d => X.daysText(al(1, 1, d))), ["Once", "Every day", "Weekdays", "Weekends", "Mon Wed"]);
    assert.strictEqual(X.daysText({ snoozed: true }), "Snoozed");
    assert.strictEqual(X.timeText(7, 5), "07:05");
    assert.deepStrictEqual(J(X.sorted([al(9, 0), al(7, 30)]).map(a => a.hour)), [7, 9]);
    assert.strictEqual(X.wrap(0, -5, 60), 55);
    assert.strictEqual(X.wrap(23, 1, 24), 0);
    assert.deepStrictEqual(J(X.toggleDay([1, 2], 1)), [2]);
    assert.deepStrictEqual(J(X.toggleDay([1], 3)), [1, 3]);
});
