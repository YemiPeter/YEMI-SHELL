.pragma library
.import "../notchrest/notchrest.js" as R
.import "../notchwifi/notchwifi.js" as W
.import "../notchbt/notchbt.js" as T
.import "../barpanel/barpanel.js" as P
.import "../notchnet/notchnet.js" as N
// YEMI-Shell: one design for each thing the island shows (owner, 2026-12-30: "Now build them"; docs/ISLAND-PILL.md, "The 38 designs"). This file is
// the plain part: which thing has a design, when it opens and for how long, where its round keys are, and its words. designs.js draws them on what
// draw.js gives, NotchShow.qml runs the clock, ShowFeed.qml says what is going on.
// The order of every one: the bot makes way (INTRO seconds, the design's own animation), the island opens to its middle size, closes again; what keeps
// running stays small, a message leaves and the bot is back.
// Tests: tests/js/notchshow.test.js, tests/qml/notchshow.sh.

function cl(x) { return Math.max(0, Math.min(1, x)); }
function mix(a, b, k) { return a + (b - a) * k; }

// ── which ──
// run: keeps running; small: never opens; stay: the bot stays; keys on the notch, on the capsule (cap, when they differ); ends: the keys stand at the
// left (the capsule: one at each end), otherwise at the right; mid: the capsule has its big number in the middle.
var KINDS = {
    clock:      { run: 1, stay: 1 },
    timer:      { run: 1, ends: 1, keys: ["pause", "plus", "x"], cap: ["pause", "x"] },
    stopwatch:  { run: 1, ends: 1, keys: ["pause", "lap"], cap: ["lap", "pause"] },
    pomodoro:   { run: 1, ends: 1, keys: ["pause", "skip"] },
    meeting:    { run: 1, keys: ["join"] },
    record:     { run: 1, ends: 1, keys: ["pause", "stop"] },
    miccam:     { run: 1, keys: ["mute"] },
    progress:   { run: 1, keys: ["x"] },
    dnd:        { run: 1, stay: 1, keys: ["off"] },
    awake:      { run: 1, keys: ["off"] },
    hot:        { run: 1, keys: [] },
    timerdone:  { keys: ["plus", "x"] },
    alarm:      { ends: 1, keys: ["later", "x"] },
    reminder:   { keys: ["check", "later"] },
    call:       { run: 1, keys: ["hang", "take"] },
    shot:       { keys: ["copy", "pen"], ms: 6500 },
    copied:     { small: 1 },
    downloaded: { keys: ["folder"], ms: 6500 },
    command:    { keys: ["go"], ms: 6500 },
    printing:   { run: 1, keys: ["x"] },
    updates:    { keys: ["down"], ms: 7000 },
    recorded:   { keys: ["play", "folder"], ms: 7000 },
    crash:      { keys: ["retry"], ms: 6500 },
    tray:       { small: 1 },
    caps:       { small: 1 },
    keys:       { small: 1 },
    route:      { small: 1, ms: 3400 },
    peri:       { small: 1, ms: 4200 },
    wall:       { small: 1, ms: 3400 },
    weather:    { keys: [], ms: 6000 },
    away:       { keys: [], ms: 6000 },
    wifi:       { small: 1, ms: 3400 },
    bluetooth:  { keys: [], ms: 5000 },
    waiting:    { run: 1, small: 1, stay: 1 },
    vpn:        { small: 1 },
    usb:        { keys: ["folder", "eject"], ms: 7000 },
    sharing:    { run: 1, keys: ["stop"] },
    screen:     { keys: ["extend", "mirror"], ms: 9000 }
};
var SMALL_MS = 3200;                              // ms: how long a small message has the island

// The hub's name for a message (rosa's Island.qml) to the design that shows it.
var MESSAGES = { alarm: "alarm", remind: "reminder", call: "call", shot: "shot", clip: "copied", download: "downloaded", cmd: "command", print: "printing",
    updates: "updates", recorded: "recorded", fail: "crash", tray: "tray", caps: "caps", keys: "keys", route: "route", peri: "peri", wall: "wall",
    weather: "weather", away: "away", net: "wifi", bt: "bluetooth", vpn: "vpn", usb: "usb", screen: "screen", meeting: "meeting", done: "command" };
