.pragma library
.import "../bar/bar.js" as B
// YEMI-Shell: the drawer that a button of the bar pulls out (owner, 2026-12-29: "The button pulls out a drawer ... make the top
// spread so it sit right"; docs/BAR.md): its shape and its movement. PopWindow draws it. Three springs, one after another:
//   c  the button's underside comes down a little,
//   a  the top spreads out sideways from under the button, in a wide soft curve,
//   b  the drawer runs down at its full width, and what is in it comes along.
// Closing goes the other way: up, in, gone. Tests: tests/js/drawer.test.js.

var FOOT = B.ZONE;                  // the button's underside
var HALF = B.HEIGHT / 2;            // the button's round ends
var NECK = FOOT + 18;               // where the drawer's flat top is
var LIP = 66;                       // how far it comes down before it runs
var RADIUS = 28;
var EDGE = 4;                       // what is in the drawer shows from this far below its top
var SWAP = 0.2;                     // s: the other one clears away first
var LATE = 0.0105;                  // s: each row above the last follows this much later
var STEP = 1 / 480;
//             after s, stiffness, damping
var OPEN = { c: [0, 520, 40], a: [0.035, 300, 27], b: [0.13, 185, 22.5] };
var CLOSE = { b: [0, 300, 34], a: [0.13, 420, 41], c: [0.17, 420, 41] };

function clamp(v, a, b) { return Math.min(b, Math.max(a, v)); }
function mix(a, b, t) { return a + (b - a) * t; }
function ease(v) { v = clamp(v, 0, 1); return v * v * (3 - 2 * v); }

function rest(open) { var o = open ? 1 : 0; return { open: !!open, a: o, b: o, c: o, va: 0, vb: 0, vc: 0, since: 9, wait: 0, still: true, past: [] }; }
// From wherever it is now, so a press in the middle of the movement turns it round without a jump.
function go(s, open, wait) { if (s.open === !!open) return s; s.open = !!open; s.since = 0; s.wait = open && wait ? wait : 0; s.still = false; return s; }
function out(s) { return s.open || !s.still; }
function step(s, seconds) {
    if (s.still) return s;
    var goal = s.open ? 1 : 0, plan = s.open ? OPEN : CLOSE;
    for (var n = Math.max(1, Math.round(clamp(seconds, 0, 0.05) / STEP)); n > 0; n--) {
        s.since += STEP;
        var t = s.since - s.wait;
        for (var k in plan) {
            var p = plan[k], v = "v" + k;
            if (t <= p[0]) { s[v] = 0; continue; }           // not yet: it stands where it is
            s[v] += (p[1] * (goal - s[k]) - p[2] * s[v]) * STEP;
            s[k] += s[v] * STEP;
            if (!s.open && s[k] < 0) { s[k] = 0; s[v] = 0; }
        }
        s.past.push(s.b);
        if (s.past.length > 40) s.past.shift();
    }
    var fine = s.open ? 0.0008 : 0.008;                      // closed: the last half pixel is behind the button
    var near = function (k) { return Math.abs(goal - s[k]) < fine && Math.abs(s["v" + k]) < 25 * fine; };
    if (s.since > s.wait + 0.2 && near("a") && near("b") && near("c")) { var w = rest(s.open); for (var q in w) s[q] = w[q]; }
    return s;
}

// How far down it is, `tall` being the height of what is in it.
function run(tall) { return NECK + tall - FOOT - LIP; }
function bottom(s, tall) { return FOOT + LIP * s.c + run(tall) * s.b; }
// How far a row is behind, the last one being 0, the one above it 1. Never ahead: on the way up they go together.
function pull(s, i, tall) {
    if (s.still || i <= 0 || !s.past.length) return 0;
    var then = s.past[Math.max(0, s.past.length - 1 - Math.round(i * LATE / STEP))];
    return Math.min(0, then - s.b) * run(tall);
}
// What is in it is there once the drawer is as wide as it is, so nothing is ever cut off at the sides.
function seen(s, loose) { return Math.min(clamp((s.b - 0.03) * 7, 0, 1), loose ? 1 : ease((s.a - 0.8) / 0.17)); }

// The outline. x0, x1: the button; left, right: the drawer. Around the button it follows the button's own underside (1 px under it), so
// the button itself stays free. Without a button (hidden in Settings: x1 <= x0) it is a card that runs down on its own.
function shape(s, tall, x0, x1, left, right) {
    var bot = bottom(s, tall);
    if (!(x1 > x0)) {
        var end = Math.max(NECK, bot), q = Math.min(RADIUS, (end - NECK) / 2);
        return { path: end - NECK < 1 ? "" : "M" + (left + q) + " " + NECK + "H" + (right - q) + arc(q, right, NECK + q) + "V" + (end - q) + arc(q, right - q, end)
            + "H" + (left + q) + arc(q, left, end - q) + "V" + (NECK + q) + arc(q, left + q, NECK) + "Z", left: left, right: right, top: NECK, bottom: end };
    }
    var wide = s.a * ease((bot - FOOT - 26) / 32), rb = mix(HALF, RADIUS, clamp((bot - 80) / 60, 0, 1));
    var l = side((x0 - left) * wide), r = side((right - x1) * wide), mid = FOOT - HALF;
    var top = Math.min(NECK, bot - rb - Math.max(l.turn, r.turn)), yl = Math.max(mid, top - 30 * l.soft), yr = Math.max(mid, top - 30 * r.soft);
    var a = x0 - l.wide, b = x1 + r.wide;
    return { left: a, right: b, top: top, bottom: bot, path:
        "M" + x1 + " " + mid + "V" + yr + "C" + x1 + " " + mix(yr, top, 0.78) + " " + (x1 + r.bend * 0.22) + " " + top + " " + (x1 + r.bend) + " " + top
        + "H" + (b - r.turn) + arc(r.turn, b, top + r.turn) + "V" + (bot - rb) + arc(rb, b - rb, bot)
        + "H" + (a + rb) + arc(rb, a, bot - rb) + "V" + (top + l.turn) + arc(l.turn, a + l.turn, top)
        + "H" + (x0 - l.bend) + "C" + (x0 - l.bend * 0.22) + " " + top + " " + x0 + " " + mix(yl, top, 0.78) + " " + x0 + " " + yl + "V" + mid
        + "H" + (x0 + 1) + "A" + (HALF - 1) + " " + (HALF - 1) + " 0 0 0 " + (x0 + HALF) + " " + (FOOT - 1) + "H" + (x1 - HALF)
        + "A" + (HALF - 1) + " " + (HALF - 1) + " 0 0 0 " + (x1 - 1) + " " + mid + "Z" };
}
function arc(r, x, y) { return "A" + r + " " + r + " 0 0 1 " + x + " " + y; }
// One shoulder: how wide it is, its outer corner, how far the soft bend reaches, and how soft it is yet.
function side(v) { v = Math.max(0, v); var turn = Math.min(RADIUS, v * 0.42); return { wide: v, turn: turn, bend: Math.min(58, v - turn), soft: clamp(v / 48, 0, 1) }; }
