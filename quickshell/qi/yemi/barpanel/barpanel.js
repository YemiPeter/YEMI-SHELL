.pragma library
// YEMI-Shell: the rules of the bar's controls panel (owner, 2026-12-28; docs/BAR.md): its buttons and what they say, where
// a card grows from, the radar's dots, how the coffee and the sky follow the numbers. The drawing's own numbers are here.
// Tests: tests/js/barpanel.test.js.

var WIDTH = 372, PAD = 14, GAP = 12, RADIUS = 28;
var INNER = WIDTH - 2 * PAD;                 // 344, the width of a card
var SURE_MS = 4000;                          // how long "Forget?" waits for its second press
var RED = "#ef4444";
var HOLD_MS = 450;                           // a press this long switches the thing itself on or off

// The panel's buttons, in order. `card`: the title of the card it opens; `hint`: what a long press switches.
var BUTTONS = [
    { key: "wifi",      name: "Wi-Fi",      card: "Wi-Fi",          holds: "Wi-Fi",        toggle: true },
    { key: "bluetooth", name: "Bluetooth",  card: "Bluetooth",      holds: "Bluetooth",    toggle: true },
    { key: "display",   name: "Display",    card: "Display",        holds: "Night light",  toggle: false },
    { key: "volume",    name: "Volume",     card: "Volume",         holds: "the sound",    toggle: false },
    { key: "awake",     name: "Stay awake", card: "Stay awake",     holds: "Stay awake",   toggle: true },
    { key: "quiet",     name: "Quiet",      card: "Do not disturb", holds: "Quiet",        toggle: true },
    { key: "battery",   name: "Battery",    card: "Battery",        holds: "Battery saver", toggle: false }
];
// The Power key is always there, beside the battery: it is not one of the buttons that Settings can hide.
var POWER = { key: "power", name: "Power", card: "Power", holds: "", toggle: false };
function button(key) { for (var i = 0; i < BUTTONS.length; i++) if (BUTTONS[i].key === key) return BUTTONS[i]; return key === "power" ? POWER : null; }
function has(list, key) { for (var i = 0; i < (list ? list.length : 0); i++) if (list[i] === key) return true; return false; }
// The buttons to show: all but the ones switched off in Settings (Flags.barControlsOff) and the ones this computer has no
// use for (`missing`: no battery, no Bluetooth...). A new button shows until it is switched off.
function shown(off, missing) { return BUTTONS.filter(function (b) { return !has(off, b.key) && !has(missing, b.key); }).map(function (b) { return b.key; }); }
function switched(off, key, on) {
    var out = [];
    for (var i = 0; i < BUTTONS.length; i++) { var k = BUTTONS[i].key; if (k === key ? !on : has(off, k)) out.push(k); }
    return out;
}

// ── what a button says ─────────────────────────────────────────────
function clamp01(v) { return Math.max(0, Math.min(1, +v || 0)); }
function two(n) { return n < 10 ? "0" + n : "" + n; }
function clock(ms) { var d = new Date(ms); return two(d.getHours()) + ":" + two(d.getMinutes()); }
function wifiState(on, name) { return !on ? "Off" : name || "Not connected"; }
function bluetoothState(on, names) { return !on ? "Off" : !names.length ? "Nothing connected" : names.length > 1 ? names.length + " connected" : names[0]; }
function displayState(light, pct, night) { return !light ? (night ? "Night light on" : "Night light off") : pct + "%" + (night ? ", Night light on" : ""); }
function volumeState(quiet, pct) { return quiet ? "Muted" : pct + "%"; }
function awakeState(on, until) { return !on ? "Off" : until > 0 ? "Until " + clock(until) : "On"; }
// "4 h 10 min", "35 min"
function span(sec) {
    var m = Math.max(0, Math.round((+sec || 0) / 60)), h = Math.floor(m / 60), r = m % 60;
    return h ? h + " h" + (r ? " " + r + " min" : "") : m + " min";
}
// b: { pct, plugged, charging, full, toEmpty, toFull }
function batteryLeft(b) {
    if (b.full) return "Full";
    if (b.charging) return b.toFull > 0 ? "Full in " + span(b.toFull) : "Charging";
    if (b.plugged) return "Plugged in";
    return b.toEmpty > 0 ? span(b.toEmpty) + " left" : "On battery";
}
function batteryState(b, saver) { var t = batteryLeft(b); return b.pct + "%, " + (saver ? "Saver on" : t.charAt(0).toLowerCase() + t.slice(1)); }
function hint(key, on) { var b = button(key); return b ? "Hold to turn " + b.holds + (on ? " off" : " on") : ""; }

