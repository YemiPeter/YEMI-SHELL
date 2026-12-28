.pragma library
// YEMI-Shell: the island's alarms (owner, 2026-12-28: "add an alarm"): when one rings, when it rings next, and its
// words. The list itself is services/AlarmState.qml ({ id, hour, minute, repeatDays: [0 = Sunday ...], enabled }).
// Tests: tests/js/alarms.test.js.

var LATE = 10 * 60000;        // an alarm missed while the laptop slept still rings when it wakes, up to this late
var RING_FOR = 10 * 60000;    // it rings until stopped or snoozed, at most this long
var STEP = 5;                 // minutes, on the keys; the wheel moves one
var WEEK = [1, 2, 3, 4, 5, 6, 0];
var LETTERS = ["S", "M", "T", "W", "T", "F", "S"];
var SHORT = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
var LONG = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

function pad(n) { return n < 10 ? "0" + n : "" + n; }
function timeText(h, m) { return pad(h) + ":" + pad(m); }
function wrap(v, by, size) { return ((v + by) % size + size) % size; }
function days(a) { var d = a && a.repeatDays, out = []; for (var i = 0; d && i < d.length; i++) out.push(+d[i]); return out; }
function toggleDay(list, day) { return list.indexOf(day) >= 0 ? list.filter(function (d) { return d !== day; }) : list.concat([day]); }

function at(base, plus, a) { var d = new Date(base); d.setDate(d.getDate() + plus); d.setHours(a.hour, a.minute, 0, 0); return d; }

// The alarms whose time came after `from` and by `to` (ms), never more than LATE ago.
function due(list, from, to) {
    var start = Math.max(from, to - LATE);
    return (list || []).filter(function (a) {
        if (!a || !a.enabled) return false;
        var rep = days(a);
        return [-1, 0].some(function (plus) {     // yesterday too: just after midnight
            var d = at(to, plus, a), t = d.getTime();
            return t > start && t <= to && (rep.length === 0 || rep.indexOf(d.getDay()) >= 0);
        });
    });
}

// When it rings next (ms), 0 when it is off.
function nextAt(a, now) {
    if (!a || a.enabled === false) return 0;
    var rep = days(a);
    for (var i = 0; i <= 7; i++) {
        var d = at(now, i, a);
        if (d.getTime() > now && (rep.length === 0 || rep.indexOf(d.getDay()) >= 0)) return d.getTime();
    }
    return 0;
}

function lengthText(ms) {
    var m = Math.max(1, Math.ceil(ms / 60000)), h = Math.floor(m / 60);
    if (h >= 24) return Math.round(h / 24) + (Math.round(h / 24) === 1 ? " day" : " days");
    return h > 0 ? h + " h" + (m % 60 ? " " + m % 60 + " min" : "") : m + " min";
}

// "Rings tomorrow, in 7 h 30 min"
function nextText(a, now) {
    var t = nextAt(a, now);
    if (!t) return "Off";
    var a0 = new Date(now), b0 = new Date(t);
    a0.setHours(0, 0, 0, 0); b0.setHours(0, 0, 0, 0);
    var gap = Math.round((b0 - a0) / 86400000);
    return "Rings " + (gap === 0 ? "today" : gap === 1 ? "tomorrow" : LONG[b0.getDay()]) + ", in " + lengthText(t - now);
}

function daysText(a) {
    if (a && a.snoozed) return "Snoozed";
    var d = days(a);
    if (d.length === 0) return "Once";
    if (d.length === 7) return "Every day";
    var on = WEEK.filter(function (x) { return d.indexOf(x) >= 0; }), key = on.join("");
    if (key === "12345") return "Weekdays";
    if (key === "60") return "Weekends";
    return on.map(function (x) { return SHORT[x]; }).join(" ");
}

function sorted(list) {
    return (list || []).slice().sort(function (a, b) { return a.hour * 60 + a.minute - b.hour * 60 - b.minute; });
}
