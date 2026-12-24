.pragma library
// YEMI-Shell: the island's volume and brightness displays (owner, 2026-12-24). A change from the keys or
// a device (anything outside the island) morphs the island into D, a strip of 16 steps; a change made on
// the island itself brings out E, a tall pill at the screen's edge. Plain logic for Node
// (tests/js/notchosd.test.js).

var STEPS = 16
var ORIGIN_MS = 700          // a change this soon after the island touched the level counts as the island's

// Lit steps for a level (0..1, may pass 1 when volume is boosted); boost: above 100%.
function steps(v) {
    var x = Math.max(0, +v || 0)
    return { lit: Math.min(STEPS, Math.round(Math.min(1, x) * STEPS)), boost: x > 1.004 }
}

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