// ── Wi-Fi: the radar, 344 x 262 ────────────────────────────────────
var RADAR = { w: 344, h: 262, cx: 172, cy: 131, rings: [40, 67, 94, 120], named: 6, more: 6 };
// The dots: the first six (n comes sorted: saved ones, then the strongest) carry their names, spread evenly round the
// circle in name order, so a dot keeps its place between scans; up to six more sit between them, further out, and say
// their name when pointed at. Stronger is nearer the middle.
function dots(all) {
    var seen = {}, list = all.filter(function (n) { var twice = seen[n.ssid]; seen[n.ssid] = true; return !twice; });
    var named = list.slice(0, RADAR.named), more = list.slice(RADAR.named, RADAR.named + RADAR.more), out = [];
    function put(group, turn, near, far, tell) {
        var order = group.map(function (n) { return n.ssid; }).sort();
        group.forEach(function (n) {
            var deg = turn + order.indexOf(n.ssid) * 360 / Math.max(1, named.length);      // both rings in the same slots
            var a = deg * Math.PI / 180, r = near + (far - near) * (1 - Math.max(0, Math.min(100, n.pct)) / 100);
            out.push({ net: n, named: tell, deg: deg, x: Math.round(RADAR.cx + Math.cos(a) * r), y: Math.round(RADAR.cy + Math.sin(a) * r) });
        });
    }
    put(named, -42, 76, 116, true);
    put(more, -42 + 180 / Math.max(1, named.length), 100, 118, false);
    return out;
}
// A dot swells when the sweep passes it, then settles. turn: the sweep's angle, from the top, clockwise.
function ping(turn, deg) {
    var since = (((turn - deg - 90) % 360) + 360) % 360 / 360;
    return since < 0.22 ? 1 + 0.55 * Math.pow(1 - since / 0.22, 2) : 1;
}
function beyond(all) { return Math.max(0, all.length - RADAR.named - RADAR.more); }      // how many the radar has no room for
// Why a join failed, from Quickshell's sentence for it (ConnectionFailReason.toString; "Timeout" and "Unknown" are ours, from
// services/Network.qml), and what the card says. "password": it asks for it again, also where the network is saved.
function failWhy(reason, secure) {
    var r = String(reason || "");
    if (/^secrets were required/i.test(r)) return "password";
    if (/too long to authenticate|supplicant (disconnected|failed)/i.test(r)) return secure ? "password" : "late";
    return /could not be found/i.test(r) ? "far" : r === "Timeout" ? "late" : "other";
}
var FAILS = { password: "Wrong password. Try again", far: "Too far away. Move closer and try again", late: "It did not answer. Try again", other: "Could not join. Try again" };
function failLine(why) { return FAILS[why] || FAILS.other; }
// A Wi-Fi password is 8 to 63 characters, or 64 of 0-9 and a-f.
function passwordFits(t) { var n = String(t || "").length; return (n >= 8 && n <= 63) || /^[0-9a-fA-F]{64}$/.test(t); }
function savedNote(s, networks) {
    for (var i = 0; i < networks.length; i++) if (networks[i].ssid === s.ssid) return networks[i].active ? "Connected" : "In reach";
    return "Out of reach";
}
// The saved networks once each (one can have several profiles), the one in use first, then those in reach.
function savedList(saved, networks) {
    var seen = {}, rank = { Connected: 0, "In reach": 1, "Out of reach": 2 };
    return saved.filter(function (s) { var twice = seen[s.ssid]; seen[s.ssid] = true; return !twice; })
        .map(function (s, i) { return { ssid: s.ssid, note: savedNote(s, networks), i: i }; })
        .sort(function (a, b) { return rank[a.note] - rank[b.note] || a.i - b.i; });
}
var LIST = { row: 54, gap: 8, rows: 3.6 };       // tiles two wide; the half one says that there is more below
function listHeight(count) { var r = Math.min(LIST.rows, Math.ceil(count / 2)); return r <= 0 ? 0 : Math.round(r * (LIST.row + LIST.gap) - (r === LIST.rows ? 0 : LIST.gap)); }

