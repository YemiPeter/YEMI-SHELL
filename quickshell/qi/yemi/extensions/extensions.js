.pragma library
// YEMI-Shell: the island's Extensions page (owner, 2026-12-25), in place of rosa's Command Center: a
// sliding row of big 3D app icons in the Droppy style (docs/island-reference/phase2/video-droppy-sheet.jpg),
// each opening a small tool on a lifted card, or doing one thing at once. The owner picked items 1 to 17
// of the suggested list without Screenshot, Wallpaper and Widgets; Text grab was taken out again
// (owner, 2026-12-26: "not ready ... not that important"). Plain logic here so Node can test it
// (tests/js/extensions.test.js).

// kind "tool": opens its small tool under the row; "page": opens an island page; "view": opens a view of a
// page (Stats inside Home); "action": does it now.
// tint: the icon's colour, lit from the top (top, bottom). icon: a name ShelfIcon has a picture for
// (island-shelf/ShelfIcon.qml `generated`; anything else draws a blank document).
var CATALOG = {
    record:    { title: "Screen record", icon: "video",     kind: "tool",   tint: ["#ff6b6b", "#c92a3a"] },
    color:     { title: "Colour picker", icon: "droplet",   kind: "tool",   tint: ["#f783ac", "#9c36b5"] },
    pomodoro:  { title: "Pomodoro",      icon: "target",    kind: "tool",   tint: ["#ff922b", "#d9480f"] },
    timer:     { title: "Timer",         icon: "clock",     kind: "tool",   tint: ["#ffd43b", "#e67700"] },
    alarm:     { title: "Alarm",         icon: "alarm",     kind: "tool",   tint: ["#ff8787", "#e03131"] },   // owner, 2026-12-28
    stopwatch: { title: "Stopwatch",     icon: "watch",     kind: "tool",   tint: ["#38d9a9", "#087f5b"] },
    awake:     { title: "Stay awake",    icon: "coffee",    kind: "page",   page: 12, tint: ["#c0a080", "#7c5a3c"] },   // the full Stay awake page (owner, 2026-12-25: one main card)
    calc:      { title: "Calculator",    icon: "calculator",   kind: "tool",   tint: ["#8a8d96", "#43464e"] },
    notes:     { title: "Notes",         icon: "edit-3",    kind: "tool",   tint: ["#ffe066", "#f08c00"] },
    clipboard: { title: "Clipboard",     icon: "clipboard", kind: "page",   page: 7, tint: ["#748ffc", "#3b5bdb"] },
    sound:     { title: "Sound",         icon: "volume-2",  kind: "page",   page: 10, tint: ["#63e6be", "#0c8599"] },   // Sound sources (2026-12-25)
    // the Display and Volume cards (rosa's page 13; owner, 2026-12-26). `flag`: the setting that shows the icon
    // (on by default; a Settings switch to turn them off comes later).
    display:   { title: "Display",       icon: "sun",       kind: "view",   page: 13, view: "display", flag: "islandDisplayCard", tint: ["#ffd43b", "#f08c00"] },
    wifi:      { title: "Wi-Fi",         icon: "wifi",      kind: "view",   page: 13, view: "wifi", flag: "islandWifiCard", tint: ["#74c0fc", "#1c7ed6"] },   // owner, 2026-12-26
    bluetooth: { title: "Bluetooth",     icon: "bluetooth", kind: "view",   page: 13, view: "bluetooth", flag: "islandBluetoothCard", tint: ["#91a7ff", "#4263eb"] },
    volume:    { title: "Volume",        icon: "volume",    kind: "view",   page: 13, view: "volume", flag: "islandVolumeCard", tint: ["#b197fc", "#5f3dc4"] },
    power:     { title: "Power",         icon: "bolt",      kind: "view",   page: 13, view: "power", flag: "islandPowerCard", tint: ["#ff8787", "#c92a2a"] },
    // Pages with no tab and no Home card of their own (owner, 2026-12-26: "any card that is not in the main
    // home and the icon dock under the island")
    weather:   { title: "Weather",       icon: "cloud",      kind: "page",   page: 1, tint: ["#74c0fc", "#1971c2"] },
    camera:    { title: "Camera",        icon: "camera",     kind: "page",   page: 5, tint: ["#868e96", "#343a40"] },
    live:      { title: "Live",          icon: "zap",        kind: "page",   page: 11, tint: ["#ff8787", "#e03131"] },
    stats:     { title: "Stats",         icon: "chart",      kind: "view",   page: 0, view: "stats", tint: ["#66d9e8", "#1098ad"] },   // a view inside Home (owner, 2026-12-26)
    ai:        { title: "AI",            icon: "sparkles",   kind: "page",   page: 9, tint: ["#e8916f", "#c15f3c"] },   // Claude + coding agents (owner, 2026-12-26)
    storage:   { title: "Storage",       icon: "hard-drive", kind: "page",   page: 14, tint: ["#a9e34b", "#5c940d"] },
    emoji:     { title: "Emoji",         icon: "emoji-face",     kind: "action", tint: ["#ffd43b", "#f59f00"] },
    night:     { title: "Night light",   icon: "moon",      kind: "tool",   tint: ["#7950f2", "#3b1f9e"] },
    dnd:       { title: "Do not disturb", icon: "bell", kind: "tool",   tint: ["#9775fa", "#5f3dc4"] },
    settings:  { title: "Settings",      icon: "settings",  kind: "action", tint: ["#adb5bd", "#495057"] }
};
var ORDER = ["record", "color", "pomodoro", "timer", "alarm", "stopwatch", "awake",
             "calc", "notes", "clipboard", "sound", "display", "volume", "wifi", "bluetooth", "power", "weather", "camera", "live", "stats", "ai", "storage",
             "emoji", "night", "dnd", "settings"];

