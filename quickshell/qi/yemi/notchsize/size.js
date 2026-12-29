.pragma library
// YEMI-Shell: the exact size of the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md): "a specific height and width ...
// it cannot be changed, cannot be modified". Two shapes, two sizes each, worked out from the screen and from nothing else: no
// setting changes them. Only the dashboard's size is the person's own. Pop-ups may be larger, never smaller.
// The proportions are measured on the owner's pictures; on a 1920 x 1080 screen they give
//   notch    356 x 36 small, 440 x 97 middle        capsule  196 x 36 small, 344 x 78 middle
// Tests: tests/js/notchsize.test.js, tests/qml/notchsize.sh.

// Height: a thirtieth of the screen, as a Mac's own notch. Never too low to read, never higher than the strip the bar keeps free.
var PART = 30, LOW = 30, HIGH = 44;
function height(screenHeight) { return Math.max(LOW, Math.min(HIGH, Math.round((+screenHeight || 1080) / PART))); }

// In heights: w wide, h high, r the round of the corners, top the small curve that runs out into the screen's edge, pad what
// stays free at each end. A capsule's ends are always half circles.
var SHAPES = {
    notch:   { small: { w: 9.89, h: 1, r: 0.39, top: 0.17, pad: 0.42 }, mid: { w: 12.22, h: 2.69, r: 0.61, top: 0.17, pad: 0.44 } },
    capsule: { small: { w: 5.44, h: 1, r: 0.5,  top: 0,    pad: 0.31 }, mid: { w: 9.56,  h: 2.17, r: 1.085, top: 0,   pad: 0.47 } }
};
function even(n) { return 2 * Math.round(n / 2); }        // an even width stays sharp in the middle of the screen
function size(shape, which, screenHeight) {
    var H = height(screenHeight), notch = shape === "notch", s = SHAPES[notch ? "notch" : "capsule"][which === "mid" ? "mid" : "small"];
    var h = Math.round(s.h * H);
    return { w: even(s.w * H), h: h, r: notch ? Math.round(s.r * H) : h / 2, top: Math.round(s.top * H), pad: Math.round(s.pad * H) };
}

// How wide the closed island is. message: a pop-up or a strip has it, which may take the room it asks for.
function width(small, message, wanted) { return message ? Math.max(small.w, wanted) : small.w; }
// What is in it is made smaller when it does not fit, never cut.
function fit(small, content) { var room = small.w - 2 * small.pad; return content > room ? room / content : 1; }
// The corner on the way from closed (open 0) to a pop-up's own (open 1).
function corner(small, notch, bodyHeight, own, open) {
    var from = notch ? Math.min(small.r, bodyHeight / 2) : bodyHeight / 2;
    return from + (own - from) * Math.max(0, Math.min(1, open));
}