function takes(kind) { return MESSAGES[kind] !== undefined; }
// How long the hub leaves a message on the island; other: what it was before.
function life(kind, other) { var k = KINDS[MESSAGES[kind]]; return !k ? other : k.ms || SMALL_MS; }

// ── when ── seconds
var INTRO = 1.15, OPENS = 1.1, OPENING = 0.4, STAYS = 3, GONE = 0.25, BACK = 0.5, GLAD = 1.4, AGAIN = 5;
var HAPPY = ["shot", "downloaded", "timerdone", "recorded", "command"];        // the bot is glad when it comes back from these
function opens(kind, D) { var k = KINDS[kind]; return !!k && !k.small && !(kind === "call" && D && D.live) && !(kind === "clock" && !(D && D.hour)); }
function end(kind, back) { return !back ? GONE : HAPPY.indexOf(kind) >= 0 ? GLAD : BACK; }

// The clock of one design. S: t seconds since it came, op 0..1 on the way to open, l seconds since it started to leave (below 0: it does not).
// c: { open: it wants to be open, leaving, still: reduce motion, everything at once }
function start(known) { return { t: known ? INTRO + 0.05 : 0, op: 0, l: -1, known: !!known }; }
function step(S, dt, c) {
    var t = c.still ? Math.max(S.t + dt, INTRO + 0.05) : S.t + dt, to = c.open && !c.leaving && t >= OPENS ? 1 : 0, op = S.op, l = S.l;
    if (c.still) return { t: t, op: to, l: c.leaving ? 9 : -1, known: S.known };
    op = op < to ? Math.min(to, op + dt / OPENING) : Math.max(to, op - dt / OPENING);
    if (c.leaving) l = op > 0 ? -1 : Math.max(0, l) + dt; else if (l >= 0) l = l > GONE ? -1 : l - dt;
    return { t: t, op: op, l: l < 0 ? -1 : l, known: S.known };
}
function ease(x) { x = cl(x); return x * x * (3 - 2 * x); }
function grow(S) { return ease(S.op); }
function gone(S) { return ease(S.l / GONE); }                                  // 1: its row has left
function bot(S) { return S.l < 0 ? 0 : ease((S.l - 0.2) / 0.3); }              // the bot coming back
function come(S) { return S.known ? ease((S.t - INTRO - 0.05) / 0.25) : 1; }   // one that was here before: it fades in, without its animation

// Does every frame count now; otherwise ms between two pictures, 0: none until something changes. easy: a little battery, power saver or animations
// turned down (docs/ISLAND-PILL.md): only the coming, opening and leaving move then.
var LIVE = ["record", "miccam", "progress", "hot", "call", "printing", "sharing", "timerdone", "alarm", "weather", "updates"], CALM = ["clock", "dnd", "awake", "waiting", "away", "usb"], REST = 8;
function moving(S, c) { return S.t < 1.75 || S.op > 0 && S.op < 1 || (S.op === 0) === (!!c.open && !c.leaving) || !!c.leaving || S.l >= 0 || c.roll < 1; }
function pace(kind, S, easy) {
    if (kind === "stopwatch" && S.op > 0) return easy ? 1000 : 100;
    if (easy) return 0;
    if (LIVE.indexOf(kind) >= 0 || S.op > 0 || kind === "route") return 50;
    return CALM.indexOf(kind) >= 0 && S.t < REST ? 50 : 0;
}
function shown(kind, S, easy) { return CALM.indexOf(kind) >= 0 && S.op === 0 ? Math.min(S.t, REST) : S.t; }       // the time it is drawn at