function netNote(n, joining, error) {
    if (!n) return "Pick a dot on the radar";
    if (joining === n.ssid) return "Joining…";
    if (error) return error;
    if (n.active) return "Connected, " + (n.pct >= 70 ? "strong" : n.pct >= 40 ? "fair" : "weak") + " signal";
    if (n.user && !n.saved) return "Needs a user name, which can not be typed here yet";
    return n.saved ? "Saved" : n.secure ? "Needs a password" : "Open, no password";
}

// ── Display: the sky, for a brightness 0..1 ────────────────────────
function mix(a, b, t) { return [a[0] + b[0] * t, a[1] + b[1] * t, a[2] + b[2] * t]; }
function skyTop(b) { return mix([0.05, 0.1, 0.2], [0.2, 0.42, 0.52], clamp01(b)); }
function skyLow(b) { return mix([0.16, 0.24, 0.33], [0.6, 0.44, 0.3], clamp01(b)); }
function sun(b) { var t = clamp01(b); return { x: (0.3 + 0.52 * t) * 344, y: 150 - Math.sin(Math.PI * (0.12 + 0.5 * t)) * 108 }; }          // on the card
function tileSun(b) { var t = clamp01(b); return { x: (0.34 + 0.44 * t) * 167, y: 82 - Math.sin(Math.PI * (0.12 + 0.5 * t)) * 56 }; }     // on the button
function veil(night, warm) { return night ? 0.06 + clamp01(warm) / 6 : 0; }        // the night light's orange over it
var LEVELS = [{ name: "Night", level: 0.15 }, { name: "Evening", level: 0.4 }, { name: "Day", level: 0.7 }, { name: "Full", level: 1 }];

// ── Volume: the bars of the wave ───────────────────────────────────
// n bars; each: how tall (0..1), how long one bounce takes (ms) and where in it the bar starts (0..1).
function bars(n) {
    var out = [];
    for (var i = 0; i < n; i++) {
        var f = i / (n - 1);
        out.push({ f: f, h: 0.16 + 0.84 * Math.abs(Math.sin(i * 0.55) * Math.sin(i * 0.13 + 1)) * (0.5 + 0.5 * Math.sin(Math.PI * f)),
                   ms: 900 + (i * 7 % 5) * 160, start: (i * 13 % 10) / 10 });
    }
    return out;
}
function driftMs(level) { return Math.round((5 - 3 * clamp01(level)) * 1000); }      // louder: the waves behind run faster
// Which speaker is meant by a tap: the drawing has Speakers and Headphones; a computer has any number of devices.
// The first n outputs, the one in use always among them.
function fewOuts(list, cur, n) { var few = list.slice(0, n); if (list.indexOf(cur) >= n) few[n - 1] = cur; return few; }
function outKind(k) { return k === "bluetooth" || k === "headphones" || k === "usb" ? "head" : "speaker"; }

