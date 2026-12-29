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

// From one shape to the other (the owner, 2026-12-29: "when I switch from notch to island, it doesn't morph ... I can even see the lag"): one
// clock, p: 1 the notch, 0 the capsule, and everything is worked out from it, so nothing comes after the rest. Letting go of the screen's
// edge: the small curves go in first, then it comes away from the edge and its top corners get round, while it gets narrower all the way.
var MORPH = 480;                                          // ms
function io(x) { x = Math.max(0, Math.min(1, x)); return x * x * x * (x * (6 * x - 15) + 10); }
function hang(p) { return 1 - io((0.7 - p) / 0.7); }      // 1: it hangs from the edge, 0: free of it, its corners round
function between(p, which, screenHeight) {
    var a = size("capsule", which, screenHeight), b = size("notch", which, screenHeight), e = io(p);
    function mix(k) { return a[k] + (b[k] - a[k]) * e; }
    return { w: mix("w"), h: mix("h"), r: mix("r"), top: b.top * io((p - 0.65) / 0.35), pad: mix("pad"), shape: e };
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
