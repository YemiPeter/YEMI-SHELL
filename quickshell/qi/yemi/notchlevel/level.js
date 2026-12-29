.pragma library
// YEMI-Shell: volume and brightness on the closed island, with the bot (owner, 2026-12-29; docs/ISLAND-PILL.md, Volume and brightness). The
// island keeps its size: what and how much at the left, a strip in the middle, the bot at the right. Two ways to move it:
//   straw   the normal one: a fluid in the strip and a straw to the bot. Up: it drinks and the fluid comes. Down: it blows it back.
//   toss    the light one: a press up, the bot throws one drop in; a press down, one comes out and it eats it. Nothing moves in between.
// The light one is for a computer that saves power, and for somebody who turned the animations down (easy). Sizes are in pixels of an island
// 36 high; `since` is the seconds since the last press. Tests: tests/js/notchlevel.test.js, tests/qml/notchlevel.sh.

var TALL = 36, COME = 0.3, GO = 0.42, CUT = 180;           // seconds to come and to go; ms when something else takes the island
var LOW = 20;                                              // the battery, as the low battery message (notchpower.js)
var FLY = 0.24, LAND = 0.17, GAP = 0.09, DROPS = 6;        // a drop flies, the level follows when it lands; held keys throw no faster than this
var BUSY = 0.55;                                           // the bot is at work this long after a press

function cl(x) { return Math.max(0, Math.min(1, x)); }
function mix(a, b, p) { return a + (b - a) * p; }
function io(x) { x = cl(x); return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }
function out(x) { return 1 - Math.pow(1 - cl(x), 3); }
function hump(x) { return x <= 0 || x >= 1 ? 0 : Math.sin(Math.PI * x); }

// ── which one ──
// c: { saver: power saving is on, battery: a battery there and not plugged in, pct, speed: the animation duration in Settings (1 as it
// comes), loops: its looping effects }
function easy(c) { return !!c.saver || (!!c.battery && c.pct <= LOW) || c.speed < 0.995 || c.loops === false; }
function way(c) { return easy(c) ? "toss" : "straw"; }

// ── where things are ── mid: the middle of the bot's face; bot: there is one
function room(notch, wide, mid, bot, style) {
    var from = mix(69, 78, cl(notch));
    return { from: from, to: bot ? mid - (style === "straw" ? 27 : 24) : wide - 16 };
}
// there, and going again (left: seconds since it was told to go, below 0: not yet)
function here(a, left, held) { return Math.max(held || 0, out(a / COME)) * (1 - io(left / (GO * 0.72))); }
function over(left) { return left >= GO; }

// ── the level ──
// One step of `dt` seconds towards the new one; at the end it is exactly there.
function follow(shown, target, dt) { var n = shown + (target - shown) * (1 - Math.exp(-dt * 13)); return Math.abs(target - n) < 0.002 ? target : n; }
// The front of the fluid leans with the speed (of the whole strip in a second) and swings a little after a press.
function lean(speed, dir, since, free) {
    var swing = since > 2 ? 0 : dir * Math.exp(-since * 3.2) * Math.sin(since * 15);
    return Math.max(-9, Math.min(9, 5 * swing + 6 * speed)) * cl(free / 14);
}
// The bubbles in the fluid: where (0 to 1 along it) and how strong.
function bubble(i, t, level) { var v = i * 0.37 + t * 0.16 + level * 1.6, p = v - Math.floor(v); return { p: p, y: 5.4 - 2 * Math.sin(t * 3 + i), size: 1.4 + i % 3 * 0.5, seen: 0.55 * Math.min(1, 4 * p, 5 * (1 - p)) }; }
// Blown back: rings of air from the straw to the fluid.
function air(i, t, dir, since) { if (dir >= 0 || since >= BUSY) return null; var v = t * 2.3 + i / 6, p = v - Math.floor(v); return { p: p, y: 2 * Math.sin(i * 2 + p * 9), size: 3.4 - p, seen: (1 - p) * cl((BUSY - since) / 0.15) }; }

// ── the drops ── a list of { at, dir, to }: when it was thrown, which way, the level it brings
function thrown(drops, now, dir, to) {
    var l = drops.filter(function (d) { return now - d.at < FLY; }), last = l[l.length - 1];
    if (last && last.dir === dir && now - last.at < GAP) return l.slice(0, -1).concat([{ at: last.at, dir: dir, to: to }]);
    return l.concat([{ at: now, dir: dir, to: to }]).slice(-DROPS);
}
// What the strip goes to: up, only what has landed; down, it leaves at once.
function landed(drops, now, before, target) {
    var v = target;
    for (var i = drops.length - 1; i >= 0; i--) if (drops[i].dir > 0 && now - drops[i].at < LAND) v = i > 0 ? drops[i - 1].to : before; else break;
    return v;
}
function drop(d, now, front, mouth) {
    var p = d ? (now - d.at) / FLY : 1; if (p < 0 || p >= 1) return null;
    var q = d.dir > 0 ? p : 1 - p;
    return { x: mix(mouth, front, q), y: 2 * (1 - q) - 9 * hump(p), size: 0.7 + 0.5 * hump(p), turn: 200 * p };
}
function splash(i, dir, since) {               // six small ones where it lands
    var p = cl((since - LAND) / 0.32), an = -Math.PI / 2 + (i - 2.5) * 0.42; if (dir <= 0 || p <= 0 || p >= 1) return null;
    return { x: Math.cos(an) * 13 * out(p), y: -3 + Math.sin(an) * 9 * out(p) + 9 * p * p, size: 2.4 * (1 - p) + 0.8 };
}

// ── the bot ──
function mood(style, dir, since, level, muted) {
    if (muted || level < 0.005) return "sleepy";
    if (since < BUSY && dir !== 0) return dir > 0 ? (style === "straw" ? "whistle" : "excited") : style === "straw" ? "pout" : "whistle";
    return level > 0.95 ? (style === "straw" ? "happy" : "star") : style === "straw" ? "calm" : "happy";
}
function bot(style, dir, since) {
    var p = { x: 0, y: 0, turn: 0, size: 1 };
    if (style === "straw") { var k = hump(since / 0.5); p.x = 1.5 * dir * k; p.size = dir > 0 ? 1 - 0.1 * k : 1 + 0.12 * k; }
    else { var h = hump(since / 0.19); p.y = -(dir > 0 ? 2.4 : 1.2) * h; p.turn = -13 * dir * h; if (dir < 0) p.size = 1 + 0.14 * hump((since - 0.1) / 0.24); }
    return p;
}

// Does anything still move? The straw's fluid lives as long as it is there; the toss is a still picture between two presses.
function moves(style, a, since, left, settled) { return style === "straw" || a < COME + 0.04 || left >= 0 || since < BUSY + 0.05 || !settled; }
// What is written.
function amount(level, muted) { return muted ? "Off" : String(Math.round(Math.max(0, level) * 100)); }
