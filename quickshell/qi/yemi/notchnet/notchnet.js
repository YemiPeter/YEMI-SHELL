.pragma library
// YEMI-Shell: the island's Wi-Fi and Bluetooth cards (owner, 2026-12-26: "all these are good design, build all 6"),
// on rosa's page 13 next to Display, Volume and Power, opened from Extensions and Home's Wi-Fi and Bluetooth keys.
// Three looks each, all built, one shown (a Settings switch comes later):
//   Wi-Fi:     list (A), radar (B, the default), glow (C)
//   Bluetooth: list (A), tiles (B), device (C, the default)
// Plain logic here so Node can test it (tests/js/notchnet.test.js).

var WIFI_LOOKS = ["list", "radar", "glow"];
var BT_LOOKS = ["list", "tiles", "device"];
function normWifiLook(v) { return WIFI_LOOKS.indexOf(v) >= 0 ? v : "radar"; }
function normBtLook(v) { return BT_LOOKS.indexOf(v) >= 0 ? v : "device"; }

// ── Wi-Fi ──────────────────────────────────────────────────────────
// Signal as 0..100 (Quickshell gives 0..1, nmcli 0..100).
function signalPct(s) {
    var v = +s || 0;
    if (v > 0 && v <= 1) v = v * 100;
    return Math.max(0, Math.min(100, Math.round(v)));
}
// Bars lit out of four.
function bars(pct) { var p = signalPct(pct); return p >= 75 ? 4 : p >= 50 ? 3 : p >= 25 ? 2 : p > 0 ? 1 : 0; }
function signalWord(pct) { var p = signalPct(pct); return p >= 70 ? "Strong" : p >= 40 ? "Fair" : "Weak"; }
// The Wi-Fi glyph for a signal (Material Design Icons wifi-strength-1..4, off).
var WIFI_GLYPHS = ["\u{f092f}", "\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"];
function wifiGlyph(pct, on) { return on === false ? "\u{f092e}" : WIFI_GLYPHS[bars(pct)]; }

// Networks as the cards show them: [{ssid, pct, secure, active, saved, user}] (user: asks for a user name too), the one in use first, then saved ones,
// then the strongest; nameless ones dropped.
function networks(list, saved) {
    var known = saved || [];
    var out = [];
    for (var i = 0; i < (list ? list.length : 0); i++) {
        var n = list[i];
        if (!n || !n.ssid) continue;
        out.push({ ssid: String(n.ssid), pct: signalPct(n.strength), secure: !!n.isSecure, active: !!n.active,
                   saved: n.known !== undefined ? !!n.known : known.indexOf(n.ssid) >= 0, user: !!n.needsUser });
    }
    out.sort(function (a, b) {
        if (a.active !== b.active) return a.active ? -1 : 1;
        if (a.saved !== b.saved) return a.saved ? -1 : 1;
        if (a.pct !== b.pct) return b.pct - a.pct;
        return a.ssid.localeCompare(b.ssid);
    });
    return out;
}
// The saved networks from nmcli: three lines each (uuid, when it was last used, its name), an empty line between; the last used first.
function savedOf(text) {
    return String(text || "").split(/\n\s*\n/).map(function (b) { return b.replace(/^\n+/, "").split("\n"); })
        .filter(function (l) { return l.length >= 3 && l[0] !== "" && l[2] !== ""; })
        .map(function (l) { return { uuid: l[0], last: +l[1] || 0, ssid: l[2] }; })
        .sort(function (a, b) { return b.last - a.last || a.ssid.localeCompare(b.ssid); });
}
// The small word at the end of a row.
function tag(n) { return !n ? "" : n.active ? "Connected" : n.saved ? "Saved" : !n.secure ? "Open" : ""; }
// What a tap on a network does: "disconnect" the one in use, "join" a saved or open one, "password" otherwise.
function tapAction(n) { return !n ? "" : n.active ? "disconnect" : (n.saved || !n.secure) ? "join" : "password"; }

// The radar: a network's dot. Stronger sits nearer the middle. The dots share the circle evenly in name order (so
// two never sit on one another), each nudged a little by its name, so a dot keeps its place between scans.
// Returns {x, y} from the centre, inside radius r. index/count: its place among the dots by name.
function hash(s) {
    var h = 2166136261;
    var t = String(s || "");
    for (var i = 0; i < t.length; i++) { h ^= t.charCodeAt(i); h = (h * 16777619) >>> 0; }
    return h;
}
function radarSpot(ssid, pct, r, index, count) {
    var p = signalPct(pct) / 100;
    var dist = r * (0.32 + 0.62 * (1 - p));
    var n = Math.max(1, count || 1);
    var deg = (index || 0) * 360 / n - 90 + (hash(ssid) % 24) - 12;
    var a = deg * Math.PI / 180;
    return { x: Math.round(Math.cos(a) * dist), y: Math.round(Math.sin(a) * dist) };
}
// The dots' names in order, for radarSpot's index.
function radarOrder(list) { return (list || []).map(function (n) { return n.ssid; }).sort(); }