// ── Stay awake: 5-minute steps up to 4 hours ───────────────────────
var STEP_MIN = 5, STEPS = 48;
var TIMES = [{ name: "30 min", steps: 6 }, { name: "1 h", steps: 12 }, { name: "2 h", steps: 24 }, { name: "No end", steps: 0 }];
function clampSteps(n) { return Math.max(1, Math.min(STEPS, Math.round(+n || 0))); }
function stepsOf(minutes) { return clampSteps(Math.ceil(minutes / STEP_MIN)); }
function awakeSlide(minutes) { return clamp01((minutes / STEP_MIN - 1) / (STEPS - 1)); }
function slideSteps(f) { return 1 + Math.round(clamp01(f) * (STEPS - 1)); }
function awakeBig(endless, minutes) {
    if (endless) return "No end";
    var m = Math.max(1, Math.ceil(minutes));
    return m < 60 ? m + " min" : Math.floor(m / 60) + ":" + two(m % 60) + " h";
}
function awakeLine(on, until) { return !on ? "The screen sleeps as usual" : until > 0 ? "Awake until " + clock(until) : "Awake until you stop it"; }
// How full the cup is (0..1): the time still to go, a full cup being 4 hours or no end.
function cupFill(endless, minutes) { return endless ? 1 : clamp01(minutes / (STEP_MIN * STEPS)); }
var COFFEE = "#d2af9d", MILK = "#ecd9cf";      // the colours of this card
// The cup's picture, 140 x 150: its inside is 86 wide from (20, 50) down to 128, its lower corners 34 round.
var CUP = { body: "M20 50h86v44a34 34 0 0 1-34 34H54a34 34 0 0 1-34-34z", handle: "M104 66h9a16 16 0 0 1 0 32h-11", saucer: "M10 142h106", steam: [42, 62, 82] };
function cupFloor(x) { var d = x < 54 ? 54 - x : x > 72 ? x - 72 : 0; return 94 + Math.sqrt(Math.max(0, 34 * 34 - d * d)); }
// The coffee in it as a path: a wave on top that has moved `shift` px (one wave is 60), the cup's round inside below.
function coffee(fill, shift) {
    var top = 56 + 66 * (1 - clamp01(fill)), up = [], down = [];
    for (var x = 20; x <= 106; x += 2) {
        var y = Math.max(50, top - 3.5 * Math.sin((x - shift) * Math.PI / 30)), floor = cupFloor(x);
        if (y < floor) { up.push(x + " " + y.toFixed(2)); down.unshift(x + " " + floor.toFixed(2)); }
    }
    return up.length > 1 ? "M" + up.concat(down).join("L") + "Z" : "";
}

// ── Do not disturb ─────────────────────────────────────────────────
function quietLine(on, held) { return !on ? "Everything pops up" : held === 1 ? "1 notification held back" : held > 1 ? held + " notifications held back" : "Nothing held back"; }
// x, y, size, warm (a yellow one), and how one twinkles: its length (ms) and where it starts.
function star(i, x, y, s) { return { x: x, y: y, s: s, warm: i < 3, ms: 1700 + (i * 7 % 5) * 420, start: (i * 0.83) % 1 }; }
var SKY = [[40, 34, 7], [108, 58, 6], [176, 26, 8], [70, 76, 3], [146, 84, 3], [216, 56, 3], [22, 62, 2], [236, 22, 2], [134, 18, 2]].map(function (q, i) { return star(i, q[0], q[1], q[2]); });
var TILE_SKY = [[20, 22, 4], [48, 44, 3], [74, 18, 4], [92, 56, 2], [30, 62, 2], [112, 34, 2]].map(function (q, i) { return star(i, q[0], q[1], q[2]); });

// ── Battery ────────────────────────────────────────────────────────
var MODES = [
    { key: "saver",       name: "Saver",      icon: "leaf",    line: "Dimmer screen, less work in the background" },
    { key: "balanced",    name: "Balanced",   icon: "battery", line: "The usual, good for everyday work" },
    { key: "performance", name: "Full power", icon: "bolt",    line: "Everything at full speed" }
];
function modes(hasFull) { return hasFull ? MODES : MODES.slice(0, 2); }
function modeLine(key) { for (var i = 0; i < MODES.length; i++) if (MODES[i].key === key) return MODES[i].line; return ""; }