// ── its keys ── in the island's own pixels at its usual height (36)
function names(kind, D, notch) {
    var k = KINDS[kind], n = (!k ? [] : !notch && k.cap || k.keys || []).slice(); D = D || {};
    if (kind === "call" && D.live) return ["hang"];
    if (D.can) n = n.filter(function (x) { return D.can.indexOf(x) >= 0; });
    return n.map(function (x) { return x === "pause" && D.paused ? "start" : x; });
}
function places(kind, D, notch, w) {
    var n = names(kind, D, notch), k = KINDS[kind] || {}, c = n.length;
    return n.map(function (x, i) {
        if (x === "join") return notch ? { k: x, x: w - 40, y: 67, r: 19 } : { k: x, x: w - 48, y: 39, r: 20 };
        if (kind === "call") return notch ? { k: x, x: w - 42 - 49 * (c - 1 - i), y: 66, r: 20 } : { k: x, x: w - 39 - 50 * (c - 1 - i), y: 39, r: 21 };
        if (k.ends) return notch ? { k: x, x: 41 + 48 * i, y: 66, r: 19 } : { k: x, x: c > 1 && i === 0 ? 39 : w - 39, y: 39, r: 22 };
        return notch ? { k: x, x: w - 41 - 48 * (c - 1 - i), y: 66, r: 19 } : { k: x, x: w - 39 - 48 * (c - 1 - i), y: 39, r: 21 };
    });
}
// The key under a point, or ""; a little beside it counts too, up to half way to the next one.
function hit(list, x, y) {
    for (var i = 0; i < list.length; i++) { var p = list[i], l = p.k === "join" ? p.x - 2 * p.r - 14 : p.x - p.r - 4, r = p.k === "join" ? p.x + 22 : p.x + p.r + 4;
        if (x >= l && x <= r && Math.abs(y - p.y) <= p.r + 5) return p.k; }
    return "";
}
// Where the words have to stop: left of the keys at the right.
function room(list, w, notch) { var x = w - (notch ? 24 : 32); list.forEach(function (p) { if (p.x > w / 2) x = Math.min(x, p.k === "join" ? p.x - 2 * p.r - 22 : p.x - p.r - 12); }); return x; }

// ── its words ──
function pad(n) { return n < 10 ? "0" + n : "" + n; }
function clock(s) { s = Math.max(0, Math.floor(+s || 0)); var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return h ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60); }
function left(s) { return clock(Math.ceil(+s || 0)); }                         // a countdown never says 0:00 before it is over
function short(min) { min = Math.max(0, Math.round(min)); return min >= 60 ? Math.floor(min / 60) + "h" + (min % 60 ? " " + min % 60 + "m" : "") : min + "m"; }
function bytes(b) { b = Math.max(0, +b || 0); var u = ["B", "KB", "MB", "GB", "TB"], i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++; } return (i > 1 && b < 10 ? String(Math.round(b * 10) / 10) : String(Math.round(b))) + " " + u[i]; }
function many(n, one, more) { n = +n || 0; return n + " " + (n === 1 ? one : more || one + "s"); }
function file(path) { return String(path || "").split("/").pop(); }
function folder(path, home) { var d = String(path || "").split("/").slice(0, -1).join("/"); return d === home ? "Home" : d.split("/").pop() || "/"; }
function took(s) { s = Math.max(0, Math.round(+s || 0)); return s < 60 ? s + " s" : s < 3600 ? Math.floor(s / 60) + " min" + (s % 60 ? " " + s % 60 + " s" : "") : Math.floor(s / 3600) + " h" + (Math.floor(s / 60) % 60 ? " " + Math.floor(s / 60) % 60 + " min" : ""); }
var DAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"], MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
function hm(d) { return pad(d.getHours()) + ":" + pad(d.getMinutes()); }
function every(days) {                                                       // an alarm's days, 0 Sunday to 6 Saturday
    var d = (days || []).slice().sort().join("");
    return d === "" ? "once" : d.length === 7 ? "every day" : d === "12345" ? "every weekday" : d === "06" ? "at the weekend" : d.split("").map(function (x) { return DAYS[x].slice(0, 3); }).join(", ");
}
// The bar of a task that says nothing about how far it is: below 0.
function part(x) { return typeof x === "number" && isFinite(x) && x >= 0 ? Math.min(1, x) : -1; }

// The letter on the key when the keyboard's language changes: one only that language has.
var LETTERS = { FR: "\u00e9", DE: "\u00df", ES: "\u00f1", PL: "\u0142", RU: "\u0416", UA: "\u0407", PT: "\u00e3", SE: "\u00e5", CZ: "\u0159", TR: "\u011f", GR: "\u03a9" };

