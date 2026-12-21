// YEMI-Shell: what the resting island shows and how its eyes move ("idle life").
// Shared by rosa's island (qi/rosa/overlays/IslandWindow.qml, patched by tools/qi-yemi.py) and
// the island style (modules/island). Pure functions: tests/js/idle-life.test.js.
.pragma library

var DEFAULTS = {
    face: "datetime",     // "datetime": time and date side by side; "mix": clock with eye peeks; "clock"; "eyes"
    dateEveryMin: 5,      // the clock rolls over to the date every N minutes (0 = never)
    dateForSec: 8,
    glance: true,         // weather, battery... one after another
    glanceEverySec: 45,
    glanceForSec: 4,
    glanceAtSec: 20,      // where in each glance cycle they start (keeps them off the date)
    eyesEverySec: 90,
    eyesForSec: 12,
    eyesAtSec: 60,
    chargeForSec: 6,
    workspaceForMs: 900   // a workspace switch rolls the number in for this long (like the first island)
};

function opt(o, k) { return o && o[k] !== undefined ? o[k] : DEFAULTS[k]; }

// Which scene the resting island shows at `now` (ms). s: { now, o (options), glances: [{key,text}],
// timer: {running, leftSec, total}, chargingSince (ms, 0 = not charging) }.
// s.workspaceAt: when the workspace last changed (ms, 0 = never).
// Order: workspace switch, timer, just plugged in, date, glance, eye peek, the base face.
function scene(s) {
    var now = s.now, o = s.o || {};
    if (s.workspaceAt > 0 && now - s.workspaceAt < opt(o, "workspaceForMs")) return { name: "workspace" };
    if (s.timer && s.timer.running) return { name: "timer" };
    if (s.chargingSince > 0 && now - s.chargingSince < opt(o, "chargeForSec") * 1000) return { name: "charge" };
    var every = opt(o, "face") === "datetime" ? 0 : opt(o, "dateEveryMin");  // the date is already shown
    if (every > 0 && (now % (every * 60000)) < opt(o, "dateForSec") * 1000) return { name: "date" };
    var g = (s.glances || []).filter(function (x) { return x && x.text; });
    if (opt(o, "glance") && g.length) {
        var cyc = opt(o, "glanceEverySec") * 1000, at = opt(o, "glanceAtSec") * 1000, each = opt(o, "glanceForSec") * 1000;
        var t = (now % cyc) - at;
        if (t >= 0 && t < g.length * each) return { name: "glance", glance: g[Math.floor(t / each)] };
    }
    var face = opt(o, "face");
    if (face === "eyes") return { name: "eyes" };
    if (face === "mix") {
        var ec = opt(o, "eyesEverySec") * 1000, ea = opt(o, "eyesAtSec") * 1000;
        var e = (now % ec) - ea;
        if (e >= 0 && e < opt(o, "eyesForSec") * 1000) return { name: "eyes" };
    }
    return { name: "clock" };
}

// The clock text, or the date: "14:05" (or "2:05 PM" with h12), "Mon 21 Dec".
var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
function pad(n) { return (n < 10 ? "0" : "") + n; }
function clockText(d, showDate, h12) {
    if (showDate) return DAYS[d.getDay()] + " " + d.getDate() + " " + MONTHS[d.getMonth()];
    if (h12) {
        var h = d.getHours() % 12;
        return (h === 0 ? 12 : h) + ":" + pad(d.getMinutes()) + (d.getHours() < 12 ? " AM" : " PM");
    }
    return pad(d.getHours()) + ":" + pad(d.getMinutes());
}

// A timer as "4:05" or "1:02:03", and how far it has run (0..1).
function timerText(leftSec) {
    var s = Math.max(0, Math.ceil(leftSec)), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
    return h > 0 ? h + ":" + pad(m) + ":" + pad(r) : m + ":" + pad(r);
}
function timerDone(leftSec, total) {
    if (!(total > 0)) return 0;
    return Math.max(0, Math.min(1, 1 - leftSec / total));
}

// ---- eyes: natural, playful. Random numbers come in as arguments so this stays testable.

// Where the eyes look next: a quick glance (saccade) to a point in [-1,1] x [-1,1], held for a while.
// Mostly small moves around the middle, sometimes a big look to a side, now and then back to centre.
function nextLook(r1, r2, r3) {
    if (r3 < 0.25) return { x: 0, y: 0, holdMs: 900 + Math.round(r1 * 1400) };
    var far = r3 > 0.8;
    var x = (r1 * 2 - 1) * (far ? 1 : 0.55);
    var y = (r2 * 2 - 1) * (far ? 0.7 : 0.35);
    return { x: round2(x), y: round2(y), holdMs: (far ? 600 : 700) + Math.round(r2 * 1800) };
}

// Follow the cursor when it is close: dx, dy in pixels from the island centre. Null when too far.
function followCursor(dx, dy, reach) {
    var d = Math.sqrt(dx * dx + dy * dy);
    if (!(reach > 0) || d > reach) return null;
    var k = Math.min(1, d / (reach * 0.6));
    var n = d > 0 ? 1 / d : 0;
    return { x: round2(dx * n * k), y: round2(dy * n * k * 0.7) };
}

// Time until the next blink, and whether it is a double blink (people do that now and then).
function nextBlink(r1, r2) {
    return { inMs: 1800 + Math.round(r1 * 4200), double: r2 < 0.2 };
}

// The eyes' mood. Long idle makes them sleepy; otherwise now and then happy (^ ^) or curious (one
// eye bigger, head tilt). "surprised" is set by the island for a moment when something arrives.
function nextMood(r, idleMs) {
    if (idleMs > 5 * 60000) return "sleepy";
    if (r < 0.12) return "happy";
    if (r < 0.22) return "curious";
    return "normal";
}

function round2(v) { return Math.round(v * 100) / 100; }