// ── Power (owner, 2026-12-29: "Tiles") ─────────────────────────────
// Lock and Sleep answer to a press; the others are held until the liquid has filled the tile, so a slip never ends the
// session. What each one runs, and how long the hold is, are the island's (notchcontrols.js actionArgv, HOLD_MS).
var LOCK = { key: "lock", name: "Lock", icon: "lock", line: "Press once", ink: "#1c6ea4" };
var SLEEP = { key: "sleep", name: "Sleep", icon: "moon", line: "Press once", ink: "#5a4fcf" };
var QUICK = [LOCK, SLEEP];
var HELD = [
    { key: "hibernate", name: "Hibernate", icon: "snow",    line: "Hold, apps kept",   done: "Hibernating…",   ink: "#0b6f82", tall: 100 },
    { key: "logout",    name: "Log out",   icon: "leave",   line: "Hold, apps close",  done: "Logging out…",   ink: "#6a45c9", tall: 100 },
    { key: "restart",   name: "Restart",   icon: "restart", line: "Hold to restart",   done: "Restarting…",    ink: "#b04a08", tall: 112 },
    { key: "shutdown",  name: "Shut down", icon: "power",   line: "Hold to shut down", done: "Shutting down…", ink: "#c42b2b", tall: 112 }
];
var DONE_MS = 1700;                          // how long "Restarting…" stays before the panel goes
// The held tiles as rows; without Hibernate, Log out has its row to itself.
function heldRows(canHibernate) { return [canHibernate ? [HELD[0], HELD[1]] : [HELD[1]], [HELD[2], HELD[3]]]; }
// logind's answer: s "yes", s "challenge" (asks for a password first), s "no", s "na"
function canHibernate(answer) { return /"(yes|challenge)"/.test(String(answer || "")); }

