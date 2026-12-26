.pragma library
// YEMI-Shell: the island's Stats card (owner's mix, 2026-12-24): rings for CPU, memory, GPU and disk; a
// graph for the network (or CPU / memory history, 1 minute, 1 hour or 24 hours); tiles for temperature,
// fan, battery, uptime, load and swap. Readings come from scripts/stats-probe.py. Plain logic here so
// Node can test it (tests/js/notchstats.test.js).

var COLOURS = { cpu: "#5DCAA5", mem: "#7F77DD", gpu: "#F0997B", disk: "#85B7EB", down: "#85B7EB", up: "#AFA9EC",
                warn: "#EF9F27", hot: "#E24B4A", track: "#232327", dim: "#8e8e93" };

// When a reading turns amber, then red.
var LIMITS = { cpu: [75, 90], mem: [80, 92], gpu: [80, 95], disk: [85, 95], temp: [80, 90], swap: [50, 80] };

var LIVE_N = 40          // live samples kept for the 1 minute graph (1.5 s apart)
var RANGES = ["1m", "1h", "24h"]
var DAY_BUCKETS = 96     // the 24 hour graph: one point per 15 minutes

function level(metric, value) {
    var l = LIMITS[metric]
    if (!l || value === null || value === undefined || isNaN(value)) return "ok"
    return value >= l[1] ? "hot" : value >= l[0] ? "warn" : "ok"
}

// Battery: low is the warning, and only while it drains.
function batteryLevel(b) {
    if (!b || b.status === "Charging" || b.status === "Full") return "ok"
    return b.pct <= 10 ? "hot" : b.pct <= 20 ? "warn" : "ok"
}

function colour(metric, lvl) {
    if (lvl === "hot") return COLOURS.hot
    if (lvl === "warn") return COLOURS.warn
    return COLOURS[metric] || "white"
}

function clamp01(x) { return Math.max(0, Math.min(1, +x || 0)) }

function bytes(n) {
    n = Math.max(0, +n || 0)
    var units = ["B", "KB", "MB", "GB", "TB"]
    var i = 0
    while (n >= 1000 && i < units.length - 1) { n /= 1024; i++ }
    return (i >= 3 || (n < 10 && i > 0) ? n.toFixed(1) : Math.round(n)) + " " + units[i]
}

// "4.0 / 7.4 GB": used and total in the total's unit.
function pair(used, total) {
    var t = Math.max(0, +total || 0), u = Math.max(0, +used || 0)
    var units = ["B", "KB", "MB", "GB", "TB"], i = 0
    while (t >= 1000 && i < units.length - 1) { t /= 1024; u /= 1024; i++ }
    function f(x) { return x >= 100 ? Math.round(x) + "" : x.toFixed(1) }
    return f(u) + " / " + f(t) + " " + units[i]
}

function rate(n) { return bytes(n) + "/s" }

function pct(v) { return (v === null || v === undefined || isNaN(v)) ? "--" : Math.round(v) + "%" }

// Where the memory is: programs, cache Linux can free, and free; fractions of the total.
function memSplit(m) {
    if (!m || !(m.total > 0)) return { apps: 0, cache: 0, free: 1 }
    var a = clamp01(m.apps / m.total), c = clamp01(m.cache / m.total)
    if (a + c > 1) c = 1 - a
    return { apps: a, cache: c, free: Math.max(0, 1 - a - c) }
}

function uptimeText(sec) {
    var s = Math.max(0, Math.floor(+sec || 0))
    var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
    if (d > 0) return d + "d " + h + "h"
    if (h > 0) return h + "h " + m + "m"
    return m + "m"
}

function minutesText(min) {
    var m = Math.max(0, Math.round(+min || 0))
    return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + " min"
}

function batteryLine(b) {
    if (!b) return "No battery"
    if (b.status === "Full" || (b.status === "Not charging" && b.pct >= 95)) return "Full"
    if (b.status === "Charging") return b.minutes ? "Full in " + minutesText(b.minutes) : "Charging"
    if (b.status === "Discharging") return b.minutes ? minutesText(b.minutes) + " left" : "On battery"
    return b.status || ""
}

// The temperature tile: the CPU, the SSD, and the hottest other sensor.
function temps(list, cpu) {
    var out = []
    if (cpu !== null && cpu !== undefined) out.push({ label: "CPU", c: cpu })
    var ssd = (list || []).filter(function (t) { return t.chip === "nvme" })[0]
    if (ssd) out.push({ label: "SSD", c: ssd.c })
    var others = (list || []).filter(function (t) { return t.chip !== "nvme" && t.chip !== "coretemp" && t.chip !== "k10temp" })
    others.sort(function (a, b) { return b.c - a.c })
    if (others.length) out.push({ label: others[0].chip === "BAT0" ? "Battery" : "Board", c: others[0].c })
    return out
}

// The fan tile: the first fan, how fast against its top speed (when known).
function fan(list) {
    var fans = (list || []).filter(function (f) { return f.rpm !== null && f.rpm !== undefined })
    if (!fans.length) return null
    var withMax = fans.filter(function (f) { return f.max > 0 })[0]
    var f = withMax || fans[0]
    return { rpm: f.rpm, frac: f.max > 0 ? clamp01(f.rpm / f.max) : null, max: f.max || null }
}

// The cached minute (services/StatsCache.qml keeps it across opens): only samples within maxAge seconds of
// the newest one, so a gap while the card was closed does not join old and new into one line.
function freshLive(buf, maxAge) {
    var list = buf || []
    if (!list.length) return []
    var newest = list[list.length - 1].t || 0
    var age = maxAge > 0 ? maxAge : 90
    return list.filter(function (x) { return x && (x.t || 0) >= newest - age })
}