function bytes(n) {
    var v = +n || 0;
    if (v < 1024) return Math.round(v) + " B";
    var u = ["KB", "MB", "GB", "TB"], i = -1;
    do { v /= 1024; i++; } while (v >= 1024 && i < u.length - 1);
    return (v >= 100 ? Math.round(v) : v.toFixed(1)) + " " + u[i];
}
// A rate from bytes per second, in bits like the speed tests: "86 Mb/s".
function rate(bytesPerSec) {
    var b = Math.max(0, +bytesPerSec || 0) * 8;
    if (b < 1000) return Math.round(b) + " b/s";
    if (b < 1e6) return Math.round(b / 1000) + " kb/s";
    var m = b / 1e6;
    return (m >= 10 ? Math.round(m) : m.toFixed(1)) + " Mb/s";
}
// The /sys counters and the address read each second: "rx tx ipv4" -> {rx, tx, ip}.
function parseStats(text) {
    var f = String(text || "").trim().split(/\s+/);
    return { rx: +f[0] || 0, tx: +f[1] || 0, ip: f[2] && /^\d+\.\d+\.\d+\.\d+$/.test(f[2].split("/")[0]) ? f[2].split("/")[0] : "" };
}
// The connected line: "Connected · 5 GHz · Strong".
function connectedLine(band, pct) {
    var parts = ["Connected"];
    if (band) parts.push(band);
    if (signalPct(pct) > 0) parts.push(signalWord(pct));
    return parts.join("  ·  ");
}

// ── Bluetooth ──────────────────────────────────────────────────────
// Battery as 0..100, or -1 for none (BlueZ gives 0..1 here).
function batteryPct(d) {
    if (!d || d.battery === undefined || d.battery === null) return -1;
    if (d.batteryAvailable === false) return -1;
    var b = +d.battery;
    if (!(b > 0)) return -1;
    if (b <= 1) b = b * 100;
    return Math.max(0, Math.min(100, Math.round(b)));
}
// What the device is, from BlueZ's icon name.
function kindWord(icon) {
    var i = String(icon || "").toLowerCase();
    if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0 || i.indexOf("earbud") >= 0) return "Headphones";
    if (i.indexOf("mouse") >= 0) return "Mouse";
    if (i.indexOf("keyboard") >= 0) return "Keyboard";
    if (i.indexOf("gaming") >= 0 || i.indexOf("joystick") >= 0) return "Game controller";
    if (i.indexOf("phone") >= 0) return "Phone";
    if (i.indexOf("watch") >= 0) return "Watch";
    if (i.indexOf("audio") >= 0 || i.indexOf("speaker") >= 0) return "Speaker";
    if (i.indexOf("computer") >= 0 || i.indexOf("laptop") >= 0) return "Computer";
    return "Device";
}
function isAudio(icon) { var w = kindWord(icon); return w === "Headphones" || w === "Speaker"; }
// Devices as the cards show them, connected first, then paired, then named, nameless addresses last.
function devices(list) {
    var out = [];
    for (var i = 0; i < (list ? list.length : 0); i++) {
        var d = list[i];
        if (!d) continue;
        var name = String(d.name || d.deviceName || "");
        out.push({ ref: d, address: String(d.address || ""), name: name || String(d.address || "Device"), named: name.length > 0,
                   icon: String(d.icon || ""), connected: !!d.connected, paired: !!d.paired, battery: batteryPct(d) });
    }
    function rank(x) { return x.connected ? 0 : x.paired ? 1 : x.named ? 2 : 3; }
    out.sort(function (a, b) { var r = rank(a) - rank(b); return r !== 0 ? r : a.name.localeCompare(b.name); });
    return out;
}
// The device the Device look shows big: a connected one, headphones and speakers first.
function mainDevice(list) {
    var best = null;
    for (var i = 0; i < (list ? list.length : 0); i++) {
        var d = list[i];
        if (!d || !d.connected) continue;
        if (!best || (isAudio(d.icon) && !isAudio(best.icon))) best = d;
    }
    return best;
}
// The key on a device: "Disconnect", "Connect" or "Pair".
function action(d) { return !d ? "" : d.connected ? "Disconnect" : d.paired ? "Connect" : "Pair"; }
function status(d) { return !d ? "" : d.connected ? "Connected" : d.paired ? "Paired" : "New"; }
function statusLine(d) {
    if (!d) return "";
    var s = status(d);
    return d.battery >= 0 ? s + "  ·  " + d.battery + "%" : s;
}
function adapterLine(on, count) {
    if (!on) return "Off";
    return count > 0 ? "On  ·  " + count + " connected" : "On";
}
function connectedCount(list) { var n = 0; for (var i = 0; i < (list ? list.length : 0); i++) if (list[i] && list[i].connected) n++; return n; }
