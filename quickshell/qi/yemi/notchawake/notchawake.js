.pragma library
// YEMI-Shell: the island's Stay awake page (owner, 2026-12-25), in place of rosa's (page 12), on the shell's one
// keep-awake switch (qi/services/KeepAwake.qml, the bar's coffee cup too). Three looks, chosen by
// Flags.islandAwakeLook (a switch later): "ruler" (A, the default): the countdown, rosa's drag ruler and quick
// times; "dial" (B): a dial you turn, one turn is two hours; "cup" (C): a coffee cup that empties as the time
// runs out, with how long it stayed awake today. Plain logic here so Node can test it
// (tests/js/notchawake.test.js).

var LOOKS = ["ruler", "dial", "cup"];
function look(v) { return LOOKS.indexOf(v) >= 0 ? v : "ruler"; }

var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

var MIN = 1, MAX = 480;                       // minutes the switch takes (8 hours at most)
var PRESETS = [15, 30, 45, 60, 120, -1];      // -1: until turned off
var DIAL_TURN = 120;                          // minutes in one turn of the dial
var STEP = 5;                                 // the dial's - and + keys

function clamp(m) { return Math.max(MIN, Math.min(MAX, Math.round(Number(m) || 0))); }
function presetLabel(m) { return m < 0 ? "∞" : m < 60 ? m + "m" : (m / 60) + "h"; }
function presetWords(m) { return m < 0 ? "Always" : m < 60 ? m + " min" : (m / 60) + (m === 60 ? " hour" : " hours"); }

// h:mm:ss (the countdown); never negative.
function countdown(ms) {
    var s = Math.max(0, Math.ceil((ms || 0) / 1000));
    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
    return Math.floor(s / 3600) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60);
}
// "44 min left", "1 h 5 min left"
function left(ms) {
    var m = Math.max(0, Math.ceil((ms || 0) / 60000));
    return (m >= 60 ? Math.floor(m / 60) + " h" + (m % 60 ? " " + (m % 60) + " min" : "") : m + " min") + " left";
}
// "45 min", "2 h", "1 h 30 min": a length to pick
function length(m) {
    m = Math.max(0, Math.round(m || 0));
    return m >= 60 ? Math.floor(m / 60) + " h" + (m % 60 ? " " + (m % 60) + " min" : "") : m + " min";
}
// "until 18:52"
function until(endMs) {
    if (!(endMs > 0)) return "";
    var d = new Date(endMs);
    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
    return "until " + pad(d.getHours()) + ":" + pad(d.getMinutes());
}

// The ruler (rosa's): a drag of dx pixels moves the minutes by dx / pitch, the other way round (drag left = more).
function rulerDrag(startMinutes, dx, pitch) { return clamp(startMinutes - dx / Math.max(1, pitch)); }
// A tap on the ruler moves to the minute under it.
function rulerTap(minutes, x, width, pitch) { return clamp(minutes + (x - width / 2) / Math.max(1, pitch)); }

// The dial: an angle (degrees, 0 at the top, clockwise) as minutes, on a 5-minute grid; one turn is DIAL_TURN.
function dialMinutes(angle) {
    var a = ((angle % 360) + 360) % 360;
    var m = Math.round(a / 360 * DIAL_TURN / STEP) * STEP;
    return clamp(m === 0 ? DIAL_TURN : m);
}
// The angle of a point (x, y) around the dial's centre (cx, cy), 0 at the top, clockwise.
function angleAt(x, y, cx, cy) { return (Math.atan2(x - cx, cy - y) * 180 / Math.PI + 360) % 360; }
// How far round the dial's ring is (0..1) for minutes (past one turn it stays full).
function dialPart(m) { return Math.max(0, Math.min(1, (m || 0) / DIAL_TURN)); }

// The cup: how full (0..1): the time left of the time chosen; always full when on until turned off.
function cupFill(remainingMs, totalMs, on, indefinite) {
    if (!on) return 0;
    if (indefinite || !(totalMs > 0)) return 1;
    return Math.max(0.04, Math.min(1, remainingMs / totalMs));
}

// Today's time kept awake: "2 h 15 min", "40 min", "none yet"
function today(ms) {
    var m = Math.floor(Math.max(0, ms || 0) / 60000);
    if (m < 1) return "none yet";
    return length(m);
}
function sessionsLine(n) { return n === 1 ? "kept awake, in 1 session" : "kept awake, in " + (n || 0) + " sessions"; }
