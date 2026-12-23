.pragma library
// Repeating events of the island's own (owner, 2026-12-23): an event in modules/pill/Singletons/Events.qml
// may carry `repeat` ("daily", "weekly", "monthly"; "" or none = once). expand() turns those into one
// entry per date inside a window, each with the event's id (so edit and delete act on the whole series)
// and `seriesDate` (its first day). Used by the island (NotchHome) and the reminder service, so both see
// the same dates. Synced calendars repeat on their own (scripts/calendar-sync.py). Tests:
// tests/js/repeats.test.js.

var REPEATS = ["", "daily", "weekly", "monthly"];

function repeatLabel(r) {
    return ({ daily: "Daily", weekly: "Weekly", monthly: "Monthly" })[r] || "Never";
}

function pad2(n) { return (n < 10 ? "0" : "") + n; }
function iso(d) { return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate()); }
function parse(s) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(s || ""));
    return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null;
}

// The dates the island looks at: two months back, about six months ahead (like the calendar reader).
function windowAround(today) {
    var a = new Date(today.getFullYear(), today.getMonth(), today.getDate() - 62);
    var b = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 190);
    return { from: iso(a), to: iso(b) };
}

function expand(events, fromIso, toIso) {
    var out = [];
    var list = events || [];
    for (var i = 0; i < list.length; i++) {
        var e = list[i];
        if (!e) continue;
        var r = e.repeat;
        var start = parse(e.date);
        if ((r !== "daily" && r !== "weekly" && r !== "monthly") || !start) { out.push(e); continue; }
        for (var n = 0; n < 800; n++) {
            var d;
            if (r === "daily") d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + n);
            else if (r === "weekly") d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + 7 * n);
            else {
                d = new Date(start.getFullYear(), start.getMonth() + n, start.getDate());
                if (d.getDate() !== start.getDate()) continue;   // no such day this month (31st, 30th, 29 Feb)
            }
            var s = iso(d);
            if (s > toIso) break;
            if (s < fromIso) continue;
            var c = {};
            for (var k in e) c[k] = e[k];
            c.date = s;
            c.endDate = "";
            c.seriesDate = e.date;
            out.push(c);
        }
    }
    return out;
}
