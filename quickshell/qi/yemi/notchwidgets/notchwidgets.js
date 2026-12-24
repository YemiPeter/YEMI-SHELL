.pragma library
// YEMI-Shell: the island's widget strip (owner's pick, 2026-12-24: Toppnotch's card layout, "the
// pattern for all my cards"). One long row of same-height cards on the island, picked, ordered and
// removed by the owner; its own tab row under it (Home, Widgets, quick pages, Edit, Add). Pure logic,
// tested in tests/js/notchwidgets.test.js; the cards are in WidgetStrip.qml, the list lives in
// Flags.islandWidgets (services/WidgetStrip.qml).

// Every card the strip can hold: its title, icon (MDI) and width at scale 1. All cards are CARD_H tall.
var CATALOG = {
    music:    { title: "Music",       icon: "\u{f075a}", width: 300 },
    weather:  { title: "Weather",     icon: "\u{f0595}", width: 190 },
    calendar: { title: "Calendar",    icon: "\u{f00ed}", width: 270 },
    timer:    { title: "Focus timer", icon: "\u{f13ab}", width: 160 },
    storage:  { title: "Storage",     icon: "\u{f02ca}", width: 180 },
    awake:    { title: "Stay awake",  icon: "\u{f0176}", width: 160 },
    camera:   { title: "Camera",      icon: "\u{f0100}", width: 200 },
    devices:  { title: "Devices",     icon: "\u{f00af}", width: 210 },
    clipboard:{ title: "Clipboard",   icon: "\u{f014c}", width: 220 },
    notes:    { title: "Notes",       icon: "\u{f03eb}", width: 200 }
};
var ORDER = ["music", "weather", "calendar", "timer", "storage", "awake", "camera", "devices", "clipboard", "notes"];
var DEFAULT = ["music", "weather", "calendar", "timer", "storage", "awake", "camera", "devices"];

var CARD_H = 150;
var CARD_R = 20;       // the corner size: a rectangle with rounded corners, not an oval (owner, 2026-12-24)
var GAP = 10;
var PAD = 22;          // rosa's page margin on each side
var MAX_W = 1000;      // the island never grows wider: more cards scroll sideways
var MIN_W = 420;

function known(key) {
    return Object.prototype.hasOwnProperty.call(CATALOG, key);
}

// The saved list made safe: known cards only, each once, in the saved order. Not a list at all (a
// fresh settings file) gives the default set; an empty list stays empty (the owner removed them all).
// A list read back from flags.json is list-like (a length and indexes), not always a JS Array.
function normalize(list) {
    if (list === null || list === undefined || typeof list === "string" || typeof list.length !== "number") return DEFAULT.slice();
    var out = [];
    for (var i = 0; i < list.length; i++) {
        var k = String(list[i]);
        if (known(k) && out.indexOf(k) < 0) out.push(k);
    }
    return out;
}

function remove(list, key) {
    return normalize(list).filter(function (k) { return k !== key; });
}

// Adds a card at the end (or at `at`); a card already on the strip is not added twice.
function add(list, key, at) {
    var l = normalize(list);
    if (!known(key) || l.indexOf(key) >= 0) return l;
    var i = at === undefined || at === null ? l.length : Math.max(0, Math.min(l.length, at));
    l.splice(i, 0, key);
    return l;
}

// Moves the card at `from` to index `to` (both clamped).
function move(list, from, to) {
    var l = normalize(list);
    if (from < 0 || from >= l.length) return l;
    var t = Math.max(0, Math.min(l.length - 1, to));
    if (t === from) return l;
    var k = l.splice(from, 1)[0];
    l.splice(t, 0, k);
    return l;
}

// The cards not on the strip yet, in catalog order (what "Add widget" offers).
function available(list) {
    var l = normalize(list);
    return ORDER.filter(function (k) { return l.indexOf(k) < 0; });
}

function cardWidth(key) {
    return known(key) ? CATALOG[key].width : 0;
}

// The row of cards' width (no margins).
function rowWidth(list) {
    var l = normalize(list), w = 0;
    for (var i = 0; i < l.length; i++) w += cardWidth(l[i]);
    return w + Math.max(0, l.length - 1) * GAP;
}

// The island's size for the strip: the row plus margins, never wider than MAX_W nor narrower than
// MIN_W. `addCard`: the "Add widget" card shows at the end (editing, or an empty strip).
var ADD_W = 120;
function viewWidth(list, addCard) {
    var l = normalize(list);
    var w = rowWidth(l) + (addCard ? (l.length ? GAP : 0) + ADD_W : 0) + 2 * PAD;
    return Math.max(MIN_W, Math.min(MAX_W, w));
}

// What the strip shows and how wide the island is, from the service's state.
function layout(cards, editing, adding) {
    var c = normalize(cards), left = available(c);
    var list = adding ? left : c;
    var addCard = !adding && left.length > 0 && (editing || c.length === 0);
    return { list: list, addCard: addCard, width: viewWidth(list, addCard) };
}

function viewHeight() {
    return CARD_H + 2 * PAD;
}

// Where a dragged card lands: the index whose slot holds `centreX` (the card's centre along the row).
function dropIndex(list, centreX) {
    var l = normalize(list), x = 0;
    for (var i = 0; i < l.length; i++) {
        var w = cardWidth(l[i]);
        if (centreX < x + w + GAP / 2) return i;
        x += w + GAP;
    }
    return Math.max(0, l.length - 1);
}

