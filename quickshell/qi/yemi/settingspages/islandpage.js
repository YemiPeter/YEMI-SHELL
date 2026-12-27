.pragma library
// YEMI-Shell: Settings → Dynamic Island, the cards built 2026-12-27 (owner: "build the entire page"): what each button
// writes in rosa's island settings (qi/rosa/services/IslandConfig.qml). Plain logic, tested in tests/js/islandpage.test.js.

// What may pop up on the island. `keys`: rosa's settings ("src" + the event's name); `kind`: the event (its colour comes
// from notchevents.js); `say`: the sample words. Calls are on their own card, workspaces too; a low battery always shows.
var GROUPS = [
    { name: "Sound and screen", events: [
        { id: "osd", name: "Volume, brightness", glyph: "\u{f057e}", keys: ["srcOsd"], say: "Volume 64%" },
        { id: "route", name: "Sound output", glyph: "\u{f02cb}", keys: ["srcRoute"], say: "Now playing on · Headphones" },
        { id: "caps", name: "Caps Lock", glyph: "\u{f0632}", keys: ["srcCaps"], say: "Caps lock on" },
        { id: "keys", name: "Keyboard layout", glyph: "\u{f030c}", keys: ["srcKeys"], say: "Keyboard · EN" },
        { id: "shot", name: "Screenshots", glyph: "\u{f0e51}", keys: ["srcShot"], say: "Screenshot saved" },
        { id: "wall", name: "Wallpaper", glyph: "\u{f03d8}", keys: ["srcWall"], say: "Theme updated" }] },
    { name: "Devices", events: [
        { id: "net", name: "Wi-Fi and VPN", glyph: "\u{f05a9}", keys: ["srcNet"], say: "Joined Home" },
        { id: "bt", name: "Bluetooth", glyph: "\u{f00af}", keys: ["srcBt"], say: "Headphones connected" },
        { id: "power", name: "Charging", glyph: "\u{f06a5}", keys: ["srcPower"], say: "Charging 74%" },
        { id: "peri", name: "Mouse battery", glyph: "\u{f037d}", keys: ["srcPeri"], say: "Mouse 12%" },
        { id: "print", name: "Printing", glyph: "\u{f042a}", keys: ["srcPrint"], say: "Sent to the printer" }] },
    { name: "Apps and work", events: [
        { id: "notif", name: "Notifications", glyph: "\u{f009a}", keys: ["srcNotif"], say: "Tolu: on my way" },
        { id: "clip", name: "Copied text", glyph: "\u{f018f}", keys: ["srcClip"], say: "Copied · Hello there" },
        { id: "download", name: "Downloads", glyph: "\u{f01da}", keys: ["srcDownload"], say: "holiday.zip" },
        { id: "launch", name: "Apps opening", glyph: "\u{f14de}", keys: ["srcLaunch"], say: "Opening Files" },
        { id: "cmd", name: "Terminal commands", glyph: "\u{f018d}", keys: ["srcShell"], say: "cargo build · 4:12" },
        { id: "done", name: "Finished or failed", glyph: "\u{f05e0}", keys: ["srcDone", "srcFail"], say: "Update finished" }] },
    { name: "Your day", events: [
        { id: "focus", name: "Do Not Disturb", glyph: "\u{f0594}", keys: ["srcFocus"], say: "Do not disturb on" },
        { id: "remind", name: "Reminders", glyph: "\u{f0020}", keys: ["srcRemind"], say: "Call Mum in 5 min" },
        { id: "weather", name: "Weather alerts", glyph: "\u{f0597}", keys: ["srcWeather"], pref: "weatherEnabled", say: "Rain in 20 min" }] }
];
function events() { var out = []; GROUPS.forEach(function (g) { g.events.forEach(function (e) { out.push(e); }); }); return out; }
// On when any of its keys is on (and, for the weather, when rosa's own weather switch is on too).
function eventOn(e, get, pref) {
    return e.keys.some(function (k) { return get(k) === true; }) && (!e.pref || pref(e.pref) === true);
}
// What a tap writes: [where, key, value].
function eventWrites(e, on) {
    if (e.pref) return on ? e.keys.map(function (k) { return ["style", k, true]; }).concat([["pref", e.pref, true]]) : [["pref", e.pref, false]];
    return e.keys.map(function (k) { return ["style", k, on]; });
}

// How long a pop-up stays: dwellMs, and autoWideMs for the ones that open into a card.
var STAYS = [{ key: "short", label: "Short", dwell: 1500, wide: 1300 }, { key: "normal", label: "Normal", dwell: 2600, wide: 2200 }, { key: "long", label: "Long", dwell: 5000, wide: 4600 }];
function stay(ms) {
    var best = STAYS[1], v = Number(ms);
    if (isFinite(v)) STAYS.forEach(function (s) { if (Math.abs(s.dwell - v) < Math.abs(best.dwell - v)) best = s; });
    return best.key;
}
function stayFor(key) { return STAYS.filter(function (s) { return s.key === key; })[0] || STAYS[1]; }

// The animations: one pick in place of rosa's many switches. Full is how rosa's settings come.
var FULL_OFF = ["comet"];
var CALM_OFF = ["comet", "jelly", "rubber", "shake", "sparks", "trail", "blot", "glint", "ripple", "magnet", "shimmer", "pulse", "micRim", "suck", "anticipate"];
var MINIMAL_OFF = CALM_OFF.concat(["hero", "goo", "glow", "sheen", "liquid", "tide", "blurSwap"]);
var MOTIONS = [{ key: "full", label: "Full", hint: "Bounces, sparks, ripples", off: FULL_OFF },
               { key: "calm", label: "Calm", hint: "Smooth, no bounce", off: CALM_OFF },
               { key: "minimal", label: "Minimal", hint: "No extra effects", off: MINIMAL_OFF }];
function motionWrites(key) {
    var m = MOTIONS.filter(function (x) { return x.key === key; })[0] || MOTIONS[0];
    return MINIMAL_OFF.map(function (k) { return [k, m.off.indexOf(k) < 0]; });
}
// The pick in use, or "" for a mix made by hand.
function motion(get) {
    var hit = MOTIONS.filter(function (m) { return motionWrites(m.key).every(function (w) { return (get(w[0]) === true) === w[1]; }); })[0];
    return hit ? hit.key : "";
}

// The open island's cards that can be turned off.
var CARDS = [{ flag: "islandDisplayCard", name: "Display", glyph: "\u{f00e0}", tint: "#f5a623" },
             { flag: "islandVolumeCard", name: "Volume", glyph: "\u{f057e}", tint: "#9775fa" },
             { flag: "islandPowerCard", name: "Power", glyph: "\u{f0425}", tint: "#ff6b6b" },
             { flag: "islandWifiCard", name: "Wi-Fi", glyph: "\u{f05a9}", tint: "#4dabf7" },
             { flag: "islandBluetoothCard", name: "Bluetooth", glyph: "\u{f00af}", tint: "#748ffc" }];

var CALL_LOOKS = [{ key: "classic", label: "Classic", hint: "Picture, clock, phone" }, { key: "wave", label: "Wave", hint: "Picture, voice, time" }];
var CALL_PLACES = [{ key: "auto", label: "Automatic" }, { key: "focus", label: "Main" }, { key: "minimized", label: "Side" }];
var ALIGNS = [{ key: "left", label: "Left" }, { key: "center", label: "Middle" }, { key: "right", label: "Right" }];
var WHERES = [{ key: "focus", label: "The one in use" }, { key: "all", label: "All" }];
