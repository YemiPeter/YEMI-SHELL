.pragma library
// YEMI-Shell: the light that runs once round the edge of the closed island (owner, 2026-12-29: "that silver lining will just move on the
// notch or the island ... I love it, but I don't see it that often"). It came only while a wallpaper was being applied and on the full hour;
// now it runs each time something the island had to say is over and the island is back in its own shape. Plain logic (tests/js/notchlining.test.js).

var LAP = 2600          // how long it runs, in ms (then it fades out in 0.9 s)
var SETTLE = 180        // the island stands still this long first

// What you change yourself, many times in a row, does not light it: volume, brightness, caps lock, the keyboard layout, the workspace.
var OFTEN = ["osd", "caps", "keys", "desk"]
function earns(kind) { return !!kind && OFTEN.indexOf(kind) < 0 }

// Is the outline back in its own shape? (within half a pixel)
function home(w, h, size) { return !!size && Math.abs(w - size.w) <= 0.6 && Math.abs(h - size.h) <= 0.6 }
