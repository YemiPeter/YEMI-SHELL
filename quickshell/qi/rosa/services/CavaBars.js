// YEMI-Shell: folds the shell's cava frame (any number of bars, 0..max) into rosa's bar count
// (0..1), and rosa's easing. Used by rosa/services/Cava.qml; tests/js/rosa-cava.test.js.
.pragma library

function zeros(n) { var out = []; for (var i = 0; i < n; i++) out.push(0); return out; }

function fold(points, n, max) {
    var out = zeros(n);
    var len = points ? points.length : 0;
    if (!len) return out;
    for (var i = 0; i < n; i++) {
        var a = Math.floor(i * len / n), b = Math.max(a + 1, Math.floor((i + 1) * len / n));
        var sum = 0;
        for (var j = a; j < b; j++) sum += Number(points[j]) || 0;
        var v = sum / (b - a) / max;
        out[i] = v > 0 ? (v < 1 ? v : 1) : 0;
    }
    return out;
}

function ease(prev, next, follow) {
    var out = [];
    for (var i = 0; i < next.length; i++) {
        var p = prev && prev[i] !== undefined ? prev[i] : 0;
        out.push(p + (next[i] - p) * follow);
    }
    return out;
}
