.pragma library
// YEMI-Shell: the bell beside the date (owner, 2026-12-28; docs/BAR.md, step 3: "it rings the bell for the notification and changes number
// for the notifications. 1, 2, 3"): its shape, how it swings, and what it says. BarBell.qml draws it. Tests: tests/js/bell.test.js.

var GAP = 3;                        // to the date (the owner: "like a 2-3 pixel gap")
var EDGE = 8;                       // the date keeps this much empty on both sides, which is not part of its pill
function gap(design) { return design === "plain" ? GAP : GAP - EDGE; }      // a date without a pill keeps its edge
var BADGE = 14;                     // the number's height, and its width for one digit

// In a 24 x 24 box. It hangs from its top, (12, TOP); the clapper swings on its own.
var TOP = 3;
var BODY = "M12 2.6a1.5 1.5 0 0 1 1.5 1.5v.5a6 6 0 0 1 4.6 5.8v3.3c0 1.2.5 2 1.4 2.9.9.9.3 2.3-1 2.3H5.5c-1.3 0-1.9-1.4-1-2.3.9-.9 1.4-1.7 1.4-2.9v-3.3a6 6 0 0 1 4.6-5.8v-.5A1.5 1.5 0 0 1 12 2.6z";
var CLAPPER = "M9.3 20.3h5.4a2.7 2.4 0 0 1-5.4 0z";

// A ring lasts RING ms. swing: the bell's angle in degrees, to and fro and less each time. clap: how far the clapper is from its
// middle; it follows a little later and hits the other side.
var RING = 1500, FAR = 24, LATE = 70, AGAIN = 350;
function swing(ms) {
    if (ms <= 0 || ms >= RING) return 0;
    var t = ms / 1000;
    return FAR * Math.exp(-2.4 * t) * Math.sin(2 * Math.PI * 2.6 * t) * (1 - ms / RING);
}
function clap(ms) { return -3 * swing(ms - LATE) / FAR; }
// A new one while it still swings: it starts again from where it is (`from` degrees), without a jump. Not when it has only just
// begun, or ten in a row would make it shake.
function angle(ms, from) { return swing(ms) + (ms < RING ? from * Math.exp(-ms / 90) : 0); }
function again(ms, running) { return !running || ms >= AGAIN; }

function words(n) { return n === 1 ? "1 new notification" : n + " new notifications"; }
