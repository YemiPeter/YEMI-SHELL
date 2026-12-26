.pragma library
// YEMI-Shell: the island's Display and Volume cards (owner, 2026-12-26): brightness and Night light, and the
// all-sound volume, where it goes, the mic and the apps playing, each on its own card (rosa's page 13, opened
// from Extensions). Three looks each, all built, one shown (a Settings switch comes later):
//   Display: dial (A), faders (B), horizon (C, the default)
//   Volume:  dial (A), faders (B), wave (C, the default)
// Both cards are on by default (Flags.islandDisplayCard / islandVolumeCard; a Settings switch to turn them off
// comes later). Plain logic here so Node can test it (tests/js/notchcontrols.test.js).

var KINDS = ["display", "volume", "power", "wifi", "bluetooth"];   // wifi, bluetooth: qi/yemi/notchnet (2026-12-26)
function normKind(v) { return KINDS.indexOf(v) >= 0 ? v : "display"; }

var DISPLAY_LOOKS = ["dial", "faders", "horizon"];
var VOLUME_LOOKS = ["dial", "faders", "wave"];
function normDisplayLook(v) { return DISPLAY_LOOKS.indexOf(v) >= 0 ? v : "horizon"; }
function normVolumeLook(v) { return VOLUME_LOOKS.indexOf(v) >= 0 ? v : "wave"; }

var WIDTH = 800;
var HEIGHT = 300;
function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

function clamp01(v) { return Math.max(0, Math.min(1, +v || 0)); }
// Brightness never goes fully black (a dark screen cannot be turned back up by eye).
function brightness(v) { return Math.max(0.01, clamp01(v)); }
function percent(v) { return Math.round(clamp01(v) * 100); }
// A key or wheel step: 5 % at a time.
var STEP = 0.05;
function stepped(v, way) { return clamp01(Math.round((clamp01(v) + way * STEP) * 20) / 20); }

// Quick brightness levels.
var PRESETS = [
    { key: "night",   name: "Night",   level: 0.15, glyph: "\u{f0594}" },
    { key: "reading", name: "Reading", level: 0.45, glyph: "\u{f05da}" },
    { key: "day",     name: "Day",     level: 1.0,  glyph: "\u{f05a8}" }
];
// The preset the level sits on (within 3 %), or -1.
function presetAt(level) {
    for (var i = 0; i < PRESETS.length; i++) if (Math.abs(PRESETS[i].level - clamp01(level)) < 0.03) return i;
    return -1;
}

// Night light warmth: hyprsunset's colour temperature (2500 K warm .. 6000 K cool). The strip runs cool to warm,
// so its position is the other way round.
var K_MIN = 2500, K_MAX = 6000;
function warmthOf(k) { return clamp01((K_MAX - (+k || K_MAX)) / (K_MAX - K_MIN)); }
function kelvinOf(frac) { return Math.round((K_MAX - clamp01(frac) * (K_MAX - K_MIN)) / 100) * 100; }
function kelvinText(k) {
    var n = Math.round(+k || 0);
    return (n >= 1000 ? Math.floor(n / 1000) + " " + String(n % 1000).padStart(3, "0") : String(n)) + " K";
}
function nightLine(on, k) { return on ? "On  ·  " + kelvinText(k) : "Off"; }
// Warmth presets for the faders look (the Extensions Night light tool's three).
var WARMTH = [{ k: 2500, label: "Warm" }, { k: 3500, label: "Soft" }, { k: 4500, label: "Mild" }];
function warmthAt(k) {
    var best = 0;
    for (var i = 1; i < WARMTH.length; i++) if (Math.abs(WARMTH[i].k - k) < Math.abs(WARMTH[best].k - k)) best = i;
    return best;
}

// The dial: a 270° arc from the lower left (135°) round to the lower right. Where a point sits on it, 0..1, or -1
// in the gap at the bottom. (x, y) from the dial's centre, y down.
var ARC_START = 135, ARC_SWEEP = 270;
function dialValue(x, y) {
    var a = Math.atan2(y, x) * 180 / Math.PI;      // -180..180, 0 = right, 90 = down
    var d = (a - ARC_START + 720) % 360;            // degrees past the start
    if (d <= ARC_SWEEP) return d / ARC_SWEEP;
    return d < ARC_SWEEP + (360 - ARC_SWEEP) / 2 ? 1 : 0;   // in the gap: the nearer end
}
function dialAngle(v) { return (ARC_START + ARC_SWEEP * clamp01(v)) * Math.PI / 180; }

