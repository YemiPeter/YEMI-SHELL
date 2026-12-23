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
        out.push({ key: k, dueMs: d, title: title(e.text), body: bodyFor(e, nowMs) });
    }
    return out;
}

// Forget reminders that fired more than two days ago ({ key: dueMs }).
function prune(fired, nowMs) {
    var out = {};
    for (var k in fired) if (nowMs - fired[k] <= 2 * 86400000) out[k] = fired[k];
    return out;
}
