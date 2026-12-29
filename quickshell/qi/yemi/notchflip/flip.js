.pragma library
// YEMI-Shell: how a message comes onto the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md, the bot's rules): the outline stays where it is
// and only grows to its middle size; what is inside flips from the bot to the message. Four flips, one picked at random each time:
//   roll    the bot rolls to the left, turns over and is the battery; the words and the numbers turn over in their places
//   card    the inside turns over like a card        clock  it folds at the middle like a flip clock       drum  it rolls up like a drum
// Everything is worked out from one time `t`, in seconds since the message came. Tests: tests/js/notchflip.test.js, tests/qml/notchflip.sh.

var WAYS = ["roll", "card", "clock", "drum"];
// Any of them but the last one; rnd: 0 to 1. Never the same twice in a row, or a second one looks as if nothing had been picked.
function pick(last, rnd) { var l = WAYS.filter(function (w) { return w !== last }); return l[Math.min(l.length - 1, Math.floor(rnd * l.length))]; }
// The same for every screen: what is asked for within a second of the last time is the same message.
var _last = "", _at = -1e9;
function choose(now, rnd) { if (now - _at > 1000 || now < _at) _last = pick(_last, rnd); _at = now; return _last; }

// ── the time ──
// The bot looks up, then the island grows (OPEN). All is still from READY to HOLD, where it waits as long as the message has the island. Then it
// shrinks (SHUT), the small row stays for a second, the bot flips back (BACK), and at END the closed island is as it was.
var OPEN = 0.35, READY = 1.9, HOLD = 3, SHUT = 3.6, BACK = 4.6, END = 5.7;
// `t` after dt more seconds. leaving: the message no longer has the island. One that leaves early is still seen whole.
function step(t, dt, leaving) {
    if (!leaving) return t >= HOLD ? t : Math.min(HOLD, t + dt);
    return t >= READY && t < SHUT ? SHUT : t + dt;
}
function moves(t, leaving) { return t >= 0 && (leaving || t < HOLD); }      // else nothing is drawn

function cl(x) { return Math.max(0, Math.min(1, x)); }
function io(x) { x = cl(x); return x * x * x * (x * (6 * x - 15) + 10); }
function out(x) { return 1 - Math.pow(1 - cl(x), 3); }
function mix(a, b, p) { return a + (b - a) * p; }

function open(t) { return io((t - OPEN) / 0.6) - io((t - SHUT) / 0.4); }                      // the outline: 0 closed, 1 the middle size
function turn(t) { return 90 * (io((t - OPEN) / 0.75) - io((t - BACK) / 0.65)); }             // the inside: 0 the bot, 90 the message
function words(t) { return out((t - 0.7) / 0.35) - io((t - SHUT) / 0.18); }                   // the name and the line under it
// roll: the bot's way to the left (0 at home, 1 there), its turn over into the battery (0 the bot, 180 the battery), and what turns over in its
// place: 90 on edge, out of sight, 0 there; i: the later ones a little later.
function run(t) { return io((t - 0.3) / 0.55) - io((t - BACK - 0.25) / 0.5); }
function coin(t) { return 180 * (io((t - 0.75) / 0.4) - io((t - BACK) / 0.35)); }
function edge(t, i) { return 90 * (1 - out((t - 0.62 - 0.12 * i) / 0.4) + io((t - BACK + 0.05) / 0.25)); }

// The bot's face meanwhile: `own` before and after, `at` while the message comes, glad when it is back.
function mood(t, own, at) { return t < 0.05 || t >= END - 0.25 ? own : t < BACK - 0.2 ? at : "happy"; }
// The colours of the owner's pictures: ink for the number, tone for the battery's level, back for its empty part when it is small.
var TONES = { charge: { tone: "#34d15a", ink: "#34d15a", back: "#46464a" }, low: { tone: "#ff5d63", ink: "#ff7479", back: "#6d4648" }, mid: { tone: "#ffb340", ink: "#ffc163", back: "#66553a" }, plain: { tone: "#e8e8ec", ink: "#e8e8ec", back: "#46464a" } };
