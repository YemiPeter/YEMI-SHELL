.pragma library
// YEMI-Shell: what the bar's controls button says when something changes (owner, 2026-12-28; docs/BAR.md, step 2): the words, how
// often, and which first. services/BarSpeech.qml listens and keeps the list, ControlsButton.qml shows its first one.
// Tests: tests/js/speak.test.js.
//
// One thing to say: { topic, at, before, name, after, value, rank, times }. `at` is the icon it belongs to, and its card: "wifi",
// "bluetooth" or "battery". The words are "before name after value": "Joined Home", "TWS connected 80%". Of one topic only the
// newest counts.

// The words slide through a window of ROOM like on a billboard: in, a rest to read the beginning, out. Milliseconds, and px a second.
var ROOM = 84, IN = 480, REST = 750, SPEED = 78, STILL = 1300;     // STILL: without movement, each word stands this long
function out(width) { return Math.round(Math.max(0, width) / SPEED * 1000); }
var TIMES = 2, TIMES_LOW = 3;       // the owner: "two, 3 times, then it disappears"
function times(item, others) { return others && !urgent(item) ? 1 : item.times; }
var MOST = 4;                       // more than this would still be talking long after it happened

function say(topic, at, words, rank) {
    return { topic: topic, at: at, before: words.before || "", name: words.name || "", after: words.after || "", value: words.value || "", rank: rank || 1, times: rank >= 3 ? TIMES_LOW : TIMES };
}
function percent(p) { return Math.round(Math.max(0, Math.min(100, +p || 0))) + "%"; }

// A device came or went (services/BtEvents.qml). Each device is a topic of its own, so two that come together are both said.
function device(d, on) {
    if (!d) return null;
    return say("bt " + (d.address === "fake" || !d.address ? d.name : d.address), "bluetooth", { name: d.name, after: on ? "connected" : "disconnected", value: on && d.battery >= 0 ? percent(d.battery * 100) : "" });
}
// The network (services/NetEvents.qml). null: nothing to say.
function network(ev, wifiOn) {
    if (!ev) return null;
    var w = { connected: { before: "Joined", name: ev.name || "Wi-Fi" }, switched: { before: "Joined", name: ev.name || "Wi-Fi" }, cable: { name: "Cable", after: "connected" },
              disconnected: wifiOn ? { name: ev.name || "Wi-Fi", after: "disconnected" } : { name: "Wi-Fi", after: "off" }, weak: { name: "Weak signal" }, noInternet: { name: "No internet" }, portal: { before: "Sign in to", name: ev.name || "Wi-Fi" },
              vpnOn: { name: "VPN", after: "on" }, vpnOff: { name: "VPN", after: "off" } }[ev.kind];
    return w ? say(/^vpn/.test(ev.kind) ? "vpn" : "net", "wifi", w) : null;
}
// Wi-Fi or Bluetooth itself was switched.
function radio(which, on) { return say(which === "wifi" ? "net" : "bt", which, { name: which === "wifi" ? "Wi-Fi" : "Bluetooth", after: on ? "on" : "off" }); }
// The charger: what: "plugged", "unplugged", "full".
function charger(what, pct) {
    if (what === "full" || (what === "plugged" && pct >= 100)) return say("power", "battery", { name: "Fully charged" });
    return say("power", "battery", { name: what === "plugged" ? "Charging" : "On battery", value: percent(pct) });
}
// A low battery (services/PowerAlerts.qml); above 20 % it is only news. 5 % is said again every minute until the charger is in (empty).
function low(step, pct) { return step === 5 ? null : step > 20 ? say("power", "battery", { name: "Battery", value: percent(pct) }) : say("power", "battery", { name: "Battery low", value: percent(pct) }, 3); }

function empty(pct) { return say("power", "battery", { name: "Plug in now", value: percent(pct) }, 4); }

// The list with one more in it: the first is the one being said. The newest of a topic takes the place of the older one; a more
// important one goes before the others; switching Bluetooth off makes what was to be said about devices old news.
function add(list, item) {
    if (!item) return list;
    var out = list.filter(function (x) { return x.topic !== item.topic && !(item.topic === "bt" && x.at === "bluetooth"); });
    var was = list.length && list[0].topic === item.topic, i = 0;
    if (!(was && out.every(function (x) { return x.rank <= item.rank; }))) while (i < out.length && out[i].rank >= item.rank) i++;
    out.splice(i, 0, item);
    while (out.length > MOST) out.splice(out.length - 2, 1);        // the one before the newest goes
    return out;
}

// Does the bar say this, so that the island need not? Only in the Mac style and with the button there. Never a low battery: the island says
// it too, "just for attention sake" (owner, 2026-12-29), and the charger (IslandSources). kind: "bt", "net", "power", "low".
function quiet(kind, style, button) { return style === "mac" && button && kind !== "low"; }

// A low battery waits until it can be read. While the controls are open they show the rest themselves.
function urgent(x) { return x.rank >= 3; }
function shows(x, open) { return !open || urgent(x); }

function words(x) { return x ? [x.before, x.name, x.after, x.value].filter(function (w) { return w; }).join(" ") : ""; }
