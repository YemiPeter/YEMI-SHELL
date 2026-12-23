// C3: calendar reminders (owner, 2026-12-23): services/reminders.js
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../services/reminders.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.R={startMs,due,keyOf,bodyFor,prune,GRACE_MS,SNOOZE_MS,snooze,takeSnoozed,readState,nextMeeting,MEET_BEFORE_MS,MEET_AFTER_MS};", C);
const R = C.R;
const at = (y, mo, d, h, mi) => new Date(y, mo - 1, d, h, mi).getTime();
const ev = (o) => Object.assign({ id: 1, date: "2026-12-28", time: "14:00", endTime: "", text: "Dentist", remind: 15 }, o);

test("startMs: local time; all day starts at midnight", () => {
    assert.strictEqual(R.startMs(ev()), at(2026, 12, 28, 14, 0));
    assert.strictEqual(R.startMs(ev({ time: "" })), at(2026, 12, 28, 0, 0));
    assert.ok(isNaN(R.startMs(ev({ date: "nope" }))));
});

test("a reminder is due from its time for a few minutes, once", () => {
    const e = ev();
    assert.strictEqual(R.due([e], at(2026, 12, 28, 13, 44), {}).length, 0, "a minute early");
    const d = R.due([e], at(2026, 12, 28, 13, 45), {});
    assert.strictEqual(d.length, 1);
    assert.strictEqual(d[0].title, "Dentist");
    assert.strictEqual(d[0].body, "In 15 min · 2:00 PM");
    const fired = {}; fired[d[0].key] = d[0].dueMs;
    assert.strictEqual(R.due([e], at(2026, 12, 28, 13, 46), fired).length, 0, "not twice");
    assert.strictEqual(R.due([e], at(2026, 12, 28, 13, 45) + R.GRACE_MS + 60000, {}).length, 0, "too late (shell was off)");
    assert.strictEqual(R.due([e], at(2026, 12, 28, 13, 45) + R.GRACE_MS - 60000, {}).length, 1, "late, but still useful");
});

test("no reminder, bad events and the link are handled", () => {
    const now = at(2026, 12, 28, 14, 0);
    assert.strictEqual(R.due([ev({ remind: -1 }), ev({ remind: undefined }), null, ev({ date: "" })], now, {}).length, 0);
    const d = R.due([ev({ remind: 0, text: "Standup https://meet.google.com/abc" })], now, {});
    assert.strictEqual(d[0].title, "Standup");
    assert.strictEqual(d[0].body, "Now · 2:00 PM");
});

test("all-day and long reminders read well", () => {
    const day = R.due([ev({ time: "", remind: 900 })], at(2026, 12, 27, 9, 0), {});
    assert.strictEqual(day.length, 1);
    assert.strictEqual(day[0].body, "Tomorrow · all day");
    const hour = R.due([ev({ remind: 90 })], at(2026, 12, 28, 12, 30), {});
    assert.strictEqual(hour[0].body, "In 1 h 30 min · 2:00 PM");
});

test("each event instance has its own key; a changed time or reminder fires again", () => {
    assert.notStrictEqual(R.keyOf(ev()), R.keyOf(ev({ date: "2026-12-29" })));
    assert.notStrictEqual(R.keyOf(ev()), R.keyOf(ev({ time: "15:00" })));
    assert.notStrictEqual(R.keyOf(ev()), R.keyOf(ev({ remind: 30 })));
});

test("prune drops what fired more than two days ago", () => {
    const now = at(2026, 12, 28, 12, 0);
    const p = R.prune({ old: now - 3 * 86400000, recent: now - 3600000 }, now);
    assert.strictEqual(JSON.stringify(Object.keys(p)), JSON.stringify(["recent"]));
});

// ---- Snooze (owner, 2026-12-23) ---------------------------------------------------------------------
test("a due reminder carries its event, so it can be snoozed", () => {
    const d = R.due([ev()], at(2026, 12, 28, 13, 45), {});
    assert.strictEqual(d[0].event.text, "Dentist");
    assert.strictEqual(d[0].event.time, "14:00");
});

