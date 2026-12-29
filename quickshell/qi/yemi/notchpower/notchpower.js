.pragma library
// YEMI-Shell: the island's power messages. Charging and low battery share one layout, the owner's picture (2026-12-29,
// docs/ISLAND-PILL.md): the battery at the left, the words, the percentage at the right (drawn and flipped in by ../notchflip).
// A falling battery speaks at the levels picked in Settings (LEVELS), and at 5 % the message stays until the laptop is plugged in. Plain logic for
// Node (tests/js/notchpower.test.js).

// The levels that can be picked (owner, 2026-12-29: "20%, 50% to indicate low battery or mid battery"), and those that are at first. Above LOW
// it is a mid battery: no warning, only news. 5 % is always there: it is the last call.
var LEVELS = [80, 50, 30, 20, 10, 5], STEPS = [50, 20, 10, 5], LOW = 20, LAST = 5
function levels(saved) { var s = saved && saved.length !== undefined ? saved : STEPS; return LEVELS.filter(function (l) { return l === LAST || Array.prototype.indexOf.call(s, l) >= 0 }) }
function toggled(saved, level) { var on = levels(saved); return level === LAST ? on : LEVELS.filter(function (l) { return (on.indexOf(l) >= 0) !== (l === level) }) }

// Which level the battery is in: the lowest picked one it has reached, or 0 (none: high enough, plugged in, no battery).
function lowStep(pct, plugged, present, picked) {
    if (!present || plugged) return 0
    var p = Math.round(+pct || 0), l = levels(picked)
    for (var i = l.length - 1; i >= 0; i--) if (p <= l[i]) return l[i]
    return 0
}
function levelWord(l) { return l === LAST ? "Last call: always on, and it stays until you plug in" : l <= LOW ? "Low battery" : l === 50 ? "Half" : l > 50 ? "Still plenty" : "Getting lower"; }
function levelsLine(saved) { return levels(saved).map(function (l) { return l + "%"; }).join(", "); }
function isLow(step) { return step > 0 && step <= LOW }

// Warn when the battery reaches a step lower than the last one warned about (each step once per
// discharge; plugging in starts over).
function shouldWarn(warned, step) { return step > 0 && (warned === 0 || step < warned) }
// A mid level is news only when the battery came down to it: not when the charger goes out below it, nor when the shell starts there, nor
// when the level is picked in Settings long after it was passed. from: the percentage this discharge began with; pct: now.
function speaks(warned, step, from, pct) { return shouldWarn(warned, step) && (isLow(step) || from > step && pct > step - 3) }

function timeText(sec) {
    var m = Math.round((+sec || 0) / 60)
    return !(m > 0) ? "" : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
}

// What the island says: { title, sub, value, level 0..1, bolt, tone (../notchflip/flip.js TONES), mood (the bot's) }. kind: "power" or "low";
// b: { pct, plugged, full, step, toFull, toEmpty } (seconds, 0: not known yet). Plugged in goes first: the charger is the answer to a low one.
function message(kind, b) {
    var m = { value: b.pct + "%", level: Math.max(0, Math.min(1, b.pct / 100)), bolt: b.plugged, tone: "charge", mood: "excited" }, left
    if (b.plugged) { left = timeText(b.toFull); m.title = b.full ? "Fully Charged" : "Charging"; m.sub = b.full ? "You can unplug" : left ? "Full in " + left : "Plugged in" }
    else if (kind === "low" && b.step > LOW) { left = timeText(b.toEmpty); m.tone = "mid"; m.mood = "calm"; m.title = b.step === 50 ? "Half Battery" : b.step + "% Battery"; m.sub = left ? left + " left" : "On battery" }
    else if (kind === "low") { m.tone = "low"; m.mood = "uneasy"; m.title = "Low Battery"; m.sub = b.step === 5 ? "Plug in now" : "Plug in soon" }
    else { m.tone = "plain"; m.mood = "calm"; m.title = ""; m.sub = "" }      // the charger out: no words, only the percentage (the owner, 2026-12-29)
    return m
}
var CHARGE_MS = 3300                      // how long the charger's message has the island, going in, out or full

// The safety net (owner, 2026-12-25): when a warning at 10 % or 5 % is ignored for AUTO_SAVER_MS, power saver turns on by
// itself; never while plugged in, when it is already on, or once the owner chose a mode in this discharge: their choice wins.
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
