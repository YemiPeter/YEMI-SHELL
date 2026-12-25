.pragma library
// YEMI-Shell: the island's Wi-Fi strip (owner's picks, 2026-12-24: W1, W3-W10, in the Bluetooth strip's
// style). One slim strip for every network event: the owner's pill Wi-Fi glyph (arcs lit by signal) or a
// cable / phone / shield icon, the name and a status line, detail on the right. Plain logic for Node
// (tests/js/notchwifi.test.js).
//
// Events (kind): connected, switched, disconnected, cable, noInternet, portal, weak, vpnOn, vpnOff.

function signalWord(s) { return s >= 70 ? "Strong" : s >= 40 ? "Fair" : "Weak" }

// Which event a change of network is: from the name before and after (and a cable).
function moveKind(now, was, wired) {
    if (wired) return "cable"
    if (now && was && now !== was) return "switched"
    if (now) return "connected"
    if (was) return "disconnected"
    return ""
}

// The internet check while connected: "noInternet", "portal" (sign-in needed) or "" (fine / unknown).
function reachKind(connectivity) {
    return connectivity === "portal" ? "portal" : (connectivity === "limited" || connectivity === "none") ? "noInternet" : ""
}

// A weak signal warns once per network: below 30, and again only after it has come back above 45.
function weakNow(signal, warned) { return !warned && signal > 0 && signal < 30 }
function weakReset(signal) { return signal >= 45 }

function title(ev) {
    if (!ev) return ""
    if (ev.kind === "vpnOn") return "VPN on"
    if (ev.kind === "vpnOff") return "VPN off"
    if (ev.kind === "cable") return ev.name || "Cable"
    return ev.name || "Wi-Fi"
}

function status(ev) {
    if (!ev) return ""
    switch (ev.kind) {
    case "switched": return ev.from ? "from " + ev.from : "Connected"
    case "disconnected": return "Disconnected"
    case "noInternet": return "No internet"
    case "portal": return "Sign in needed"
    case "weak": return "Weak signal"
    case "vpnOn": return ev.name || "Connected"
    case "vpnOff": return "Tunnel down"
    }
    return "Connected"
}

// Warning colour for the status line.
function warn(ev) { return !!ev && (ev.kind === "noInternet" || ev.kind === "portal" || ev.kind === "weak") }
function quiet(ev) { return !!ev && (ev.kind === "disconnected" || ev.kind === "vpnOff") }

function bytes(n) {
    n = Math.max(0, +n || 0)
    var u = ["B", "KB", "MB", "GB", "TB"], i = 0
    while (n >= 1000 && i < u.length - 1) { n /= 1024; i++ }
    return (i >= 3 || (n < 10 && i > 0) ? n.toFixed(1) : Math.round(n)) + " " + u[i]
}

function speed(mbps) {
    if (!(mbps > 0)) return ""
    return mbps >= 1000 ? (mbps / 1000) + " Gb/s" : mbps + " Mb/s"
}

// The right-hand detail, kept short (owner, 2026-12-24: "too long"): text, or a round key
// ({button: "settings" | "open"}), or "" for nothing. The glyph's arcs already show the signal.
function detail(ev, todayBytes) {
    if (!ev) return ""
    switch (ev.kind) {
    case "connected": return ev.metered ? bytes(todayBytes) : (ev.band || "")
    case "switched": return ev.metered ? bytes(todayBytes) : ""
    case "cable": return speed(ev.speed)
    case "noInternet": return { button: "settings" }
    case "portal": return { button: "open" }
    }
    return ""
}

// Which icon: the Wi-Fi glyph ("wifi"), or a Material Design Icons glyph.
function icon(ev) {
    if (!ev) return "wifi"
    if (ev.kind === "cable") return "󰈀"
    if (ev.kind === "vpnOn") return "󰦝"
    if (ev.kind === "vpnOff") return "󰦞"
    if (ev.metered && ev.kind !== "disconnected") return "󰄜"
    return "wifi"
}

// Signal level for the glyph's arcs (0-100); 0 for a lost network.
function arcs(ev) {
    if (!ev || ev.kind === "disconnected") return 0
    if (ev.kind === "weak") return Math.min(ev.signal || 20, 32)
    return ev.signal > 0 ? ev.signal : 80
}

// Stays on the island until fixed (no internet, sign-in needed).
function holds(kind) { return kind === "noInternet" || kind === "portal" }

// The strip's width: the longer of the two lines, plus the detail, between 190 and 250 (owner: never long).
var MIN_W = 190, MAX_W = 250
function stripWidth(ev, todayBytes) {
    var d = detail(ev, todayBytes)
    var text = Math.max(title(ev).length * 6.6, status(ev).length * 5.6)
    // the detail sits on a lifted pill (16 px of room, 2026-12-25)
    var right = typeof d === "object" && d ? 34 : d ? String(d).length * 6 + 28 : 0
    return Math.round(Math.max(MIN_W, Math.min(MAX_W, 84 + text + right)))
}