// The horizon: the sun rides a low arc with the brightness; the sky lightens from night blue to dusk.
function sunAt(t, w, h) {
    var f = clamp01(t);
    return { x: 0.16 * w + f * 0.6 * w, y: h * 0.82 - Math.sin(Math.PI * (0.15 + 0.7 * f)) * h * 0.62 };
}
function skyTop(t) { var f = clamp01(t); return [0.08 + 0.35 * f, 0.12 + 0.45 * f, 0.28 + 0.55 * f]; }
function skyLow(t) { var f = clamp01(t); return [0.35 + 0.6 * f, 0.3 + 0.4 * f, 0.35 + 0.2 * f]; }

// The wave: bar heights (0..1) for n bars, taller in the middle, the same every time.
function wave(n) {
    var out = [];
    for (var i = 0; i < n; i++) {
        var f = n > 1 ? i / (n - 1) : 0;
        out.push(0.16 + 0.84 * Math.abs(Math.sin(i * 0.55) * Math.sin(i * 0.13 + 1)) * (0.5 + 0.5 * Math.sin(Math.PI * f)));
    }
    return out;
}

// The volume line under the big number: "Muted", or the device's name.
function volumeLine(muted, device) { return muted ? "Muted" : (device || "No output"); }
function appsLine(n) { return n === 0 ? "Nothing playing" : n === 1 ? "1 app playing" : n + " apps playing"; }

// An app's letter tile colour, the same for a name every time.
var TINTS = ["#1db954", "#e66000", "#5865f2", "#e03131", "#f59f00", "#0ca678", "#7048e8", "#1c7ed6", "#d6336c"];
function appTint(name) {
    var s = String(name || ""), h = 0;
    for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0;
    return TINTS[h % TINTS.length];
}
function appLetter(name) { var s = String(name || "").trim(); return s ? s.charAt(0).toUpperCase() : "?"; }

// ---- the Power card (owner, 2026-12-26: look B, tiles) ---------------------------------------------
// Lock and Sleep fire on a tap; Hibernate (owner, 2026-12-26), Restart, Shut down and Log out need the key held for HOLD_MS (a ring fills),
// so a stray click never turns the computer off. The same commands as the pill's power menu.
var HOLD_MS = 1200;
var ACTIONS = {
    lock:     { name: "Lock",      line: "Screen locks",      glyph: "\u{f033e}", hold: false },
    sleep:    { name: "Sleep",     line: "Wakes in a tap",    glyph: "\u{f04b2}", hold: false },
    hibernate: { name: "Hibernate", line: "Hold: apps kept",  glyph: "\u{f0717}", hold: true },
    restart:  { name: "Restart",   line: "Hold to restart",   glyph: "\u{f0709}", hold: true },
    shutdown: { name: "Shut down", line: "Hold to shut down", glyph: "\u{f0425}", hold: true },
    logout:   { name: "Log out",   line: "Hold: your apps close", glyph: "\u{f0343}", hold: true }
};
var TILES = ["lock", "sleep", "hibernate", "restart", "shutdown"];
// the two rows of tiles; Hibernate only on a computer that can (logind says so)
function tileRows(canHibernate) { return [canHibernate ? ["lock", "sleep", "hibernate"] : ["lock", "sleep"], ["restart", "shutdown"]]; }
function actionArgv(key, configHome, compositor) {
    var c = configHome || "";
    if (key === "lock") return [c + "/hypr/scripts/lock.sh"];
    if (key === "sleep") return ["systemctl", "suspend"];
    if (key === "hibernate") return ["systemctl", "hibernate"];
    if (key === "restart") return ["systemctl", "reboot"];
    if (key === "shutdown") return ["systemctl", "poweroff"];
    if (key === "logout") return ["bash", c + "/quickshell/scripts/logout.sh", compositor || ""];
    return [];
}
// Power modes, saver first.
var MODES = [
    { key: "saver",       name: "Battery saver", line: "Longer battery",   glyph: "\u{f032a}", tint: "#40c057" },
    { key: "balanced",    name: "Balanced",      line: "Everyday",         glyph: "\u{f05d1}", tint: "#4dabf7" },
    { key: "performance", name: "Performance",   line: "Full speed",       glyph: "\u{f04c5}", tint: "#fd7e14" }
];
function modesFor(hasPerformance) { return hasPerformance ? MODES : MODES.slice(0, 2); }
// "3 h 20", "45 min"
function hm(sec) {
    var m = Math.max(0, Math.round((+sec || 0) / 60));
    if (m >= 60) { var h = Math.floor(m / 60), r = m % 60; return h + " h" + (r ? " " + r : ""); }
    return m + " min";
}
// Under the battery %: time left, time to full, or plugged in.
function batteryLine(plugged, toEmpty, toFull, pct) {
    if (plugged) return pct >= 99 ? "Full" : toFull > 0 ? hm(toFull) + " to full" : "Charging";
    return toEmpty > 0 ? hm(toEmpty) + " left" : "On battery";
}
function batteryTint(pct, plugged) { return plugged ? "#69db7c" : pct <= 10 ? "#ff6b6b" : pct <= 20 ? "#ffa94d" : "#69db7c"; }