var DATA = {
    clock: function (s) { var n = s.now; return { text: hm(n), day: DAYS[n.getDay()], date: n.getDate() + " " + MONTHS[n.getMonth()], next: s.next ? "Next: " + s.next.at : "", nextSub: s.next ? s.next.title : "", hour: !!s.hour }; },
    timer: function (s) { return { text: left(s.left), p: s.total > 0 ? cl(1 - s.left / s.total) : 0, paused: !!s.paused, name: R.timerName(s.label) }; },
    stopwatch: function (s) { return { text: clock(s.ms / 1000), ms: s.ms, paused: !!s.paused, lap: "Lap " + ((s.laps || 0) + 1), lapText: clock((s.ms - (s.lapAt || 0)) / 1000) }; },
    pomodoro: function (s) { return { text: clock(s.left), p: s.total > 0 ? cl(1 - s.left / s.total) : 0, paused: !!s.paused, word: R.phaseWord(s.phase), rest: R.isBreak(s.phase), done: R.roundsDone(s.done, s.rounds), rounds: s.rounds }; },
    meeting: function (s) { var m = R.minsTo(s.at, s.now), a = R.meetApp(s.link).name; return { on: m <= 0, text: m <= 0 ? "Now" : m + "m", day: String(new Date(s.at).getDate()), title: s.title || "Meeting", sub: a === "Meeting" ? R.meetWhen(m).replace(/^./, function (x) { return x.toUpperCase(); }) : a + ", " + R.meetWhen(m), can: s.link ? ["join"] : [] }; },
    record: function (s) { return { text: clock(s.secs), paused: !!s.paused, title: s.paused ? "Paused" : "Recording", sub: s.what || "your screen" }; },
    miccam: function (s) { return { title: s.app || "An app", cam: !!s.cam, mic: !!s.mic, muted: !!s.muted, can: s.mic ? ["mute"] : [],
        sub: "uses the " + (s.cam && s.mic ? "camera and the mic" : s.cam ? "camera" : "mic"), sub2: s.muted && s.mic ? "Mic muted" : s.cam && s.mic ? "Camera and mic" : s.cam ? "Camera" : "Microphone" }; },
    progress: function (s) { return { p: part(s.part), text: R.progressValue(s), title: R.progressName(s), sub: s.part >= 0 && s.bytes > 0 ? bytes(s.bytes) : "" }; },
    dnd: function (s) { return { count: s.held, title: "Do Not Disturb", sub: s.held > 0 ? s.held + " held back" : "Nothing held back" }; },
    awake: function (s) { var on = s.total > 0; return { p: on ? cl(s.left / s.total) : 1, text: on ? short(Math.ceil(s.left / 60000)) : "On", title: "Staying awake", sub: on ? "until " + hm(new Date(s.end)) : "until you turn it off" }; },
    hot: function (s) { return { text: Math.round(s.temp) + "\u00b0", title: "Running hot", sub: s.rpm > 0 ? "The fan is at " + Math.round(s.rpm / 100) * 100 + " rpm" : "", sub2: s.rpm > 0 ? "Fan " + Math.round(s.rpm / 100) * 100 + " rpm" : "" }; },
    timerdone: function (s) { return { title: s.label ? s.label + " is done" : "Timer done", sub: s.total > 0 ? took(s.total) : "" }; },
    alarm: function (s) { return { title: s.label || "Alarm", sub: every(s.days), text: s.hour >= 0 ? s.hour + ":" + pad(s.minute) : "" }; },
    reminder: function (s) { return { title: s.title || "Reminder", sub: s.at ? "Today at " + hm(new Date(s.at)) : "" }; },
    call: function (s) { return { title: s.name || "Somebody", sub: s.live ? s.app : (s.app ? s.app + " is calling" : "is calling"), letter: s.letter || "?", live: !!s.live, text: s.live ? s.text : "", pic: s.pic || "" }; },
    shot: function (s) { return { title: "Screenshot", sub: "Saved in " + folder(s.path, s.home), pic: s.path ? "file://" + s.path : "" }; },
    copied: function () { return { text: "Copied" }; },
    downloaded: function (s) { return { title: file(s.path) || "Download", sub: (s.size > 0 ? bytes(s.size) + ", " : "") + "in " + folder(s.path, s.home) }; },
    command: function (s) { return { ok: !!s.ok, title: s.line || "Command", sub: !s.ok ? (s.code > 0 ? "Failed, code " + s.code : "Failed") : s.secs >= 0 ? "Done in " + took(s.secs) : "Done", text: !s.ok ? "failed" : s.secs >= 0 ? clock(s.secs) : "done", can: s.win ? ["go"] : [] }; },
    printing: function (s) { return { done: s.jobs === 0, title: s.jobs === 0 ? "Printed" : s.printer || "Printing", sub: s.jobs === 0 ? "" : many(s.jobs, "document"), text: s.jobs === 0 ? "Printed" : many(s.jobs, "left", "left"), can: s.id ? ["x"] : [] }; },
    updates: function (s) { return { title: many(s.count, "update"), sub: s.line || "ready to install" }; },
    recorded: function (s) { return { title: "Recording saved", sub: clock(s.secs) + (s.size > 0 ? ", " + bytes(s.size) : ""), text: clock(s.secs), can: s.path ? ["play", "folder"] : [] }; },
    crash: function (s) { return { title: s.name ? s.name + " did not open" : s.text || "That did not work", sub: s.name ? "No window came" : "", can: s.id ? ["retry"] : [] }; },
    tray: function (s) { return { text: many(s.count, "file") }; },
    caps: function (s) { return { on: !!s.on, text: s.on ? "Caps on" : "Caps off" }; },
    keys: function (s) { return { text: s.name || s.code, letter: LETTERS[s.code] || String(s.code || "A").charAt(0) }; },
    route: function (s) { return { text: s.name, phones: s.kind === "phones" }; },
    peri: function (s) { return { p: cl((+s.pct || 0) / 100), kind: s.kind, text: (s.kind === "keyboard" ? "Keyboard " : s.kind === "mouse" ? "Mouse " : "Battery ") + (s.pct >= 0 ? Math.round(s.pct) + "%" : "low") }; },
    wall: function (s) { return { text: s.busy ? "Wallpaper" : "New colors", busy: !!s.busy }; },
    weather: function (s) { var w = s.kind === "snow" ? "Snow" : "Rain"; return { snow: s.kind === "snow", title: s.mins < 20 ? w + " any minute" : s.mins < 90 ? w + " in " + Math.round(s.mins / 10) * 10 + " min" : s.mins >= 90 ? w + " in about " + Math.round(s.mins / 60) + " h" : w + " soon", sub: s.chance > 0 ? s.chance + "% likely" : "", text: isFinite(s.temp) ? Math.round(s.temp) + "\u00b0" : "" }; },
    away: function (s) { return { title: "Welcome back" + (s.name ? ", " + s.name : ""), sub: s.count > 0 ? many(s.count, "message") + (s.events > 0 ? " and " + many(s.events, "event") + " today" : " while you were away") : s.events > 0 ? many(s.events, "event") + " today" : "Nothing new", sub2: [s.count > 0 ? many(s.count, "message") : "", s.events > 0 ? many(s.events, "event") : ""].filter(String).join(", ") || "Nothing new", text: hm(s.now), count: s.count }; },
    wifi: function (e) { var off = W.quiet(e), bad = W.warn(e); return { text: bad ? W.status(e) : off ? W.status(e) : W.title(e), look: off ? "off" : bad ? e.kind === "weak" ? "weak" : "bad" : e.kind === "cable" ? "cable" : "on" }; },
    vpn: function (s) { return { on: !!s.on, text: s.on ? "VPN on" : "VPN off" }; },
    bluetooth: function (s) {
        var d = s.device || {}, parts = (d.parts || []).map(function (p) { return { l: String(p.tag || "").charAt(0), name: String(p.tag), v: +p.level }; });
        if (!parts.length && d.battery >= 0) parts = [{ l: "", name: "Battery", v: d.battery }];
        return { on: !!s.on, title: d.name || "Bluetooth", text: s.on ? "Connected" : "Left", parts: s.on ? parts : [], look: gadget(d.kind, d.name), sub: !s.on ? "Disconnected" : parts.length > 1 ? parts.map(function (p) { return (p.name === "L" ? "left" : p.name === "R" ? "right" : p.name.toLowerCase()) + " " + T.pct(p.v); }).join(", ").replace(/^./, function (x) { return x.toUpperCase(); }) : parts.length ? "Battery " + T.pct(parts[0].v) : "Connected", sub2: s.on ? "Connected" : "Disconnected" };
    },
    waiting: function (s) { return { count: s.count }; },
    usb: function (s) { return { title: s.name || "USB stick", p: s.used >= 0 && s.size > 0 ? cl(s.used / s.size) : -1, sub: s.used >= 0 ? bytes(s.used).replace(s.size >= 1e9 && s.used >= 1e9 ? " GB" : "\u0000", "") + " of " + bytes(s.size) + " used" : bytes(s.size), gone: !!s.gone, can: s.gone ? [] : ["folder", "eject"] }; },
    sharing: function (s) { return { title: "Sharing your screen", sub: s.app ? "in " + s.app : "" , text: "Live" }; },
    screen: function (s) { return { title: s.name || "Second screen", sub: [s.w > 0 ? s.w + " x " + s.h : "", s.port].filter(Boolean).join(", ") }; }
};
// Which icon a Bluetooth device gets: the same rule as the bar's (earbuds and many speakers only tell by their name).
var GADGETS = { buds: "buds", head: "phones", speaker: "speaker", mouse: "mouse", keys: "keyboard" };
function gadget(kind, name) { return GADGETS[P.deviceIcon(N.kindWord(kind), name)] || "other"; }
function data(kind, s) { return DATA[kind] ? DATA[kind](s || {}) : {}; }

