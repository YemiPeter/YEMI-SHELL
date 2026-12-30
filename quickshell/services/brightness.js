.pragma library
// YEMI-Shell: what is asked of the screen's brightness and what it answers (services/Brightness.qml). tests/js/brightness.test.js.
// brightnessctl takes whole percents, and the screen has its own steps (96, 255, ...): 43 % comes back as 42.7 %. That is the same level.

function asked(v) { return Math.max(1, Math.min(100, Math.round((+v || 0) * 100))) / 100 }

// raw, max: what the screen says. want: what was asked last (below 0: nothing). The level to show.
function heard(raw, max, want) {
    var v = max > 0 ? Math.max(0, Math.min(1, raw / max)) : 0
    return want >= 0 && Math.abs(v - want) <= 1 / max + 1e-6 ? want : v
}