test("snooze brings it back 5 minutes later with a fresh time line, then it is gone", () => {
    const now = at(2026, 12, 28, 13, 45);
    const r = R.due([ev()], now, {})[0];
    const list = R.snooze([], r, now);
    assert.strictEqual(list.length, 1);
    assert.strictEqual(list[0].atMs, now + R.SNOOZE_MS);
    let t = R.takeSnoozed(list, now + R.SNOOZE_MS - 1000);
    assert.strictEqual(t.due.length, 0);
    assert.strictEqual(t.rest.length, 1);
    t = R.takeSnoozed(list, now + R.SNOOZE_MS);
    assert.strictEqual(t.due.length, 1);
    assert.strictEqual(t.rest.length, 0);
    assert.strictEqual(t.due[0].title, "Dentist");
    assert.strictEqual(t.due[0].body, "In 10 min · 2:00 PM");
    const late = R.takeSnoozed(R.snooze([], r, at(2026, 12, 28, 13, 58)), at(2026, 12, 28, 14, 3));
    assert.strictEqual(late.due[0].body, "Now · 2:00 PM");
});

test("snoozing again keeps one entry per reminder", () => {
    const now = at(2026, 12, 28, 13, 45);
    const r = R.due([ev()], now, {})[0];
    const twice = R.snooze(R.snooze([], r, now), r, now + R.SNOOZE_MS);
    assert.strictEqual(twice.length, 1);
    assert.strictEqual(twice[0].atMs, now + 2 * R.SNOOZE_MS);
});

test("readState reads the saved file, old (fired only) or new", () => {
    const old = R.readState('{"a|b":5}');
    assert.strictEqual(old.fired["a|b"], 5);
    assert.strictEqual(old.snoozed.length, 0);
    const n = R.readState('{"fired":{"x":1},"snoozed":[{"key":"k","atMs":9,"event":{"text":"T"}}]}');
    assert.strictEqual(n.fired.x, 1);
    assert.strictEqual(n.snoozed[0].key, "k");
    const bad = R.readState("not json");
    assert.strictEqual(JSON.stringify(bad), JSON.stringify({ fired: {}, snoozed: [] }));
});

// ---- Meeting heads-up on the resting island (owner, 2026-12-23) -------------------------------------
const meet = (o) => ev(Object.assign({ id: 9, text: "Standup https://meet.google.com/abc-defg", remind: -1 }, o));

test("a meeting with a link shows from 5 min before to 10 min after its start", () => {
    assert.strictEqual(R.nextMeeting([meet()], at(2026, 12, 28, 13, 54)), null, "6 min early");
    const m = R.nextMeeting([meet()], at(2026, 12, 28, 13, 55));
    assert.strictEqual(m.title, "Standup");
    assert.strictEqual(m.link, "https://meet.google.com/abc-defg");
    assert.strictEqual(m.when, "in 5 min");
    assert.strictEqual(m.progress, 0);
    assert.strictEqual(R.nextMeeting([meet()], at(2026, 12, 28, 13, 59)).when, "in 1 min");
    const now = R.nextMeeting([meet()], at(2026, 12, 28, 14, 0));
    assert.strictEqual(now.when, "now");
    assert.strictEqual(now.progress, 1);
    assert.strictEqual(R.nextMeeting([meet()], at(2026, 12, 28, 14, 7)).when, "started 7 min ago");
    assert.strictEqual(R.nextMeeting([meet()], at(2026, 12, 28, 14, 11)), null, "11 min late");
});

test("only events with a link, timed, and the soonest one", () => {
    const t = at(2026, 12, 28, 13, 58);
    assert.strictEqual(R.nextMeeting([ev({ text: "No link" })], t), null);
    assert.strictEqual(R.nextMeeting([meet({ time: "" })], t), null, "all day");
    const two = R.nextMeeting([meet({ id: 2, time: "14:02", text: "Later https://zoom.us/j/2" }), meet()], t);
    assert.strictEqual(two.title, "Standup");
    assert.ok(two.key.indexOf("9|") === 0);
    assert.strictEqual(R.nextMeeting(undefined, t), null);
});
