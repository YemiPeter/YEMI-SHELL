.pragma library
// YEMI-Shell: volume and brightness: who shows a change (route: the closed island, or the bar at the screen's edge), icons, words, and the small sun.
// Plain logic for Node (tests/js/notchosd.test.js). The bar's own measures: side.js.

var ORIGIN_MS = 700          // a change this soon after the island touched the level counts as the island's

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

// A level has changed: who shows it? "island": the closed island. "side": the bar at the screen's edge. "told": the bar has shown it already.
//   told   what a control on the island last asked for: { kind, value, muted, at }; the bar followed the finger, so what the screen or the
//          speaker answers (late, a little rounded, or still on its way) is no news
//   mark   { at, channel } of island(): a control that did not say how much
//   open   the island is held open (the dashboard, a card): it does not turn into something else for a level
var HOLD_MS = 300, ECHO_MS = 5000, SAME = 0.012
function route(told, mark, open, channel, value, muted, now) {
    if (told && told.kind === kindOf(channel) && now >= told.at) {
        if (now - told.at < HOLD_MS) return "told"
        if (now - told.at < ECHO_MS && !!muted === told.muted && Math.abs(value - told.value) < SAME) return "told"
    }
    return open || fromIsland(mark.at, mark.channel, channel, now) ? "side" : "island"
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
