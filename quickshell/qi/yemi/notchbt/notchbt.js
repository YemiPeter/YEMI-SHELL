.pragma library
// YEMI-Shell: the island's Bluetooth strip (owner's design, 2026-12-24: "design 1's look, design 2's
// detail"). A device connecting or leaving: the slim split notch, its icon, its name and "Connected" /
// "Disconnected" on the left, the owner's bar battery and the % on the right; earbuds that report each part
// show Left, Right and Case side by side. Plain logic for Node (tests/js/notchbt.test.js).

// The device's icon (Material Design Icons), from BlueZ's icon name (audio-headset, input-mouse...).
function iconFor(kind) {
    var i = String(kind || "").toLowerCase()
    if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0 || i.indexOf("earbud") >= 0) return "󰋋"
    if (i.indexOf("mouse") >= 0) return "󰍽"
    if (i.indexOf("keyboard") >= 0) return "󰌌"
    if (i.indexOf("gaming") >= 0 || i.indexOf("joystick") >= 0) return "󰊴"
    if (i.indexOf("phone") >= 0) return "󰏲"
    if (i.indexOf("watch") >= 0) return "󰖉"
    if (i.indexOf("audio") >= 0 || i.indexOf("speaker") >= 0) return "󰓃"
    if (i.indexOf("computer") >= 0 || i.indexOf("laptop") >= 0) return "󰌢"
    return "󰂯"
}

// One device as the strip shows it: {address, name, kind, battery (0..1, or -1), parts [{tag, level}]}.
function info(address, name, kind, batteryAvailable, battery, parts) {
    return { address: String(address || ""), name: String(name || address || "Device"), kind: String(kind || ""),
             battery: batteryAvailable && battery >= 0 ? Math.max(0, Math.min(1, +battery)) : -1,
             parts: (parts || []).filter(function (p) { return p && p.tag && p.level >= 0 }) }
}

// Earbud parts written as "L:0.82,R:0.79,Case:0.15" (the test hook; and any source that knows them).
function parseParts(text) {
    return String(text || "").split(",").map(function (s) {
        var kv = s.split(":")
        var v = parseFloat(kv[1])
        return kv.length === 2 && kv[0].trim() && !isNaN(v) ? { tag: kv[0].trim(), level: Math.max(0, Math.min(1, v)) } : null
    }).filter(function (p) { return p })
}

// What changed between two connected lists ([{address...}]): the devices added and removed.
function diff(before, after) {
    var b = {}, a = {}
    ;(before || []).forEach(function (d) { b[d.address] = d })
    ;(after || []).forEach(function (d) { a[d.address] = d })
    return { added: (after || []).filter(function (d) { return !b[d.address] }),
             removed: (before || []).filter(function (d) { return !a[d.address] }) }
}

// The strip's width: wider for earbud parts, a little for a battery.
// PILL_ROOM: the lifted pill behind the battery reading needs room on each side (2026-12-25).
var PILL_ROOM = 16
function stripWidth(i) {
    if (!i) return 250
    if (i.parts && i.parts.length) return 200 + 76 * i.parts.length + PILL_ROOM
    return i.battery >= 0 ? 280 + PILL_ROOM : 236
}

function pct(v) { return Math.round(Math.max(0, Math.min(1, +v || 0)) * 100) + "%" }

// The % colour: red at 15 % and below, amber at 25 %, else cream (the owner's bar battery colours).
function tone(v) { return v <= 0.15 ? "red" : v <= 0.25 ? "amber" : "cream" }