// ---- liquid fill (owner, 2026-12-26: "a liquid movement" for the hold buttons) ---------------------
// The points of a wave-topped body of liquid filling a w x h box to `level` (0..1). `dir` "up": it rises from
// the bottom with a wavy surface; "right": it pours in from the left with a wavy front. `phase` moves the wave
// (radians), `amp` its height in pixels; the wave calms as the box fills. Returns [{x, y}], closed by the caller.
function liquid(w, h, level, phase, amp, dir, waves) {
    var n = 28, pts = [], f = clamp01(level), k = (waves || 1.5) * 2 * Math.PI;
    var a = (amp || 0) * (1 - 0.55 * f) * (f > 0 && f < 1 ? 1 : 0);
    var i, t;
    if (dir === "right") {
        var front = f * (w + 2 * a) - a;
        pts.push({ x: 0, y: 0 });
        for (i = 0; i <= n; i++) { t = i / n; pts.push({ x: front + a * Math.sin(k * t + phase), y: t * h }); }
        pts.push({ x: 0, y: h });
    } else {
        var top = h - f * (h + 2 * a) + a;
        pts.push({ x: 0, y: h });
        for (i = 0; i <= n; i++) { t = i / n; pts.push({ x: t * w, y: top + a * Math.sin(k * t + phase) }); }
        pts.push({ x: w, y: h });
    }
    return pts;
}

// The Log out bar's pour (owner, 2026-12-26: "do more on the logout"): liquid pushing along a thin bar with a
// rounded, bulging front (a meniscus) that wobbles, not a zigzag. Where the front's tip is, and the outline.
function pourFront(w, level, bulge) { var b = bulge || 0; return clamp01(level) * (w + b) - b * (level > 0 ? 0.5 : 1); }
function pour(w, h, level, phase, bulge, wobble) {
    var f = clamp01(level), pts = [{ x: 0, y: 0 }], n = 24;
    if (f <= 0) return [{ x: 0, y: 0 }, { x: 0, y: 0 }, { x: 0, y: h }];
    var b = (bulge || 0) * (f < 1 ? 1 : 0), wb = (wobble || 0) * (f < 1 ? 1 : 0);
    var base = f * (w + b) - b;          // the front's back edge; the bulge reaches b further
    for (var i = 0; i <= n; i++) {
        var t = i / n;
        var x = base + b * Math.sin(Math.PI * t) + wb * Math.sin(2 * Math.PI * 0.9 * t + phase) * Math.sin(Math.PI * t);
        pts.push({ x: f >= 1 ? w : Math.max(0, x), y: t * h });
    }
    pts.push({ x: 0, y: h });
    return pts;
}
function countdown(progress, holdMs) {
    var s = Math.max(0, (1 - clamp01(progress)) * (holdMs || HOLD_MS) / 1000);
    return "Logging out in " + s.toFixed(1) + " s";
}
