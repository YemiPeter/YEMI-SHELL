.pragma library
// YEMI-Shell: music on the closed island (owner, 2026-12-29: one design for each thing, from the reference pictures; docs/ISLAND-PILL.md, Music).
// Small: the cover at the left, five bars in the cover's colour at the right, nothing between. It starts: the bot's eyes become two of the bars
// and the cover rolls in from the left end; then the island opens to its middle size for SAY ms and says what plays, with two round keys. It
// opens only when music starts (owner, 2026-12-29): the next song pushes the old one out and nothing grows. Paused, the bars lie down; after REST ms they are the bot's eyes again.
// Tests: tests/js/notchtune.test.js, tests/qml/notchtune.sh.

var SAY = 5000, REST = 6000, SETTLE = 250;       // ms; SETTLE: a player tells the name, the artist and the cover one after the other
var IN = 600, OUT = 450, SWAP = 500, BLINK = 230, GLAD = 1000;       // ms: the bot to the bars, back, the next song, a blink, the bot glad to be back
var FULL = 0.95, SHUT = 0.55;                    // seconds: opening until every key is there (`s`), closing (`c`)

function cl(x) { return Math.max(0, Math.min(1, x)); }
function mix(a, b, p) { return a + (b - a) * p; }
function io(x) { x = cl(x); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }
function out(x) { return 1 - Math.pow(1 - cl(x), 3); }

// p: 0 the bot, 1 the music, evenly in time
function bars(p) { return io(p * IN / 450); }
function cover(p, leaving) { return leaving ? io(p) : out((p * IN - 50) / 550); }
// The outline (0 small, 1 the middle size), the words and the keys, from s and c.
function open(s, c) { return io(s / 0.6) * (1 - io(c / SHUT)); }
function words(s, c) { return out((s - 0.4) / 0.4) * (1 - io(c / 0.2)); }
function key(s, c, i) { return out((s - 0.45 - i * 0.1) / 0.35) * (1 - io(c / 0.2)); }

// What happened when the player says `now` ({ title, artist, art }) after `was`: "next" another song, "same" something about the same one
// (the cover or the artist came later), "" nothing.
function word(t) { return String(t || "").replace(/\s+/g, " ").trim(); }
function change(was, now) {
    var a = word(was.title), b = word(now.title), x = word(was.artist), y = word(now.artist);
    if (!b) return "";                           // the player went away, or has not said it yet
    if (a && (a !== b || x && y && x !== y)) return "next";
    return a !== b || x !== y || was.art !== now.art ? "same" : "";
}
// It opens when music starts; a player that was away for a moment between two songs has not stopped (ms since the music left the island).
var GAP = 10000;
function starts(away) { return away > GAP; }
function name(song) { return word(song.title) + "\n" + word(song.artist); }

// The bars: how high the one called i is (0 to 4) after t seconds, 0 to 1.
function dance(i, t) { return Math.abs(Math.sin(t * (5.1 + i * 1.3) + i * 1.9) * 0.65 + Math.sin(t * (8.3 - i * 0.7) + i) * 0.35); }

// The cover's colour, light enough to be read on the dark island: mixed with white until it is. r, g, b: 0 to 1.
var LIGHT = 0.3;
function light(r, g, b) { return [r, g, b].reduce(function (n, v, i) { return n + [0.2126, 0.7152, 0.0722][i] * (v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)); }, 0); }
function readable(r, g, b) {
    for (var p = 0; p < 1; p += 0.05) { var c = [r, g, b].map(function (v) { return mix(v, 1, p); }); if (light(c[0], c[1], c[2]) >= LIGHT) return c; }
    return [1, 1, 1];
}

// Where everything is, in pixels. notch: 1, the capsule 0, or between; o: open(); w, h: the island now; H: its small height. The notch keeps its
// small row and has the words and keys under it; the capsule is one row, whose cover grows. m: a middle line.
function place(notch, o, w, h, H) {
    var k = H / 36, s = mix(mix(24, 50, o), 24, notch) * k, m = mix(h / 2, 65 * k, notch), key = mix(42, 36, notch) * k, gap = 8 * k;
    var keys = w - mix(18, 15, notch) * k - 2 * key - gap, left = mix(78, 15.5, notch) * k;
    return { cover: { x: mix(mix(9, 15, o), 14, notch) * k, y: mix((h - s) / 2, 6 * k, notch), s: s },
             words: { x: left, m: m, w: Math.max(0, keys - left - 12 * k) }, keys: { x: keys, m: m, s: key, gap: gap } };
}
// Which key is under a point (0 pause, 1 next), or -1. Half the gap counts too, so none is missed by a hair.
function hit(at, x, y) {
    if (Math.abs(y - at.m) > at.s / 2 + at.gap / 2) return -1;
    for (var i = 0; i < 2; i++) { var l = at.x + i * (at.s + at.gap); if (x >= l - at.gap / 2 && x < l + at.s + at.gap / 2) return i; }
    return -1;
}
