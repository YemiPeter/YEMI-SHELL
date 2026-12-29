.pragma library
// YEMI-Shell: the small bot of the closed island (owner, 2026-12-29, their picture of Halo; docs/ISLAND-PILL.md): a little face at
// one end, five dots at the other that turn into sound bars. Measured on the picture, where the island is 81 high: every number
// here is in 81sts of the island's height. The names of the expressions, the scripts and when it shows are the face's own
// (../notchface/faces.js); only the drawing is new, thick enough to be read at 21 x 15 pixels.
// Tests: tests/js/notchbot.test.js, tests/qml/notchface.sh.
.import "../barpanel/motion.js" as M
.import "../notchface/faces.js" as F

var TALL = 81, LINE = 4.4, THIN = 3;
// # filled, ~ mirrored on the right eye, @ pink (as in faces.js)
var EYES = {
    pill: "#M-5.5 -3.6a5.5 5.5 0 0 1 11 0V3.6a5.5 5.5 0 0 1-11 0Z", wide: "#M-6.5 -4.5a6.5 6.5 0 0 1 13 0V4.5a6.5 6.5 0 0 1-13 0Z",
    bead: "#M-5 0a5 5 0 1 0 10 0a5 5 0 1 0-10 0Z", slant: "~#M-6 -8.5L6 -2V3a6 6 0 0 1-12 0Z",
    arc: "M-7.3 4.8Q0 -14.6 7.3 4.8", shut: "M-7.3 -3Q0 8 7.3 -3", line: "M-6.5 0H6.5", cross: "~M-5.5 -6L5 0L-5.5 6",
    heart: "@M0 8.5C-13 -1 -7.5 -10 0 -3.5C7.5 -10 13 -1 0 8.5Z", star: "#M0 -11Q1.5 -1.5 9 0Q1.5 1.5 0 11Q-1.5 1.5 -9 0Q-1.5 -1.5 0 -11Z"
};
var MOUTHS = {
    vee: "M-3.6 -2.6Q-2.4 2.6 0 2.6Q2.4 2.6 3.6 -2.6", smile: "M-9.4 -3.6Q0 10.6 9.4 -3.6", flat: "M-5 0H5", o: "M-3 0a3 3.4 0 1 0 6 0a3 3.4 0 1 0-6 0Z",
    open: "#M-8.5 -4.5H8.5Q8 6 0 6Q-8 6-8.5 -4.5Z", frown: "M-6 3Q0 -6.5 6 3", zig: "M-7.5 2L-3.8 -2L0 2L3.8 -2L7.5 2"
};
// Where things are: the two faces of the picture, the round-eyed one and the one with lines for eyes.
var ROUND = { x: 11, y: -4.8, cheekX: 16.4, cheekY: 6.9, mouth: 10.2 }, LINES = { x: 13.2, y: -8.8, cheekX: 18.4, cheekY: 5.2, mouth: 10.2 };
// The 28 expressions of the scripts: eyes, mouth, how it moves; "" for the left eye's own: the same.
var LOOKS = {
    calm: ["pill", "vee", "tilt"], kiss: ["arc", "o", "rock"], cry: ["shut", "frown", "rock", "tear"], blank: ["pill", "flat", "glance"], cheeky: ["arc", "open", "rock"],
    uneasy: ["wide", "zig", "glance"], sly: ["slant", "vee", "tilt"], pout: ["slant", "o", "rock"], cool: ["line", "vee", "tilt"], curious: ["wide", "vee", "tilt"],
    whistle: ["arc", "o", "rock"], sob: ["shut", "open", "rock", "tear"], excited: ["arc", "open", "hop"], angry: ["slant", "frown", ""], annoyed: ["line", "flat", "glance"],
    ouch: ["cross", "zig", ""], dizzy: ["cross", "o", "rock"], smirk: ["line", "smile", "tilt"], flirty: ["pill", "smile", "tilt", "wink"], bawl: ["cross", "open", "rock", "tear"],
    happy: ["arc", "smile", "hop"], doubt: ["bead", "flat", "glance"], evil: ["slant", "smile", "rock"], royal: ["star", "vee", "tilt"], love: ["heart", "smile", "rock"],
    sleepy: ["shut", "o", "breathe"], confused: ["wide", "flat", "tilt"], star: ["star", "open", "hop"]
};
// Only a happy, smiling face blushes (the owner: "you do not need to put the blush on everything"); the rest is eyes and mouth.
var BLUSH = ["happy", "excited", "cheeky", "love", "kiss", "flirty", "star"];
var OPEN = ["pill", "wide", "bead", "slant"];          // eyes that blink
// An expression as parts: { eyes: [left, right], mouth, cheeks, blush, tear, move, side }. "left", "right": calm, looking there.
function face(id) {
    var side = id === "left" ? -1 : id === "right" ? 1 : 0, k = LOOKS[id] || LOOKS.calm, at = OPEN.indexOf(k[0]) >= 0 || k[0] === "star" || k[0] === "heart" ? ROUND : LINES;
    var eye = function (s) {
        var kind = s > 0 && k[3] === "wink" ? "arc" : k[0], l = F.lines(EYES[kind])[0];
        return { x: s * at.x, y: at.y, d: l.d, full: l.full, tone: l.tone, flip: s > 0 && EYES[kind][0] === "~", blinks: OPEN.indexOf(kind) >= 0 };
    };
    var m = F.lines(MOUTHS[k[1]])[0];
    return { eyes: [eye(-1), eye(1)], mouth: { y: at.mouth + (at === ROUND && k[1] === "smile" ? 2.4 : 0), d: m.d, full: m.full, thin: k[1] !== "smile" }, cheeks: { x: at.cheekX, y: at.cheekY }, blush: BLUSH.indexOf(id) >= 0, tear: k[3] === "tear", move: side ? "" : k[2], side: side };
}
// How it stands at `t` seconds (below 0: a still picture). x, y: moved by; turn: the head's tilt in degrees, clockwise; lid: 1 open.
function pose(f, t) {
    var v = { x: 4 * f.side, y: 0, turn: 0, lid: 1 };
    if (f.move === "tilt") v.turn = t < 0 ? 12 : M.keys(M.phase(t, 8), [[0, 12], [0.42, 12], [0.48, -12], [0.92, -12], [1, 12]]);
    if (t < 0) return v;
    if (f.move === "rock") v.turn = -5 + 10 * M.swing(t, 2.4);
    else if (f.move === "hop") v.y = 1.5 - 4 * M.swing(t, 0.8);
    else if (f.move === "breathe") v.y = -1 + 2 * M.swing(t, 3.6);
    else if (f.move === "glance") v.x = M.keys(M.phase(t, 5), [[0, 0], [0.3, 0], [0.36, -4], [0.58, -4], [0.66, 4], [0.9, 4], [1, 0]]);
    v.lid = F.lid(t);
    return v;
}
// Milliseconds until it has moved enough to be seen (a sixth of a pixel). px: pixels in one of our units.
function wait(f, t, px) {
    var a = pose(f, t);
    for (var ms = 32; ms < 1000; ms += 16) {
        var b = pose(f, t + ms / 1000);
        if (Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y), 0.3 * Math.abs(a.turn - b.turn), 9 * Math.abs(a.lid - b.lid)) * px >= 0.16) return ms;
    }
    return 1000;
}