// Sizes on the island (scale 1). CELL: one icon with its name; ICON: the app icon's side.
var ICON = 60;
var ICON_R = 16;          // a rounded square, not an oval
var CELL = 92;
var CELL_H = 96;
var VISIBLE = 7;          // icons shown at once; the rest slide in
var MARGIN = 44;          // rosa's page padding (22 each side)
var HEAD_H = 36;          // the open tool's header: back key, its icon, its name
var TOOL_H = 150;         // the open tool's lifted card
var GAP = 10;

// The page's body: the row of icons, or (a tool open) the tool on its own: a header with the back key,
// its icon and name, and its lifted card (owner, 2026-12-25: "let them have their own card ... and a back
// button").
function size(openKey, scale) {
    var k = scale > 0 ? scale : 1;
    var w = VISIBLE * CELL + MARGIN;
    var h = isTool(openKey) ? HEAD_H + GAP + toolHeight(openKey) + MARGIN : CELL_H + MARGIN;
    return { width: Math.round(w * k), height: Math.round(h * k) };
}

// The open tool's card height: TOOL_H, or taller for the tools with more to set (2026-12-26).
var TOOL_HEIGHTS = { record: 176, color: 176, pomodoro: 210, timer: 190, alarm: 206, stopwatch: 176 };
function toolHeight(key) { return TOOL_HEIGHTS[key] || TOOL_H; }

function item(key) { return CATALOG[key] || null; }
function isTool(key) { var i = item(key); return !!i && i.kind === "tool"; }

// A saved order: known keys once each, in that order, then any new extensions at the end.
function normalize(list) {
    var out = [];
    if (list && typeof list.length === "number") {
        for (var i = 0; i < list.length; i++) {
            var k = String(list[i]);
            if (CATALOG[k] && out.indexOf(k) < 0) out.push(k);
        }
    }
    for (var j = 0; j < ORDER.length; j++) if (out.indexOf(ORDER[j]) < 0) out.push(ORDER[j]);
    return out;
}

// The icons shown: every one whose setting (`flag`) is not turned off.
function shown(list, flags) {
    return (list || []).filter(function (k) { var i = CATALOG[k]; return !!i && !(i.flag && flags && flags[i.flag] === false); });
}

