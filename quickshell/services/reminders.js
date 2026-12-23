.pragma library
// C3 (owner, 2026-12-23): when calendar reminders are due. services/Reminders.qml checks every 20 s over
// the shell's own events and the synced ones (each with `remind`, minutes before the start, -1 none) and
// sends a notification for each one due. Tests: tests/js/reminders.test.js.

// A reminder found late (the shell was off or busy) still fires within this window, then is dropped.
var GRACE_MS = 10 * 60000;

function pad2(n) { return (n < 10 ? "0" : "") + n; }

function clock12(h, m) { return ((h % 12) || 12) + ":" + pad2(m) + " " + (h < 12 ? "AM" : "PM"); }

// The event's start in ms (local time); all day starts at midnight. NaN when unreadable.
function startMs(e) {
    var d = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String((e && e.date) || ""));
    if (!d) return NaN;
    var t = /^(\d{1,2}):(\d{2})$/.exec(String(e.time || ""));
    return new Date(+d[1], +d[2] - 1, +d[3], t ? +t[1] : 0, t ? +t[2] : 0).getTime();
}

function keyOf(e) {
    return [e.id, e.date, e.time || "", e.remind].join("|");
}

function title(text) {
    var t = String(text || "").replace(/https?:\/\/[^\s]+/g, "").replace(/\s+/g, " ").trim();
    return t || "Event";
}

// The notification's second line: "In 15 min · 2:00 PM", "Now · 2:00 PM", "Tomorrow · all day".
function bodyFor(e, nowMs) {
    var s = startMs(e);
    var t = /^(\d{1,2}):(\d{2})$/.exec(String(e.time || ""));
    if (!t) {
        var today = new Date(nowMs); today.setHours(0, 0, 0, 0);
        var days = Math.round((s - today.getTime()) / 86400000);
        return (days <= 0 ? "Today" : days === 1 ? "Tomorrow" : "In " + days + " days") + " · all day";
    }
    var when = clock12(+t[1], +t[2]);
    var mins = Math.round((s - nowMs) / 60000);
    if (mins <= 0) return "Now · " + when;
    if (mins < 60) return "In " + mins + " min · " + when;
    var h = Math.floor(mins / 60), m = mins % 60;
    return "In " + h + " h" + (m ? " " + m + " min" : "") + " · " + when;
}

// The reminders due at nowMs that have not fired yet: [{ key, dueMs, title, body }].
function due(events, nowMs, fired) {
    var out = [];
    var list = events || [];
    for (var i = 0; i < list.length; i++) {
        var e = list[i];
        if (!e || typeof e.remind !== "number" || e.remind < 0) continue;
        var s = startMs(e);
        if (isNaN(s)) continue;
        var d = s - e.remind * 60000;
        if (nowMs < d || nowMs - d > GRACE_MS) continue;
        var k = keyOf(e);
        if (fired && fired[k]) continue;
        out.push({ key: k, dueMs: d, title: title(e.text), body: bodyFor(e, nowMs),
                   event: { id: e.id, date: e.date, time: e.time || "", text: e.text || "", remind: e.remind } });
    }
    return out;
}

// Forget reminders that fired more than two days ago ({ key: dueMs }).
function prune(fired, nowMs) {
    var out = {};
    for (var k in fired) if (nowMs - fired[k] <= 2 * 86400000) out[k] = fired[k];
    return out;
}

// ---- Snooze (owner, 2026-12-23) --------------------------------------------------------------------
// A notification's "Snooze 5 min" puts the reminder in a list ([{ key, atMs, event }], kept in the same
// state file as what fired); it comes back when its time comes, with a fresh time line.
var SNOOZE_MS = 5 * 60000;

function snooze(list, reminder, nowMs) {
    var out = (list || []).filter(function (x) { return x.key !== reminder.key; });
    out.push({ key: reminder.key, atMs: nowMs + SNOOZE_MS, event: reminder.event });
    return out;
}

// { due: [{ key, title, body, event }], rest: [...still waiting] }
function takeSnoozed(list, nowMs) {
    var due = [], rest = [];
    var l = list || [];
    for (var i = 0; i < l.length; i++) {
        var x = l[i];
        if (!x || !x.event) continue;
        if (nowMs >= x.atMs) due.push({ key: x.key, title: title(x.event.text), body: bodyFor(x.event, nowMs), event: x.event });
        else rest.push(x);
    }
    return { due: due, rest: rest };
}

// The state file: { fired: { key: dueMs }, snoozed: [...] }; an older file held only the fired map.
function readState(text) {
    var j;
    try { j = JSON.parse(text); } catch (e) { return { fired: {}, snoozed: [] }; }
    if (!j || typeof j !== "object" || Array.isArray(j)) return { fired: {}, snoozed: [] };
    if (j.fired && typeof j.fired === "object") return { fired: j.fired, snoozed: Array.isArray(j.snoozed) ? j.snoozed : [] };
    return { fired: j, snoozed: [] };
}

// ---- Meeting heads-up on the resting island (owner, 2026-12-23) -------------------------------------
// The meeting (an event with a link: Meet, Zoom, Teams...) about to start or just started: from 5 min
// before to 10 min after its start, the soonest first. { key, title, link, startMs, when, progress }, with
// `when` "in 5 min" / "now" / "started 7 min ago" and `progress` 0..1 over the 5 minutes before.
var MEET_BEFORE_MS = 5 * 60000;
var MEET_AFTER_MS = 10 * 60000;

function nextMeeting(events, nowMs) {
    var best = null;
    var list = events || [];
    for (var i = 0; i < list.length; i++) {
        var e = list[i];
        if (!e || !/^(\d{1,2}):(\d{2})$/.test(String(e.time || ""))) continue;
        var m = /(https?:\/\/[^\s]+)/.exec(String(e.text || ""));
        if (!m) continue;
        var s = startMs(e);
        if (isNaN(s) || nowMs < s - MEET_BEFORE_MS || nowMs > s + MEET_AFTER_MS) continue;
        if (best && best.startMs <= s) continue;
        var mins = Math.round((s - nowMs) / 60000);
        best = { key: keyOf(e), title: title(e.text), link: m[1].replace(/[).,;]+$/, ""), startMs: s,
                 when: mins > 0 ? "in " + mins + " min" : mins === 0 ? "now" : "started " + (-mins) + " min ago",
                 progress: Math.max(0, Math.min(1, (nowMs - (s - MEET_BEFORE_MS)) / MEET_BEFORE_MS)) };
    }
    return best;
}