// ── the five dots, and the sound bars they turn into ──
var DOTS = { w: 7.7, h: 12.5, step: 13.8 }, BARS = { w: 6.5, h: [18, 25, 29.5, 25, 18], step: 11.4 }, WAVE = 5;
function mix(a, b, p) { return a + (b - a) * p; }
// Dot i of five: x from the middle, w wide, h high. bars: 0 dots, 1 bars; loud: 0..1, how loud its part of the sound is;
// t: seconds, for the small wave that runs through the resting dots (below 0: none).
function dot(i, bars, loud, t) {
    var p = t < 0 ? 1 : M.phase(t, WAVE) * WAVE - 0.12 * i, lift = p > 0 && p < 0.5 ? M.swing(p, 0.5) : 0;
    return { x: (i - 2) * mix(DOTS.step, BARS.step, bars), w: mix(DOTS.w, BARS.w, bars), h: mix(DOTS.h * (1 + 0.45 * lift), BARS.h[i] * (0.38 + 0.62 * Math.max(0, Math.min(1, loud))), bars) };
}
// Milliseconds until the wave has to be drawn again: every 33 while it runs, then not before the next one.
function rest(t) { var p = M.phase(t, WAVE) * WAVE; return p < 1.05 ? 33 : Math.max(33, Math.ceil((WAVE - p) * 1000)); }

// ── where they stand ──
// The middles of the face and of the dots on an island w wide and h high. The notch: as in the picture, the face at the left end
// and the dots at the right. The capsule (the owner: not at its left and right sides): the face alone, in the middle.
function place(notch, w, h) {
    var u = h / TALL;
    return notch ? { face: 0.68 * h + 24 * u, dots: w - 0.58 * h - 32 * u, both: true } : { face: w / 2, dots: w / 2, both: false };
}
