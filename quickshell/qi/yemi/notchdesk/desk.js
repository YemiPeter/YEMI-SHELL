.pragma library
// YEMI-Shell: the bot changes the workspace (owner, 2026-12-29; docs/ISLAND-PILL.md, Workspaces). The island stands still; the number beside
// the bot, at its left, is changed by one of four tricks, picked at random: a spell, a bomb, a bump, a swallow. Several changes quickly after
// each other are one trick, and the number follows. All of it hangs on `a`, the seconds since the trick began, and `since`, those since the
// last change. Sizes are in pixels of an island 36 high. Tests: tests/js/notchdesk.test.js, tests/qml/notchdesk.sh.

var WAYS = ["spell", "bomb", "bump", "swallow"];
var HIT = { spell: 0.46, bomb: 0.48, bump: 0.34, swallow: 0.56, plain: 0.1 };      // the moment the number changes
var SHOW = 0.9, STAY = 1.75, GONE = 0.25, LEAD = 0.2, BLINK = 0.07;                // a change before SHOW joins the trick; the number stays; it goes; the bot comes first, where it was not
var LEFT = 29, TALL = 36, WIDE = 100;                                              // the number, left of the middle of the face; a long name is cut

function cl(x) { return Math.max(0, Math.min(1, x)); }
function mix(a, b, p) { return a + (b - a) * p; }
function io(x) { x = cl(x); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }
function out(x) { return 1 - Math.pow(1 - cl(x), 3); }
function inn(x) { x = cl(x); return x * x * x; }
function hump(x) { return x <= 0 || x >= 1 ? 0 : Math.sin(Math.PI * x); }

// Never the same trick twice running; asked for on every screen within a second it is the same one.
function pick(last, rnd) { var l = WAYS.filter(function (w) { return w !== last; }); return l[Math.min(l.length - 1, Math.floor(rnd * l.length))]; }
var _last = "", _at = -1e9;
function choose(want, now, rnd) {
    if (WAYS.indexOf(want) >= 0) return want;
    if (now - _at > 1000 || now < _at) _last = pick(_last, rnd);
    _at = now; return _last;
}

// What is written: a workspace's own name, or its number.
function label(id, name) { var n = String(name || "").trim(); return n !== "" ? n : String(id); }

// A change: `run` is the trick under way ({ from, to, back, way, face, held, a, since, quick }) or null. bot: the bot is on the island already.
function change(run, from, to, dir, way, bot) {
    if (run && run.a < SHOW) return { from: run.from, to: to, back: run.back, way: run.way, face: run.face, held: run.held, a: run.a, since: 0, quick: run.a >= HIT[run.way] };
    var t = run || bot ? 0 : -LEAD;
    return { from: run ? run.to : from, to: to, back: dir < 0, way: way, face: run ? mood(run.way, run.a, run.since, run.face) : "", held: run ? here(run.a, run.since, run.held) : 0, a: t, since: t, quick: false };
}
function over(since) { return since >= STAY + GONE; }
function here(a, since, held) { return Math.max(held, out(a / 0.12)) * (1 - io((since - STAY) / GONE)); }

// The bot's expression; "": the one it rests with. It blinks from the resting face into the trick and back.
var FACES = {
    spell: [[BLINK, "star"], [HIT.spell, "happy"], [1.3, ""]], bomb: [[BLINK, "evil"], [HIT.bomb, "ouch"], [0.85, "excited"], [1.6, ""]],
    bump: [[BLINK, "sly"], [0.3, "happy"], [1.2, ""]], swallow: [[BLINK, "whistle"], [0.34, "pout"], [HIT.swallow, "whistle"], [0.85, "happy"], [1.5, ""]], plain: []
};
function mood(way, a, since, face) {
    var m = face || "";
    FACES[way].forEach(function (f) { if (a >= f[0]) m = f[1]; });
    return since > STAY ? "" : m;
}
function lids(way, a) { var f = FACES[way]; return f.length ? Math.min(cl(Math.abs(a - f[0][0]) / BLINK), cl(Math.abs(a - f[f.length - 1][0]) / 0.09)) : 1; }

