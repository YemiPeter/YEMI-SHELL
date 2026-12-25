.pragma library
// YEMI-Shell: the island's Camera mirror, layout A (owner, 2026-12-25), rosa's camera page in the island's one
// design: one lifted card; the camera stays off until "Open camera" (rosa's privacy rule), then the mirrored
// picture with a "Camera on" dot and a row of keys: Mirror, Light (a ring light round the picture), Snapshot
// (saved to Pictures) and Stop. Plain logic here so Node can test it (tests/js/notchcamera.test.js).

var WIDTH = 520;
var HEIGHT = 300;
var MARGIN = 44;
var PICTURE_H = 170;     // the picture inside the card; the keys sit under it
var RING = 10;           // the ring light's width round the picture

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

function pad(n) { return n < 10 ? "0" + n : "" + n; }
// A snapshot's file: "<home>/Pictures/Camera mirror 2026-12-25 17-41-08.jpg".
function snapshotPath(home, d) {
    var t = d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + " "
          + pad(d.getHours()) + "-" + pad(d.getMinutes()) + "-" + pad(d.getSeconds());
    return String(home || "").replace(/\/+$/, "") + "/Pictures/Camera mirror " + t + ".jpg";
}
// The file name alone, for the "Saved" line.
function fileName(path) { var p = String(path || "").split("/"); return p[p.length - 1]; }

// What the card says when there is no picture: no camera, a camera error, or still starting.
function problemText(cameras, error) {
    if (!(cameras > 0)) return "No camera connected";
    return error ? String(error) : "";
}