// m:ss, or h:mm:ss past an hour; never negative.
function clock(ms) {
    var s = Math.max(0, Math.floor((ms || 0) / 1000));
    var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
    return h > 0 ? h + ":" + pad(m) + ":" + pad(r) : m + ":" + pad(r);
}

// The stopwatch shows tenths: 1:05.3
function stopwatch(ms) {
    var t = Math.max(0, Math.floor((ms || 0) / 100));
    return clock(t * 100) + "." + (t % 10);
}

var TIMER_PRESETS = [1, 5, 10, 15, 25, 60];     // minutes


// Night light warmth steps (kelvin), warm to mild.
var WARMTH = [{ k: 2500, label: "Warm" }, { k: 3500, label: "Soft" }, { k: 4500, label: "Mild" }];
function nearestWarmth(k) {
    var best = 0;
    for (var i = 1; i < WARMTH.length; i++) if (Math.abs(WARMTH[i].k - k) < Math.abs(WARMTH[best].k - k)) best = i;
    return best;
}

// Calculator: what goes to qalc (as one argument, never through a shell). Empty or too long: nothing.
function calcInput(text) {
    var s = String(text || "").replace(/[\r\n]+/g, " ").trim();
    return s.length > 0 && s.length <= 200 ? s : "";
}
// qalc's answer line: "2 + 2 = 4" -> "4"; an error stays as it is.
function calcAnswer(out) {
    var line = String(out || "").trim().split("\n").pop() || "";
    var i = line.lastIndexOf(" = "), j = line.lastIndexOf(" ≈ ");
    var at = Math.max(i, j);
    return at >= 0 ? line.slice(at + 3).trim() : line.trim();
}

// Pomodoro words under the time.
function pomodoroLine(phase, cycles, running) {
    var name = phase === "work" ? "Focus" : phase === "longBreak" ? "Long break" : phase === "break" ? "Break" : "Focus";
    return name + " · " + (cycles || 0) + " done" + (running ? "" : " · paused");
}

// A note's first line, for the short list.
function noteLine(text) {
    var s = String(text || "").trim().split("\n")[0];
    return s.length > 60 ? s.slice(0, 59) + "…" : s;
}

// ── Tools in full (owner, 2026-12-26: "you can't increase the timer of Pomodoro") ─────────────────────────────
// Pomodoro lengths the owner can set: [lowest, highest, step], in minutes (rounds: a count).
var POMODORO = { focus: [5, 90, 5], brk: [1, 30, 1], longBrk: [5, 60, 5], rounds: [2, 8, 1] };
function stepValue(value, range, dir) {
    var v = Math.round(+value || range[0]) + (dir > 0 ? range[2] : -range[2]);
    return Math.max(range[0], Math.min(range[1], v));
}
// How far through the running phase (0..1).
function progress(remainingMs, totalSec) { return totalSec > 0 ? Math.max(0, Math.min(1, 1 - remainingMs / (totalSec * 1000))) : 0; }
// The phase words on the big readout.
function phaseName(phase) { return phase === "work" || phase === "focus" ? "Focus" : phase === "longBreak" ? "Long break" : "Break"; }

// Timer: the minutes the owner sets with − and + (1 minute to 10 hours), default 10.
var TIMER_MIN = 1, TIMER_MAX = 600, TIMER_DEFAULT = 10;
function timerMinutes(m, delta) { return Math.max(TIMER_MIN, Math.min(TIMER_MAX, Math.round(+m || TIMER_DEFAULT) + delta)); }
function minutesLabel(m) { var h = Math.floor(m / 60), r = m % 60; return h ? h + " h" + (r ? " " + r + " min" : "") : m + " min"; }

// Stopwatch laps, newest first: { n, at (ms), split (ms since the lap before) }.
function addLap(laps, at) {
    var list = laps || [];
    var prev = list.length ? list[0].at : 0;
    return [{ n: list.length + 1, at: at, split: at - prev }].concat(list).slice(0, 20);
}

// A recording's name for the card ("/home/y/Videos/Screen recording 2026-12-26 10-01-02.mp4" -> "… 10-01-02").
function fileTitle(path) { var p = String(path || "").split("/").pop(); return p.replace(/\.[^.]+$/, ""); }
