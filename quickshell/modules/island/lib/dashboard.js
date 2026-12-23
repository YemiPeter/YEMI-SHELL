// The island dashboard (docs/ISLAND-DASHBOARD.md): sizes and the notch shape. Pure logic, tested in
// tests/js/island-dashboard.test.js.
.pragma library

// The open dashboard, at uiScale 1 (the NotchBar reference is about 46% of the screen wide and 41%
// tall; this is that on a 1920x1080 screen, a little shorter).
var WIDTH = 860;
var HEIGHT = 400;
// Rounded bottom corners, and the concave shoulders where the island meets the top edge.
var RADIUS = 30;
var SHOULDER = 14;
// The top row.
var HEADER = 30;

function size(u) {
    var k = u > 0 ? u : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

function px(v, u) {
    return Math.round(v * (u > 0 ? u : 1));
}

// One colour channel set blended toward solid black by f (0 = the island's own colour, 1 = black).
// The dashboard is solid black; the resting island keeps its own fill.
function towardBlack(c, f) {
    var k = Math.max(0, Math.min(1, f));
    return { r: c.r * (1 - k), g: c.g * (1 - k), b: c.b * (1 - k), a: c.a + (1 - c.a) * k };
}

// The left shoulder as SVG path data, in a box `r` wide and tall placed just left of the island's
// top-left corner: black fills the top-right of the box, cut by a quarter circle centred on the
// box's bottom-left, so the screen edge curves smoothly into the island's side. The right shoulder
// is the same shape mirrored.
function shoulderPath(r, left) {
    if (left)
        return "M0 0 L" + r + " 0 L" + r + " " + r + " A" + r + " " + r + " 0 0 0 0 0 Z";
    return "M" + r + " 0 L0 0 L0 " + r + " A" + r + " " + r + " 0 0 1 " + r + " 0 Z";
}

// Battery pill text: "57%", or "" when there is no battery.
function batteryLabel(available, percent) {
    if (!available) return "";
    var p = Math.max(0, Math.min(100, Math.round(Number(percent) || 0)));
    return p + "%";
}
