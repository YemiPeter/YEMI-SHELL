.pragma library
// YEMI-Shell: how the pictures of the bar's controls move (docs/BAR.md). Everything is a function of `t`, the seconds since
// the panel opened, so one clock drives them all and none runs while the panel is closed. The numbers are the drawing's.
// Tests: tests/js/barmotion.test.js.

// Where a loop of `period` seconds is, 0..1. start: how far in it begins.
function phase(t, period, start) { var p = (t / period + (start || 0)) % 1; return p < 0 ? p + 1 : p; }
// 0, up to 1 in the middle, back to 0: floating, dimming, tilting.
function swing(t, period, start) { return 0.5 - 0.5 * Math.cos(2 * Math.PI * phase(t, period, start)); }
function smooth(p) { return p * p * (3 - 2 * p); }
function out(p) { return 1 - (1 - p) * (1 - p); }
// Keyframes [[0, a], [0.45, b], [1, c]]: eased between each two.
function keys(p, k) {
    for (var i = 1; i < k.length; i++) if (p <= k[i][0]) {
        var a = k[i - 1], b = k[i];
        return a[1] + (b[1] - a[1]) * smooth((p - a[0]) / (b[0] - a[0]));
    }
    return k[k.length - 1][1];
}

function wave(p) { var e = out(p); return { scale: 0.3 + 1.15 * e, opacity: 0.9 * (1 - e) }; }            // a ring sent out by the Wi-Fi hub
function ring(p) { var e = out(p); return { scale: 0.72 + 0.63 * e, opacity: 0.75 * (1 - e) }; }           // a ring round a device
function note(p) {                                                                                          // a music note or a "z" rising
    return { x: keys(p, [[0, 0], [0.6, 7], [1, -2]]), y: 10 - 40 * p, scale: keys(p, [[0, 0.6], [0.25, 1], [1, 1]]),
             turn: keys(p, [[0, 0], [0.6, 10], [1, -10]]), opacity: keys(p, [[0, 0], [0.25, 1], [0.6, 0.9], [1, 0]]) };
}
function twinkle(p) { return { scale: keys(p, [[0, 1.25], [0.45, 0.45], [0.7, 0.8], [1, 1.25]]), opacity: keys(p, [[0, 1], [0.45, 0.1], [0.7, 0.6], [1, 1]]) }; }
function steam(p) { return { y: 8 - 17 * p, opacity: keys(p, [[0, 0], [0.45, 1], [1, 0]]) }; }
function shoot(p) { return { x: p < 0.6 ? 0 : 110 * out(Math.min(1, (p - 0.6) / 0.22)), opacity: p < 0.6 ? 0 : keys((p - 0.6) / 0.22, [[0, 0], [0.27, 1], [1, 0]]) }; }
function hop(p) { return { y: keys(p, [[0, 0], [0.4, -5], [1, 0]]), scale: keys(p, [[0, 1], [0.4, 1.1], [1, 1]]) }; }
// The bar's bouncy icons (owner, 2026-12-28: "Wi-Fi connected, Wi-Fi bounces, springs up"; Spring.qml). p: 0..1.
// spring: 0 to 1, a quarter too far, back, and still. leave: 1, swells first, then gone.
function spring(p) { return p <= 0 ? 0 : p >= 1 ? 1 : 1 - Math.exp(-4.5 * p) * Math.cos(3.2 * Math.PI * p); }
function leave(p) { return keys(Math.max(0, Math.min(1, p)), [[0, 1], [0.35, 1.25], [1, 0]]); }
// from where it is now to where it goes, so a change in the middle of another never jumps
function bounce(from, to, p) { return to >= from ? from + (to - from) * spring(p) : to + (from - to) * leave(p); }
function dip(t, ms, start) { return 1 - 0.38 * swing(t, ms / 1000, start); }                                 // a bar of the sound wave

// A CSS gradient's line at `deg` across w x h, as Qt's x1, y1, x2, y2.
function slope(w, h, deg) {
    var a = deg * Math.PI / 180, dx = Math.sin(a), dy = -Math.cos(a), half = (Math.abs(w * dx) + Math.abs(h * dy)) / 2;
    return { x1: w / 2 - dx * half, y1: h / 2 - dy * half, x2: w / 2 + dx * half, y2: h / 2 + dy * half };
}
// The curves of the drawing's movements, for Easing.BezierSpline.
var POP = [0.3, 1.35, 0.5, 1, 1, 1], ZOOM = [0.25, 1.2, 0.4, 1, 1, 1], GROW = [0.3, 1.25, 0.5, 1, 1, 1],
    RISE = [0.3, 1.4, 0.5, 1, 1, 1], PRESS = [0.3, 1.6, 0.5, 1, 1, 1], IN = [0.25, 1.1, 0.4, 1, 1, 1], MOVE = [0.3, 1.3, 0.5, 1, 1, 1];