// ── the line icons, in a 24 x 24 box (the drawing's) ───────────────
var BUDS = "M6 4.2a4.3 4.3 0 0 1 4.6 4.3V19a1.7 1.7 0 0 1-3.4 0V12.9A4.4 4.4 0 1 1 6 4.2zM18 4.2a4.3 4.3 0 0 0-4.6 4.3V19a1.7 1.7 0 0 0 3.4 0V12.9A4.4 4.4 0 1 0 18 4.2z";
// The speaker is a box with its cones cut out, so it is filled like the earbuds (owner, 2026-12-28: "we could have had speaker also").
var SPEAKER = "M8.2 2.5h7.6a3.2 3.2 0 0 1 3.2 3.2v12.6a3.2 3.2 0 0 1-3.2 3.2H8.2A3.2 3.2 0 0 1 5 18.3V5.7a3.2 3.2 0 0 1 3.2-3.2zM7.7 14.6a4.3 4.3 0 1 0 8.6 0 4.3 4.3 0 1 0-8.6 0zM10.3 14.6a1.7 1.7 0 1 0 3.4 0 1.7 1.7 0 1 0-3.4 0zM10.5 6.6a1.5 1.5 0 1 0 3 0 1.5 1.5 0 1 0-3 0z";
var ICONS = {
    wifi: "M3 9.5a13 13 0 0 1 18 0M6.5 13.2a8 8 0 0 1 11 0M10 16.8a3 3 0 0 1 4 0", wifi2: "M6.5 13.2a8 8 0 0 1 11 0M10 16.8a3 3 0 0 1 4 0",
    cable: "M8 3v5M16 3v5M6 8h12v4a6 6 0 0 1-6 6 6 6 0 0 1-6-6zM12 18v3",
    bluetooth: "M7 8l10 8-5 4V4l5 4-10 8",
    sun: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8M12 3v1M12 20v1M3 12h1M20 12h1M5.6 5.6l.8.8M17.6 17.6l.8.8M5.6 18.4l.8-.8M17.6 6.4l.8-.8",
    volume: "M4 10v4h4l5 4V6L8 10zM17 9a4 4 0 0 1 0 6", mute: "M4 10v4h4l5 4V6L8 10zM17 10l4 4M21 10l-4 4",
    moon: "M20 14A8 8 0 1 1 10 4a6.5 6.5 0 0 0 10 10z", bell: "M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4M4 4l16 16",
    cup: "M5 9h12v6a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5zM17 11h2a2 2 0 0 1 0 5h-2M9 3v3M13 3v3",
    battery: "M3 8h15v8H3zM21 11v2M6 11v2M9 11v2", leaf: "M5 19C5 9 11 5 20 5c0 9-4 14-12 14M5 19c2-5 5-8 9-9", bolt: "M13 3L5 14h6l-1 7 8-11h-6z",
    head: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H5a1 1 0 0 1-1-1zM20 14h-3v6h2a1 1 0 0 0 1-1z", keys: "M3 7h18v10H3zM7 11h.01M11 11h.01M15 11h.01M8 14h8",
    phone: "M7 3h10v18H7zM11 18h2", speaker: SPEAKER,
    mouse: "M8 9a4 4 0 0 1 8 0v6a4 4 0 0 1-8 0zM12 8v3", watch: "M8 8h8v8H8zM9 8l1-4h4l1 4M9 16l1 4h4l1-4", pad: "M7 8h10a4 4 0 0 1 4 5l-1 4-4-3H8l-4 3-1-4a4 4 0 0 1 4-5zM8 11h2M16 11h.01",
    buds: BUDS,
    computer: "M4 5h16v11H4zM2 20h20",
    search: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13M15.4 15.4L20 20", list: "M8 7h12M8 12h12M8 17h12M4 7h.01M4 12h.01M4 17h.01", stop: "M7 7h10v10H7z", done: "M5 12.5l4.5 4.5L19 7.5",
    bin: "M5 7h14M10 4h4M7 7l1 13h8l1-13M10.5 11v5M13.5 11v5", eye: "M2.5 12C5 7.5 8.5 6 12 6s7 1.5 9.5 6c-2.5 4.5-6 6-9.5 6s-7-1.5-9.5-6zM12 9.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5",
    power: "M12 3v9M6.3 7.2a8 8 0 1 0 11.4 0", lock: "M7 11V8a5 5 0 0 1 10 0v3M5 11h14v9H5z", restart: "M20 12a8 8 0 1 1-2.6-5.9M20 3v5h-5", leave: "M14 4h5v16h-5M3 12h11M10 8l4 4-4 4",
    snow: "M12 3v18M4.2 7.5l15.6 9M19.8 7.5l-15.6 9M9.5 4.5L12 7l2.5-2.5M9.5 19.5L12 17l2.5 2.5",
    gear: "M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6M10.3 3h3.4l.5 2.6 1.7.9 2.5-.9 1.7 2.9-2 1.7v2l2 1.7-1.7 2.9-2.5-.9-1.7.9-.5 2.6h-3.4l-.5-2.6-1.7-.9-2.5.9-1.7-2.9 2-1.7v-2l-2-1.7 1.7-2.9 2.5.9 1.7-.9z",
    cross: "M7 7l10 10M17 7L7 17", send: "M12 19V5M6 11l6-6 6 6", fold: "M6 15l6-6 6 6",
    back: "M15 5l-7 7 7 7", next: "M9 5l7 7-7 7", note: "M9 18V6l10-2v12M9 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0M19 16a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0"
};
// A Bluetooth device's icon from its kind (notchnet.js kindWord).
var KINDS = { Headphones: "head", Speaker: "speaker", Mouse: "mouse", Keyboard: "keys", "Game controller": "pad", Phone: "phone", Watch: "watch", Computer: "computer" };
// Bluetooth calls earbuds and headphones the same thing, so earbuds are known by their name: "Buds Pro", "AirPods", "TWS".
function isBuds(name) { var n = String(name || ""); return /(buds?|pods?)\d*\b|\btws|earphone|\bear\b/i.test(n) && !/speaker|homepod|ipod|\b(on|over|around)[- ]ear/i.test(n); }
// Many speakers also say they are a headset; those are known by their name too. "SoundLink On-Ear" are headphones after all.
function isSpeaker(name) {
    var n = String(name || "");
    return /speaker|sound ?bar|sound ?link|home ?pod|party ?box|boom(box)?\b|\bsrs-|\becho (dot|pop|show|studio)|\bjbl (flip|charge|go|clip|xtreme|pulse)\b/i.test(n) && !/headphone|headset|\b(on|over|around)[- ]ear/i.test(n);
}
function deviceIcon(word, name) {
    var sound = word === "Headphones" || word === "Speaker";
    return sound && isBuds(name) ? "buds" : sound && isSpeaker(name) ? "speaker" : KINDS[word] || "bluetooth";
}
// The filled parts of an icon, for the bar's bold ones; WHOLE: those that are only that, without the lines.
var WHOLE = { buds: true, speaker: true };
var SOLID = { buds: BUDS, speaker: SPEAKER, head: "M4 14h3v6H5a1 1 0 0 1-1-1zM20 14h-3v6h2a1 1 0 0 0 1-1z" };
