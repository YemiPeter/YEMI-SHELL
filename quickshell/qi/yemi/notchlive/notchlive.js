.pragma library
// YEMI-Shell: the island's Live activities page (owner, 2026-12-25), in place of rosa's list (page 11). Two looks:
// "list" (layout B, the default): one slim row per activity, the most urgent on top; tap a row and it opens into
// a full card with big controls, Back returns to the list. "hero" (layout C): one big card and the others as
// small cards beside it; tap a small card and the big card switches to it. Chosen by Flags.islandLiveLook.
// What is running comes from the shell's own services (recording, timer, focus, stopwatch, music, the next
// meeting, downloads, other apps, stay awake, night light, Do not disturb, the file tray), handed in as plain
// data, so Node can test it (tests/js/notchlive.test.js).

var LOOKS = ["list", "hero"];
function look(v) { return LOOKS.indexOf(v) >= 0 ? v : "list"; }

// Sizes on the island (scale 1): the same body as the other pages.
var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
var HEAD_H = 26;
var ROW_H = 40;
var HERO_W = 380;              // the big card in the hero look
var CHIP_H = 68;

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// Each kind: its colour, its icon (Material Design Icons), how urgent (lower comes first).
var KINDS = {
    rec:       { tint: "#ff6b6b", glyph: "\u{f044a}", rank: 0 },
    ringing:   { tint: "#ffd43b", glyph: "\u{f051b}", rank: 1 },
    meeting:   { tint: "#ff8787", glyph: "\u{f00ed}", rank: 2 },
    timer:     { tint: "#ffd43b", glyph: "\u{f051b}", rank: 3 },
    focus:     { tint: "#ff922b", glyph: "\u{f04ca}", rank: 4 },
    stopwatch: { tint: "#38d9a9", glyph: "\u{f04ce}", rank: 5 },
    music:     { tint: "#51cf66", glyph: "\u{f075a}", rank: 6 },
    download:  { tint: "#4dabf7", glyph: "\u{f01da}", rank: 7 },
    app:       { tint: "#9775fa", glyph: "\u{f0430}", rank: 8 },
    awake:     { tint: "#c0a080", glyph: "\u{f0176}", rank: 9 },
    night:     { tint: "#7950f2", glyph: "\u{f0594}", rank: 10 },
    dnd:       { tint: "#9775fa", glyph: "\u{f009b}", rank: 11 },
    tray:      { tint: "#748ffc", glyph: "\u{f02fa}", rank: 12 }
};

// m:ss, h:mm:ss past an hour; never negative.
function clock(ms) {
    var s = Math.max(0, Math.floor((ms || 0) / 1000));
    var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
    return h > 0 ? h + ":" + pad(m) + ":" + pad(r) : m + ":" + pad(r);
}
function minutes(ms) { return Math.max(0, Math.ceil((ms || 0) / 60000)) + " min"; }
function part(done, total) { return total > 0 ? Math.max(0, Math.min(1, done / total)) : -1; }

function item(kind, id, title, big, line, progress, keys, extra) {
    var k = KINDS[kind];
    var o = { kind: kind, id: id || kind, title: title, big: big, line: line || "", progress: progress === undefined ? -1 : progress,
              tint: k.tint, glyph: k.glyph, rank: k.rank, keys: keys || [] };
    for (var x in (extra || {})) o[x] = extra[x];
    return o;
}

