.pragma library
// The sums of StepStrip.qml, taken out of qi/yemi/notchosd/notchosd.js (README.md).

var STEPS = 14            // owner, 2026-12-24: 14, rising in height (A)
var STEP_MIN = 5, STEP_MAX = 22

// Lit steps for a level (0..1, may pass 1 when volume is boosted); boost: above 100%.
function steps(v) {
    var x = Math.max(0, +v || 0)
    return { lit: Math.min(STEPS, Math.round(Math.min(1, x) * STEPS)), boost: x > 1.004 }
}

// Step i (0..STEPS-1) rises from STEP_MIN to STEP_MAX pixels, left to right.
function stepHeight(i) { return Math.round(STEP_MIN + (STEP_MAX - STEP_MIN) * Math.max(0, Math.min(STEPS - 1, i)) / (STEPS - 1)) }

// The percentage grows with the level: 10 px when quiet, 17 px at 100 % and above.
function pctSize(v) { return Math.round(10 + 7 * Math.max(0, Math.min(1, +v || 0))) }

// The bounce on a change: the newest lit step springs to 1.45 (turning down: dips to 0.8); the lit steps
// behind it ripple to 1.12, 1.08 and 1.04, then stop; the rest stay still (1). `way` 1 up, -1 down.
function bouncePeak(lit, i, way) {
    if (i >= lit || lit <= 0) return 1
    var back = lit - 1 - i
    if (back === 0) return way < 0 ? 0.8 : 1.45
    return back <= 3 ? 1 + 0.04 * (4 - back) : 1
}
// The ripple runs back from the newest step, 28 ms a step.
function rippleDelay(lit, i) { return Math.max(0, lit - 1 - i) * 28 }