function pushLive(buf, sample) {
    var next = (buf || []).concat([sample])
    return next.length > LIVE_N ? next.slice(next.length - LIVE_N) : next
}

// Average `values` into `n` buckets (keeps short lists as they are).
function bucket(values, n) {
    if (values.length <= n) return values.slice()
    var out = []
    var size = values.length / n
    for (var i = 0; i < n; i++) {
        var a = Math.floor(i * size), b = Math.max(a + 1, Math.floor((i + 1) * size))
        var sum = 0
        for (var j = a; j < b; j++) sum += values[j]
        out.push(sum / (b - a))
    }
    return out
}

// The graph's values for a metric ("net", "cpu", "mem") and a range. 1m: the live samples; 1h: the
// recorder's last 60 minutes; 24h: its whole day in 15 minute buckets. Network gives {down, up}.
function series(metric, range, live, points, now) {
    var src
    if (range === "1m") {
        src = (live || []).map(function (s) { return { cpu: s.cpu, mem: s.mem, down: s.down, up: s.up } })
    } else {
        var span = range === "1h" ? 3600 : 86400
        src = (points || []).filter(function (p) { return now - p.t <= span })
        if (range === "24h") {
            var cpu = bucket(src.map(function (p) { return p.cpu }), DAY_BUCKETS)
            var mem = bucket(src.map(function (p) { return p.mem }), DAY_BUCKETS)
            var down = bucket(src.map(function (p) { return p.down }), DAY_BUCKETS)
            var up = bucket(src.map(function (p) { return p.up }), DAY_BUCKETS)
            src = cpu.map(function (_, i) { return { cpu: cpu[i], mem: mem[i], down: down[i], up: up[i] } })
        }
    }
    if (metric === "net") return { down: src.map(function (s) { return s.down || 0 }), up: src.map(function (s) { return s.up || 0 }) }
    return src.map(function (s) { return s[metric] || 0 })
}

// A round top for the network graph's scale (at least 64 KB/s, so a quiet line stays low).
function niceMax(values) {
    var m = 0
    for (var i = 0; i < values.length; i++) m = Math.max(m, values[i] || 0)
    m = Math.max(m, 65536)
    var p = Math.pow(2, Math.ceil(Math.log(m) / Math.LN2))
    return p
}

// Points for a line across w x h, values 0..max (newest on the right).
function graphPoints(values, w, h, max) {
    var n = (values || []).length
    if (n < 2 || !(w > 0) || !(h > 0)) return []
    var top = max > 0 ? max : 100
    var out = []
    for (var i = 0; i < n; i++) {
        out.push({ x: Math.round(w * i / (n - 1) * 10) / 10,
                   y: Math.round((h - h * clamp01(values[i] / top)) * 10) / 10 })
    }
    return out
}

function rangeLabel(range) { return range === "1m" ? "Last minute" : range === "1h" ? "Last hour" : "Last 24 hours" }

// The GPU ring: busy % when the driver tells, else how fast its clock runs against its top speed.
function gpuView(g) {
    if (!g) return { pct: null, value: "--", detail: "No GPU reading" }
    if (g.kind === "busy") return { pct: g.pct, value: pct(g.pct), detail: "Busy" }
    return { pct: g.pct, value: g.mhz !== null && g.mhz !== undefined ? g.mhz + "" : "--",
             detail: "MHz" + (g.maxMhz ? " of " + g.maxMhz : "") }
}

// ---- ping, power mode, quit an app (owner, 2026-12-26) --------------------------------------------
var PING_HOST = "1.1.1.1"      // one small ping every 5 s while the network graph shows; nothing about the user is sent
var PING_MS = 5000
// "64 bytes from 1.1.1.1: icmp_seq=1 ttl=57 time=23.4 ms" -> 23; no reply -> null
function pingMs(text) {
    var m = /time[=<]\s*([0-9.]+)\s*ms/.exec(String(text || ""));
    return m ? Math.max(1, Math.round(+m[1])) : null;
}
function pingLine(ms) { return ms === null || ms === undefined ? "no reply" : ms + " ms" }
function pingLevel(ms) { return ms === null || ms === undefined ? "crit" : ms >= 150 ? "crit" : ms >= 80 ? "warn" : "ok" }

// Power modes, saver first. A tap on the tile moves to the next one (Performance only where the machine has it).
var POWER_MODES = ["saver", "balanced", "performance"]
function powerName(mode) { return mode === "saver" ? "Saver" : mode === "performance" ? "Performance" : mode === "balanced" ? "Balanced" : "--" }
function nextPower(mode, hasPerformance) {
    var list = hasPerformance ? POWER_MODES : ["saver", "balanced"];
    var i = list.indexOf(mode);
    return list[(i + 1) % list.length];
}

// Busiest apps the card may quit (a tap, then "Quit?" and a second tap). Never the desktop itself, the shell,
// sound, or the system's own helpers: quitting those would break the session.
var KEEP = ["quickshell", "qs", ".quickshell-wra", "Hyprland", "niri", "Xwayland", "systemd", "dbus-daemon", "dbus-broker",
            "pipewire", "pipewire-pulse", "wireplumber", "kwin_wayland", "gnome-shell", "plasmashell", "sddm", "login",
            "sshd", "polkitd", "xdg-desktop-por", "xdg-document-po", "xdg-permission-", "gvfsd", "at-spi-bus-laun",
            "kernel", "kthreadd", "Xorg", "greetd", "islandd", "swww-daemon", "hypridle", "hyprlock", "kworker"]
function canQuit(name) {
    var n = String(name || "");
    if (!n || /^kworker|^ksoftirq|^migration|^rcu_|^irq\//.test(n)) return false;
    return KEEP.indexOf(n) < 0;
}