// Everything running now, the most urgent first. src: plain data from the services (see NotchLive.qml).
function build(src) {
    var s = src || {};
    var out = [];
    if (s.recording && s.recording.on)
        out.push(item("rec", "rec", "Recording", s.recording.time || "0:00", "Saves to your Videos", -1, ["stop"]));
    var t = s.timer;
    if (t && t.firing)
        out.push(item("ringing", "timer", "Timer", "Done", "Time is up", 1, ["dismiss"]));
    else if (t && (t.running || t.paused))
        out.push(item("timer", "timer", "Timer", clock(t.remainingMs), (t.paused ? "Paused · " : "") + "of " + minutes(t.totalMs),
                      part(t.totalMs - t.remainingMs, t.totalMs), [t.running ? "pause" : "play", "cancel"], { endsAt: t.running ? t.endsAt : 0 }));
    if (s.meeting)
        out.push(item("meeting", "meeting", s.meeting.title || "Meeting", s.meeting.when || "", "Your next meeting", s.meeting.progress, s.meeting.link ? ["join"] : [],
                      { link: s.meeting.link || "" }));
    var f = s.focus;
    if (f && f.on)
        out.push(item("focus", "focus", f.phase === "work" ? "Focus" : f.phase === "longBreak" ? "Long break" : "Break", minutes(f.remainingMs),
                      (f.running ? "" : "Paused · ") + (f.cycles || 0) + " done", part(f.totalMs - f.remainingMs, f.totalMs), [f.running ? "pause" : "play", "skip"]));
    var w = s.stopwatch;
    if (w && (w.running || w.elapsedMs > 0))
        out.push(item("stopwatch", "stopwatch", "Stopwatch", clock(w.elapsedMs), w.running ? "Running" : "Stopped", -1, [w.running ? "pause" : "play", "reset"]));
    var m = s.music;
    if (m && m.has && (m.playing || m.title))
        out.push(item("music", "music", m.title || "Music", m.artist || m.app || "", (m.app || "") + (m.len > 0 ? " · " + clock(m.pos * 1000) + " / " + clock(m.len * 1000) : ""),
                      m.len > 0 ? part(m.pos, m.len) : -1, [m.playing ? "pause" : "play", "next"], { art: m.art || "", playing: !!m.playing }));
    var d = s.download;
    if (d && d.phase && d.phase !== "ok")
        out.push(item("download", "download", "Download", d.progress >= 0 ? Math.round(d.progress * 100) + "%" : "…", d.name || "", d.progress >= 0 ? d.progress : -1, ["open"], { page: 6 }));
    (s.apps || []).forEach(function (a) {
        if (!a) return;
        var p = typeof a.progress === "number" ? a.progress : -1;
        out.push(item("app", "app-" + a.id, a.title || "Activity", p >= 0 ? Math.round(p * 100) + "%" : "", a.subtitle || "", p, [], { widget: a.widget || "" }));
    });
    if (s.awake && s.awake.on)
        out.push(item("awake", "awake", "Stay awake", s.awake.minutesLeft > 0 ? s.awake.minutesLeft + " min" : "On", s.awake.minutesLeft > 0 ? "Screen stays on" : "Until you turn it off", -1, ["off", "open"], { page: 12 }));
    if (s.night && s.night.on)
        out.push(item("night", "night", "Night light", (s.night.temp || 0) + " K", "Warmer screen", -1, ["off"]));
    if (s.dnd)
        out.push(item("dnd", "dnd", s.dndName || "Do not disturb", "On", s.dndLine || "Notifications stay quiet", -1, ["off"]));
    if (s.tray > 0)
        out.push(item("tray", "tray", "File tray", s.tray + (s.tray === 1 ? " file" : " files"), "Waiting on the island", -1, ["open"], { page: 6 }));
    out.sort(function (a, b) { return a.rank - b.rank; });
    return out;
}

// The activity shown big: the one picked while it still runs, else the most urgent.
function pick(list, chosen) {
    if (!list || !list.length) return "";
    for (var i = 0; i < list.length; i++) if (list[i].id === chosen) return chosen;
    return list[0].id;
}
function find(list, id) {
    for (var i = 0; i < (list || []).length; i++) if (list[i].id === id) return list[i];
    return null;
}

// Key icons and their spoken names.
var KEYS = {
    pause: { glyph: "\u{f03e4}", name: "Pause" }, play: { glyph: "\u{f040a}", name: "Resume" },
    stop: { glyph: "\u{f04db}", name: "Stop" }, cancel: { glyph: "\u{f0156}", name: "Cancel" },
    dismiss: { glyph: "\u{f012c}", name: "Dismiss" }, next: { glyph: "\u{f04ad}", name: "Next" },
    skip: { glyph: "\u{f04ad}", name: "Skip" }, reset: { glyph: "\u{f0709}", name: "Reset" },
    off: { glyph: "\u{f0425}", name: "Turn off" }, join: { glyph: "\u{f0567}", name: "Join" },
    open: { glyph: "\u{f03cc}", name: "Open" }
};

// "Ends at 18:12" for a running timer.
function endsLine(endsAtMs) {
    if (!(endsAtMs > 0)) return "";
    var d = new Date(endsAtMs);
    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
    return "Ends at " + pad(d.getHours()) + ":" + pad(d.getMinutes());
}
