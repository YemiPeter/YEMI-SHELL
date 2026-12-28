.pragma library
// YEMI-Shell: the island's power displays (owner's design, 2026-12-24). Plugging in, unplugging and full
// show the split notch (the percentage left of the camera, the owner's bar battery on the right, with
// its charging animation); a falling battery warns at 20, 10 and 5 %, louder each time, and at 5 % the
// card stays until the laptop is plugged in. Plain logic for Node (tests/js/notchpower.test.js).

var STEPS = [20, 10, 5]

// Which warning step the battery is in: 20, 10, 5, or 0 (none: high enough, plugged in, no battery).
function lowStep(pct, plugged, present) {
    if (!present || plugged) return 0
    var p = Math.round(+pct || 0)
    for (var i = STEPS.length - 1; i >= 0; i--) if (p <= STEPS[i]) return STEPS[i]
    return 0
}

// Warn when the battery reaches a step lower than the last one warned about (each step once per
// discharge; plugging in starts over).
function shouldWarn(warned, step) { return step > 0 && (warned === 0 || step < warned) }

function minutesText(sec) {
    var m = Math.round((+sec || 0) / 60)
    if (!(m > 0)) return ""
    return m >= 60 ? "About " + Math.floor(m / 60) + "h " + (m % 60) + "m left" : "About " + m + " min left"
}

// The low card's words for a step.
function lowText(step, timeLeftSec) {
    var left = minutesText(timeLeftSec)
    if (step === 5) return { title: "Battery critical", sub: "Save your work · plug in now", saver: true, stays: true }
    if (step === 10) return { title: "Battery low", sub: left || "Plug in soon", saver: true, stays: false }
    return { title: "Battery low", sub: (left ? left + " · " : "") + "plug in soon", saver: false, stays: false }
}

// The safety net (owner, 2026-12-25): when a warning offering the Saver key (10 % and 5 %) is ignored for
// AUTO_SAVER_MS, power saver turns on by itself; never while plugged in, when it is already on, or once the
// owner tapped Saver (on or off) in this discharge: their choice wins.
var AUTO_SAVER_MS = 30000
function autoSaver(step, plugged, saving, chose) {
    return (step === 10 || step === 5) && !plugged && !saving && !chose
}

// How long a warning stays (ms); 5 % stays until plugged in (0).
function lowLife(step) { return step === 5 ? 0 : step === 10 ? 6000 : 4000 }

// The owner's bar battery colours (modules/bar/components/Battery.qml): teal while plugged in, red at
// 15 % and below, amber at 25 % and below, else cream.
var TEAL = "#2dd4bf", TEAL_LIQUID = "#5eead4", AMBER = "#f59e0b", RED = "#ef4444"
function batteryTone(pct, plugged) {
    if (plugged) return "teal"
    var p = Math.round(+pct || 0)
    return p <= 15 ? "red" : p <= 25 ? "amber" : "cream"
}

// How that battery moves while it charges, at a moment t (seconds), for a place that draws it picture by picture (the bar,
// qi/yemi/bar/BarBattery.qml): the shine crosses the level, from -0.3 to 1.3 of it, in 1.2 s and rests 0.4 s; the bolt beats
// between 1 and 1.2 every 0.8 s. Both start over every ROUND seconds.
var ROUND = 1.6
function shine(t) { var at = (t % ROUND) / 1.2; return at >= 1 ? 1.3 : -0.3 + 0.8 * (1 - Math.cos(Math.PI * at)) }
function beat(t) { var at = (t % 0.8) / 0.4; return at < 1 ? 1.2 - 0.2 * Math.pow(1 - at, 3) : 1.2 - 0.2 * Math.pow(at - 1, 3) }
