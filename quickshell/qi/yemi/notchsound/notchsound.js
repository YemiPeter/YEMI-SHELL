.pragma library
// YEMI-Shell: the island's Sound sources page (owner, 2026-12-25), rosa's per-app volumes in the island's one
// design, with the speaker choice from Music on the same page. Three looks, all built, one shown
// (Flags.islandSoundLook; a Settings switch comes later, docs/ISLAND-TODO.md):
//   devices (B, the default): where the sound goes (device, all-sound volume, the devices) + every app
//   desk    (A): a mixing desk, one fader card per app after an "All sound" card
//   list    (C): app rows that fill like bars + Output, Microphone, Boost and Reset tiles
// Plain logic here so Node can test it (tests/js/notchsound.test.js).

var LOOKS = ["devices", "desk", "list"];
var LOOK_NAMES = { devices: "Devices + apps", desk: "Mixing desk", list: "App list" };
function normLook(v) { return LOOKS.indexOf(v) >= 0 ? v : "devices"; }

var WIDTH = 800;
var HEIGHT = 300;
function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

var SEND = /^(input|output)\.qi-send-/;
// App sound (or, with `mics`, apps using a microphone): Pipewire streams, rosa's rule.
function appStreams(nodes, mics) {
    return (nodes || []).filter(function (n) {
        return n && n.isStream && n.audio && (!!n.isSink) !== !!mics && !SEND.test(n.name || "");
    });
}
// Speakers and headphones (sinks), or microphones (sources, without the monitors of outputs); the current one first.
function devices(nodes, current, mics) {
    var list = (nodes || []).filter(function (n) {
        if (!n || n.isStream || !n.audio || SEND.test(n.name || "")) return false;
        if (mics) return !n.isSink && !/\.monitor$/.test(n.name || "");
        return !!n.isSink;
    });
    return list.sort(function (a, b) { return (b === current) - (a === current); });
}
function deviceName(n) { return n ? (n.description || n.nickname || n.name || "") : ""; }
// What a device is, for its glyph and the line under its name.
function deviceKind(n) {
    var s = ((n && n.name) || "") + " " + deviceName(n);
    if (/bluez|bluetooth/i.test(s)) return "bluetooth";
    if (/hdmi|displayport/i.test(s)) return "hdmi";
    if (/usb/i.test(s)) return "usb";
    if (/head(phone|set)/i.test(s)) return "headphones";
    return "speaker";
}
var KIND_LINE = { bluetooth: "Bluetooth", hdmi: "Screen (HDMI)", usb: "USB", headphones: "Headphones", speaker: "Built in" };
var KIND_GLYPH = { bluetooth: "\u{f02cb}", hdmi: "\u{f0379}", usb: "\u{f02cb}", headphones: "\u{f02cb}", speaker: "\u{f04c3}", mic: "\u{f036c}" };
function kindLine(k) { return KIND_LINE[k] || KIND_LINE.speaker; }
function kindGlyph(k) { return KIND_GLYPH[k] || KIND_GLYPH.speaker; }

// An app's name as the owner reads it: rosa calls the shell's own sounds "Quickintosh".
function appName(group) {
    var n = group ? String(group.name || "") : "";
    return n === "Quickintosh" ? "Shell sounds" : (n || "App");
}
// Volumes: 0..1, or 0..2 with the boost on.
function maxVolume(boost) { return boost ? 2 : 1; }
function clamp(v, boost) { return Math.max(0, Math.min(maxVolume(boost), +v || 0)); }
function percent(v) { return Math.round((+v || 0) * 100); }
function volumeText(v, muted) { return muted ? "Muted" : percent(v) + "%"; }
// Material Design glyphs for the mute key: muted, quiet, loud.
function volumeGlyph(v, muted, mics) {
    if (mics) return muted ? "\u{f036d}" : "\u{f036c}";
    if (muted || v <= 0) return "\u{f075f}";
    return v < 0.5 ? "\u{f057f}" : "\u{f057e}";
}
// The empty page's words.
function emptyText(mics) { return mics ? "No app is using a microphone" : "No app is playing sound"; }
