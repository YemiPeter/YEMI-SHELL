.pragma library
// YEMI-Shell: the bar at the screen's edge (SidePill.qml), measured on the owner's animation (2026-12-30): a thick rounded column with a flat-topped
// fill, and a sun whose rays grow and shrink with it; at the very bottom a bite makes a moon of it. The speaker does the same with
// its waves. All numbers are the animation's own pixels: the column is 140 x 360 there.
// The sun stands beside it there; the owner wants it inside, so it is drawn smaller (INSIDE) and low in the middle (FOOT). tests/js/side.test.js.

var COLUMN = { w: 140, h: 360, r: 50, edge: 5 }
var INSIDE = 0.62                  // the sun, the moon and the speaker, to fit in the column
var FOOT = 74                      // from the column's foot to the middle of the sun
var MARK = 180                     // the sun's room, rays and all
var RAY = 10                       // how thick a line is
var DARK = 0.06                    // at or below: the moon
var CORNER = 45                    // rays, one every 45 degrees

function cl(v) { return Math.max(0, Math.min(1, +v || 0)) }

// The sun at a level: its disc's radius, where a ray ends, how long it is (never shorter than it is thick: a dot).
function sun(level) {
    var l = cl(level)
    return { core: 25 + 13 * l, end: 54 + 36 * l, ray: Math.max(RAY, 4 + 34 * l) }
}
function dark(level, was) { return cl(level) <= (was ? DARK + 0.02 : DARK) }

// The moon, m 0..1: the disc grows (from the smallest sun) and the bite comes in from the upper right. An svg path round 0,0.
var MOON = { r: 60, bite: 56, away: 32, turn: 42 }
function n(v) { return Math.round(v * 100) / 100 }
function moon(m) {
    var k = Math.max(0, m), R = 25 + (MOON.r - 25) * k, r = MOON.bite * R / MOON.r, d = (R + r) + (MOON.away * R / MOON.r - (R + r)) * Math.min(1, k)
    if (d >= R + r - 0.01) return "M" + n(-R) + ",0 A" + n(R) + "," + n(R) + " 0 1 1 " + n(R) + ",0 A" + n(R) + "," + n(R) + " 0 1 1 " + n(-R) + ",0 Z"
    var a = (R * R - r * r + d * d) / (2 * d), h = Math.sqrt(Math.max(0, R * R - a * a)), t = MOON.turn * Math.PI / 180, ux = Math.cos(t), uy = -Math.sin(t)
    var p = [a * ux - h * uy, a * uy + h * ux], q = [a * ux + h * uy, a * uy - h * ux]       // p: the lower tip, q: the upper one
    // round the outside from the lower tip to the upper one, back along the bite; past the bite's middle the edge there is its short way
    return "M" + n(p[0]) + "," + n(p[1]) + " A" + n(R) + "," + n(R) + " 0 " + (a > 0 ? 1 : 0) + " 1 " + n(q[0]) + "," + n(q[1])
        + " A" + n(r) + "," + n(r) + " 0 " + (d < a ? 1 : 0) + " 0 " + n(p[0]) + "," + n(p[1]) + " Z"
}

// The speaker's three waves, from the middle of the mark: how far out, and half of how wide it opens (degrees). A quiet one is a dot, like a ray.
var WAVES = [34, 58, 82], OPEN = 44, FROM = -8
function wave(i, level) {
    var on = cl(cl(level) * 3 - i)
    return { r: WAVES[i], half: Math.max(1, OPEN * on), on: on }
}
function arc(i, level) {
    var w = wave(i, level), t = w.half * Math.PI / 180, x = FROM + w.r * Math.cos(t), y = w.r * Math.sin(t)
    return "M" + n(x) + "," + n(-y) + " A" + w.r + "," + w.r + " 0 0 1 " + n(x) + "," + n(y)
}