// ── a press that is not on a key ── what it opens. "small": opened again first, so its keys can be reached; "home", a page, "file" ...
function tap(kind, open) {
    var k = KINDS[kind]; if (!k) return "";
    if (kind === "meeting") return "join"; if (kind === "waiting") return "page4"; if (kind === "tray") return "page6"; if (kind === "weather") return "page1"; if (kind === "away") return "page4";
    if (kind === "shot" || kind === "downloaded" || kind === "recorded") return "file";
    if (kind === "command") return "go";
    if (!open && k.run && !k.small && (k.keys || []).length) return "open";
    return "";
}

// ── which one now ── the hub's order for messages, then what keeps running in the order the pill always had. w: { kind: the hub's, music: a song has the
// island, and one word for each thing that is going on and is not switched off in Settings }
var RUNS = ["meeting", "pomodoro", "timer", "stopwatch", "sharing", "miccam", "hot", "progress"], QUIET = ["printing", "dnd", "awake", "waiting", "clock"];
function pick(w) {
    var k = w.kind;
    if (k === "alarm") return w.alarm ? "alarm" : "timerdone";
    if (k === "net") return w.vpn ? "vpn" : "wifi";
    if (k === "focus") return w.dnd ? "dnd" : "";
    if (k === "timer") return w.stopwatch ? "stopwatch" : w.timer ? "timer" : "";
    if (k === "record") return w.record ? "record" : "";
    if (MESSAGES[k]) return MESSAGES[k];
    if (["", "clock", "media"].indexOf(k) < 0) return "";
    if (w.held) return "wifi";
    return RUNS.concat(w.music ? [] : QUIET).filter(function (x) { return w[x]; })[0] || "";
}
// What is still going on, also under a message: that comes back without its animation.
function alive(w) { return RUNS.concat(QUIET, "record").filter(function (x) { return w[x]; }); }
// The first event of today that is still to come: { at, title }, or null. events: { date: "2026-12-30", time: "15:30", text }
function today(events, now) { var iso = now.getFullYear() + "-" + pad(now.getMonth() + 1) + "-" + pad(now.getDate()); return (events || []).filter(function (e) { return e && e.date === iso; }); }
function next(events, now) {
    var min = now.getHours() * 60 + now.getMinutes(), best = null;
    today(events, now).forEach(function (e) { var m = /^(\d{1,2}):(\d{2})$/.exec(String(e.time || "")); if (!m) return; var x = m[1] * 60 + +m[2]; if (x > min && (!best || x < best.x)) best = { x: x, at: pad(+m[1]) + ":" + m[2], title: String(e.text || "").replace(/https?:\/\/\S+/g, "").trim() || "Event" }; });
    return best ? { at: best.at, title: best.title } : null;
}
// A socket's name as people say it: "HDMI-A-1" is HDMI
function port(name) { var n = String(name || ""); return /^HDMI/.test(n) ? "HDMI" : /^DP/.test(n) ? "DisplayPort" : /^DVI/.test(n) ? "DVI" : /^VGA/.test(n) ? "VGA" : n; }
// The command that makes a second screen one more desk, or a copy of the first (Hyprland's own Lua settings).
function quote(x) { return '"' + String(x).replace(/[^A-Za-z0-9_.:-]/g, "") + '"'; }
function screenCommand(how, name, first) { return ["hyprctl", "eval", "hl.monitor({ output = " + quote(name) + ', mode = "preferred", position = "auto", scale = "auto"' + (how === "mirror" ? ", mirror = " + quote(first) : "") + " })"]; }