// How the bot stands: moved by x and y, turned, its size.
function bot(way, back, a) {
    var p = { x: 0, y: 0, turn: 0, size: 1 };
    if (way === "spell") { p.y = -3.5 * hump(a / 0.4) - 2 * hump((a - 0.55) / 0.35); p.turn = -9 * hump(a / 0.45); }
    else if (way === "bomb") { p.x = 3 * hump((a - 0.46) / 0.35); p.y = -3 * hump(a / 0.24); p.turn = -14 * hump(a / 0.26); }
    else if (way === "swallow") p.size = 1 + 0.16 * hump((a - 0.3) / 0.34);
    else if (way === "bump" && back) { p.y = -2.5 * hump((a - 0.36) / 0.3); p.size = 1 + 0.14 * hump((a - 0.36) / 0.3); }
    else if (way === "bump") { p.x = a < 0.14 ? 4 * out(a / 0.14) : a < 0.3 ? mix(4, -15, inn((a - 0.14) / 0.16)) : mix(-15, 0, io((a - 0.3) / 0.4)); p.turn = -14 * hump((a - 0.1) / 0.5); }
    return p;
}

// The number before and the number now: { x (from its place beside the bot), y, turn, size, seen }.
function old(way, back, a) {
    var p = { x: 0, y: 0, turn: 0, size: 1, seen: 1 }, k;
    if (a >= HIT[way] && !(way === "bump" && a < 0.75)) { p.seen = 0; return p; }
    if (way === "spell") { k = inn((a - 0.2) / 0.26); p.turn = 200 * k; p.size = 1 - 0.85 * k; }
    else if (way === "bomb") p.x = a > 0.32 ? 1.2 * Math.sin(a * 90) : 0;
    else if (way === "swallow") { k = io((a - 0.06) / 0.3); p.x = (LEFT - 1) * k; p.y = 4.5 * k - 5 * hump(k); p.turn = 40 * k; p.size = 1 - 0.88 * k; p.seen = 1 - cl((k - 0.85) / 0.15); }
    else if (way === "bump" && back) { k = inn((a - 0.2) / 0.24); p.x = LEFT * k; p.turn = 120 * k; p.size = 1 - 0.9 * k; p.seen = 1 - io((k - 0.45) / 0.55); }
    else if (way === "bump") { k = out((a - 0.3) / 0.4); p.x = -58 * k; p.y = -7 * hump(k); p.turn = -260 * k; p.seen = 1 - io((k - 0.45) / 0.55); }
    return p;
}
function now(way, back, a, since, quick) {
    var p = { x: 0, y: 0, turn: 0, size: 1, seen: 1 }, k = out((a - HIT[way]) / (way === "swallow" ? 0.38 : 0.3));
    if (way === "bump" && back) {              // it rolls in from the side you go to, bumps the old one over to the bot and takes its place
        var r = cl(a / 0.2); p.x = -14 - 52 * (1 - r) + 14 * io((a - 0.2) / 0.14); p.turn = -300 * (1 - r); p.seen = cl(r * 2);
    } else if (a < HIT[way]) p.seen = 0;
    else if (way === "bump") { p.x = (LEFT - 4) * (1 - k); p.turn = 120 * (1 - k); p.size = mix(0.5, 1, k); p.seen = k; }
    else if (way === "swallow") { p.x = (LEFT - 5) * (1 - k); p.y = 4.5 * (1 - k) - 4 * hump(k); p.size = mix(0.2, 1, k); }
    else { p.size = mix(0.2, 1, k); if (way === "spell") p.turn = -110 * (1 - k); }
    if (quick) { var n = 1 - out(since / 0.16); p.x += 9 * n; p.seen *= 1 - 0.8 * n; }
    return p;
}