// ---- What the cards show ---------------------------------------------------------------------

var DAY_LETTER = ["S", "M", "T", "W", "T", "F", "S"];
var MONTH_SHORT = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

// Five days with today in the middle: [{letter, day, today}] (Toppnotch's week line).
function weekLine(date) {
    var out = [];
    for (var d = -2; d <= 2; d++) {
        var x = new Date(date.getFullYear(), date.getMonth(), date.getDate() + d);
        out.push({ letter: DAY_LETTER[x.getDay()], day: x.getDate(), today: d === 0 });
    }
    return out;
}

function monthShort(date) {
    return MONTH_SHORT[date.getMonth()];
}

// "312" and "of 512 GB" from bytes used and total; "--" when unknown.
function gb(bytes) {
    var v = Number(bytes) / 1e9;
    if (!isFinite(v) || v < 0) return "--";
    return v >= 1000 ? (v / 1000).toFixed(1) + " TB" : String(Math.round(v));
}

function storageLine(used, total) {
    var t = Number(total);
    if (!isFinite(t) || t <= 0) return { big: "--", small: "" };
    return { big: gb(used).replace(" TB", ""), small: "of " + (t >= 1e12 ? (t / 1e12).toFixed(1) + " TB" : Math.round(t / 1e9) + " GB") , tb: Number(used) >= 1e12 };
}

// How many of `count` pills are lit for a fraction 0..1 (at least one once anything is used).
function pills(fraction, count) {
    var f = Number(fraction);
    if (!isFinite(f) || f <= 0) return 0;
    return Math.max(1, Math.min(count, Math.round(Math.min(1, f) * count)));
}

// `df -B1 --output=size,used /` output to {total, used}; null when it cannot be read.
function parseDf(text) {
    var lines = String(text || "").trim().split("\n");
    if (lines.length < 2) return null;
    var p = lines[lines.length - 1].trim().split(/\s+/);
    var total = Number(p[0]), used = Number(p[1]);
    if (!isFinite(total) || !isFinite(used) || total <= 0) return null;
    return { total: total, used: used };
}

// "25:00" from seconds.
function mmss(seconds) {
    var s = Math.max(0, Math.round(Number(seconds) || 0));
    var m = Math.floor(s / 60), r = s % 60;
    return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
}

// The devices card: battery devices other than the laptop's own, lowest first, at most `max`.
// Each {name, level 0..1, icon}. UPower types: 2 battery (laptop), 5 mouse, 6 keyboard, 17 headphones,
// 12 headset... anything else with a battery is a "device".
var DEVICE_ICONS = { 5: "\u{f037d}", 6: "\u{f030c}", 12: "\u{f02cb}", 17: "\u{f02cb}", 3: "\u{f0241}", 7: "\u{f0241}", 8: "\u{f011c}", 9: "\u{f04ce}" };
function devices(list, max) {
    var out = [];
    (list || []).forEach(function (d) {
        if (!d || d.type === 2 || d.type === 1 || d.isLaptopBattery) return;
        var p = Number(d.percentage);
        if (!isFinite(p) || p < 0) return;
        if (p > 1) p = p / 100;
        out.push({ name: String(d.model || d.name || "Device"), level: Math.max(0, Math.min(1, p)), icon: DEVICE_ICONS[d.type] || "\u{f00af}" });
    });
    out.sort(function (a, b) { return a.level - b.level; });
    return out.slice(0, max > 0 ? max : 3);
}

// A clipboard line safe to show: one line, trimmed; secrets (rosa's "secret" kind, or text that looks
// like a password/token: long with no spaces and mixed character kinds) become dots.
function clipLine(text, kind) {
    var t = String(text || "").replace(/\s+/g, " ").trim();
    if (kind === "secret") return "••••••";
    if (t.length >= 16 && !/\s/.test(t) && !/^https?:\/\//.test(t) && /[A-Za-z]/.test(t) && /\d/.test(t) && /[^A-Za-z0-9]/.test(t))
        return "••••••";
    return t;
}

// ---- The card's shape (look C, owner 2026-12-24: "they pop out of the background") ------------------
// A rounded rectangle with smooth corners: each corner is one cubic that starts a little further along
// the edge than a circle of radius r would (1.15 r) so it eases into the straight edge without a kink,
// and stays close to a plain rounded corner (owner, 2026-12-24: "a rectangle with rounded borders",
// bigger, rounder corners read as an oval). An SVG path for a w x h card.
function squircle(w, h, r) {
    var R = Math.max(0, Math.min(r, w / 2 / 1.15, h / 2 / 1.15));
    var k = 1.15 * R, c = 0.3 * R;
    function n(v) { return Math.round(v * 100) / 100; }
    return "M " + n(k) + " 0 L " + n(w - k) + " 0 C " + n(w - c) + " 0 " + n(w) + " " + n(c) + " " + n(w) + " " + n(k) +
           " L " + n(w) + " " + n(h - k) + " C " + n(w) + " " + n(h - c) + " " + n(w - c) + " " + n(h) + " " + n(w - k) + " " + n(h) +
           " L " + n(k) + " " + n(h) + " C " + n(c) + " " + n(h) + " 0 " + n(h - c) + " 0 " + n(h - k) +
           " L 0 " + n(k) + " C 0 " + n(c) + " " + n(c) + " 0 " + n(k) + " 0 Z";
}
