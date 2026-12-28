.pragma library
// YEMI-Shell: the water in the battery (owner, 2026-12-28: "it should flow like water", "let it follow physics"; docs/BAR.md).
// Gravity keeps the surface level, waves run along it and bounce off the walls, bubbles float up and pop, the drops they
// throw fall back in. While it charges the cell rocks a little and bubbles rise; unplugged it settles flat and stops.
// The water's height is the battery's level and its amount never changes with the waves (their mean is taken out).
// Lengths are the drawing's pixels, y down. Tests: tests/js/water.test.js.

var N = 72;                    // columns across
var SPEED2 = 7000;             // wave speed squared, columns per second
var SPREAD = 14, DRAG = 0.9;   // how waves lose height
var STEP = 1 / 120;            // one step of time, seconds

// k: the size of things (bubbles, rocking) for a cell this high; 1 is the card's cell.
function make(w, h, level) {
    var s = { w: w, h: h, k: h / 96, top: 0, y: [], v: [], bubbles: [], drops: [], t: 0, next: 0, spare: 0, last: 0, rand: Math.random };
    for (var i = 0; i < N; i++) { s.y.push(0); s.v.push(0); }
    setLevel(s, level);
    s.last = s.top;
    return s;
}
// level 0..1: the surface stands that high. Always a little air above it, so there is room for a wave, and a little water.
function setLevel(s, level) {
    var f = Math.max(0, Math.min(1, +level || 0));
    s.top = Math.max(s.h * 0.1, Math.min(s.h * 0.94, s.h * (1 - f)));
}
function most(s) { return Math.max(1, Math.min(s.top, s.h - s.top) * 0.92); }     // a wave never leaves the cell, nor bares its floor
function tilt(s, f) { for (var i = 0; i < N; i++) s.y[i] = (i / (N - 1) - 0.5) * most(s) * f; }
// Push the surface down at u (0..1 across) with force f, over a width `wide`.
function push(s, u, f, wide) { for (var i = 0; i < N; i++) { var d = (i / (N - 1) - u) / wide; s.v[i] += f * Math.exp(-d * d); } }
function at(s, x) { return s.top + s.y[Math.max(0, Math.min(N - 1, Math.round(x / s.w * (N - 1))))]; }

function step(s, dt, plugged) {
    var y = s.y, v = s.v, k = s.k, i, a = [];
    s.t += dt;
    var lean = plugged ? (Math.sin(s.t * 2.3) + 0.8 * Math.sin(s.t * 3.7 + 1)) * 120 * k : 0;
    for (i = 0; i < N; i++) {
        var l = Math.max(0, i - 1), r = Math.min(N - 1, i + 1);
        a.push(SPEED2 * (y[l] + y[r] - 2 * y[i]) + SPREAD * (v[l] + v[r] - 2 * v[i]) - DRAG * v[i] + lean * (i / (N - 1) - 0.5));
    }
    var sum = 0;
    for (i = 0; i < N; i++) { v[i] += a[i] * dt; y[i] += v[i] * dt; sum += y[i]; }
    var lim = most(s);
    for (i = 0; i < N; i++) { y[i] -= sum / N; if (Math.abs(y[i]) > lim) { y[i] = y[i] < 0 ? -lim : lim; v[i] *= 0.5; } }

    if (plugged && s.t > s.next) {
        s.next = s.t + 0.1 + s.rand() * 0.22;
        s.bubbles.push({ x: (0.05 + s.rand() * 0.9) * s.w, y: s.h + 3, r: (1.2 + s.rand() * 2.8) * Math.max(0.55, k), v: 0, s: s.rand() * 6 });
    }
    s.bubbles = s.bubbles.filter(function (b) {
        b.v += (150 * k - b.v * (5.5 - b.r / k * 0.7)) * dt; b.y -= b.v * dt; b.s += dt * 7; b.x += Math.sin(b.s) * 5 * k * dt;
        if (b.y - b.r > at(s, b.x)) return true;
        push(s, b.x / s.w, -b.r * 11, 0.022);                               // it pops: a ring on the surface...
        if (b.r > 2.2 * k) for (var q = -1; q < 2; q += 2)                  // ...and a big one throws two drops
            s.drops.push({ x: b.x, y: at(s, b.x) - 1, vx: q * (8 + s.rand() * 16) * k, vy: -(38 + s.rand() * 34) * k, r: Math.max(0.6, b.r * 0.32) });
        return false;
    });
    s.drops = s.drops.filter(function (d) {
        d.vy += 260 * k * dt; d.x += d.vx * dt; d.y += d.vy * dt;
        if (d.x < d.r || d.x > s.w - d.r) { d.vx *= -0.5; d.x = Math.max(d.r, Math.min(s.w - d.r, d.x)); }
        if (d.vy < 0 || d.y < at(s, d.x)) return true;
        push(s, d.x / s.w, d.r * d.vy * 0.22, 0.018);
        return false;
    });
}
// Move on by `ms` in steps of 1/120 s (a long gap is not caught up: at most 50 ms).
function run(s, ms, plugged) {
    s.spare = Math.min(0.05, s.spare + Math.max(0, ms) / 1000);
    while (s.spare >= STEP) { step(s, STEP, plugged); s.spare -= STEP; }
}
// Flat and empty of bubbles: nothing left to move.
function settled(s) {
    if (s.bubbles.length || s.drops.length) return false;
    for (var i = 0; i < N; i++) if (Math.abs(s.y[i]) >= 0.04 || Math.abs(s.v[i]) * 0.1 >= 0.04) return false;
    return true;
}
function still(s) { for (var i = 0; i < N; i++) { s.y[i] = 0; s.v[i] = 0; } s.bubbles = []; s.drops = []; }

// The colours: greens while it charges, calmer greens on battery, and warnings when it runs low (notchcontrols.js batteryTint).
function colours(pct, charging) {
    if (charging) return { back: "#8096f078", body: ["#8df06f", "#35c255", "#14793a"], line: "#e6ffb0", rim: "#b9f7a0" };
    if (pct <= 10) return { back: "#73c85a5a", body: ["#ff8f8f", "#d64545", "#7a1c1c"], line: "#ffd9d9", rim: "" };
    if (pct <= 20) return { back: "#73c89a5a", body: ["#ffc27a", "#e08a2e", "#7a4512"], line: "#ffeccf", rim: "" };
    return { back: "#735abe6e", body: ["#58c96b", "#2a9c4b", "#125f31"], line: "#e6ffb0", rim: "" };
}