// ── the small things: null when there is nothing. x and y from the number's place ──
var MAGIC = ["#ffe08a", "#ff9ad5", "#8fd3ff", "#c9a6ff"], FIRE = ["#ffd36a", "#ff9040", "#f4f4f6", "#ff6a4a"];
var SPARKS = 18, BITS = 17, RAYS = 8;
function spark(i, a) {                         // the spell: eight stars fly over from the bot, ten burst
    var p, an;
    if (i < 8) { p = cl((a - 0.06 - i * 0.022) / 0.26); an = i * 2.4; if (p <= 0 || p >= 1) return null;
        return { x: mix(LEFT - 11, Math.cos(an) * 5, io(p)), y: mix(-3, Math.sin(an) * 5, p) - (6 + i % 3 * 3) * hump(p), size: (2.4 + i % 3) * (1 - 0.3 * p), turn: 260 * p + i * 40, color: MAGIC[i % 4] }; }
    i -= 8; p = cl((a - 0.44 - (i % 3) * 0.03) / 0.5); an = i * 0.628 + 0.3; if (p <= 0 || p >= 1) return null;
    return { x: Math.cos(an) * (6 + 13 * out(p)), y: Math.sin(an) * (4 + 11 * out(p)), size: (3 + i % 3) * (1 - p), turn: 160 * p, color: MAGIC[i % 4] };
}
function bomb(a) { var p = cl((a - 0.1) / 0.34); return a <= 0.1 || a >= HIT.bomb ? null : { x: (LEFT - 8) * (1 - p), y: mix(-4, -1, p) - 9 * hump(p), turn: -300 * p }; }
function bit(i, a) {                           // the bang: fourteen bits, three puffs of smoke
    var p, an;
    if (i < 14) { p = cl((a - HIT.bomb) / (0.45 + i % 4 * 0.07)); an = i * 0.449 + 0.2; if (p <= 0 || p >= 1) return null;
        var w = (i % 3 + 2.2) * (1 - 0.6 * p);
        return { x: Math.cos(an) * (10 + i % 5 * 5) * out(p), y: Math.sin(an) * (8 + i % 3 * 5) * out(p) + 10 * p * p, w: w, h: i % 4 === 0 ? w * 2 : w, round: i % 2 === 1, turn: 300 * p + i * 30, color: FIRE[i % 4], seen: 1 - io((p - 0.5) / 0.5) }; }
    i -= 14; p = cl((a - HIT.bomb - 0.06) / 0.75); if (p <= 0 || p >= 1) return null;
    return { x: (i - 1) * (8 + 6 * p), y: -3 - 12 * p + i % 2 * 4, w: 7 + 9 * p, h: 7 + 9 * p, round: true, turn: 0, color: "#9a9ca6", seen: 0.3 * (1 - p) };
}
function ray(way, i, a, back) {                // the bump's five sparks, the bubble's eight drops
    var p, an;
    if (way === "bump") { p = cl((a - 0.29) / 0.22); an = Math.PI + (i - 2) * 0.5; if (i > 4 || back || p <= 0 || p >= 1) return null;
        return { x: 7 + Math.cos(an) * (5 + 11 * p), y: Math.sin(an) * (6 + 9 * p), w: 5 * (1 - p) + 1, turn: an * 180 / Math.PI, color: "#ffd36a" }; }
    p = cl((a - HIT.swallow - 0.46) / 0.24); an = i * Math.PI / 4; if (way !== "swallow" || p <= 0 || p >= 1) return null;
    return { x: Math.cos(an) * (14 + 4 * p), y: Math.sin(an) * (14 + 3 * p), w: 4 * (1 - p) + 1, turn: i * 45, color: "#cfe8ff" };
}
// A round light behind the number: the spell's glow, the bang. `size` across.
function glow(way, a) {
    var p;
    if (way === "spell") { p = cl((a - 0.4) / 0.4); return p <= 0 || p >= 1 ? null : { size: 34 * out(p), seen: 0.55 * (1 - p), color: "#d4a0ec" }; }
    p = cl((a - HIT.bomb) / 0.34); return way !== "bomb" || p <= 0 || p >= 1 ? null : { size: 38 * out(p), seen: 1 - io(p), color: p < 0.25 ? "#fff3d6" : "#ffb04a" };
}
function bubble(way, a) { var p = (a - HIT.swallow) / 0.46; return way !== "swallow" || p <= 0 || p >= 1 ? 0 : 27 * out((a - HIT.swallow) / 0.38) + 2; }
