.pragma library
// YEMI-Shell: the island's volume and brightness displays (owner, 2026-12-24). A change from the keys or
// a device (anything outside the island) morphs the island into D, a strip of 16 steps; a change made on
// the island itself brings out E, a tall pill at the screen's edge. Plain logic for Node
// (tests/js/notchosd.test.js).

var STEPS = 14            // owner, 2026-12-24: 14, rising in height (A)
var STEP_MIN = 5, STEP_MAX = 22
var ORIGIN_MS = 700          // a change this soon after the island touched the level counts as the island's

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

function pct(v) { return Math.round(Math.max(0, +v || 0) * 100) + "%" }

// "sink" (speakers), "source" (microphone), "light" or "brightness" (the screen).
function kindOf(channel) {
    return channel === "source" ? "mic" : (channel === "light" || channel === "brightness") ? "light" : "volume"
}

function icon(channel, v, muted) {
    var k = kindOf(channel)
    if (k === "mic") return muted ? "notch/mic-off.svg" : "notch/mic.svg"
    if (k === "light") return v < 0.34 ? "notch/moon.svg" : "notch/sun.svg"
    if (muted || v <= 0.001) return "notch/volume-x.svg"
    return v < 0.5 ? "notch/volume-1.svg" : "notch/volume-2.svg"
}

// The same icon as a glyph of the icon font, for the raised key (pop-ups look A, 2026-12-25): the key is
// filled with the accent and the glyph drawn in ink (an svg tinted dark disappears).
var GLYPHS = {
    "notch/mic-off.svg": "\u{f036d}", "notch/mic.svg": "\u{f036c}",
    "notch/volume-x.svg": "\u{f0581}", "notch/volume-1.svg": "\u{f057f}", "notch/volume-2.svg": "\u{f057e}"
};
function glyph(channel, v, muted) {
    return GLYPHS[icon(channel, v, muted)] || "";
}

function label(channel, muted) {
    var k = kindOf(channel)
    if (muted) return k === "mic" ? "Microphone off" : "Muted"
    return k === "mic" ? "Microphone" : k === "light" ? "Brightness" : "Volume"
}

// Was the change made on the island? (the island marks its own touches)
function fromIsland(markedAt, markedChannel, channel, now) {
    if (!markedAt) return false
    var same = kindOf(markedChannel) === kindOf(channel)
    return same && now - markedAt >= 0 && now - markedAt < ORIGIN_MS
}

// The brightness sun (SunGlyph.qml): how it looks at a level 0..1. Brighter: a bigger, solid core, long
// strong rays and a warm glow; dimmer: a smaller, fainter core and short faint rays, no glow.
function sunLook(level) {
    var l = Math.max(0, Math.min(1, +level || 0))
    return {
        core: 0.34 + 0.12 * l,            // the disc, as a share of the icon
        coreAlpha: 0.45 + 0.55 * l,
        rayFrom: 0.27 + 0.05 * l,         // where the rays start, from the centre
        rayLen: 0.04 + 0.13 * l,          // how long they are (inside the icon at full)
        rays: l < 0.03 ? 0 : 0.25 + 0.75 * l,
        glow: 0.5 * l * l,                // the warm glow behind it
        glowSize: 0.9 + 0.45 * l
    }
}
