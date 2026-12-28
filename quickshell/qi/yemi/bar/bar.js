.pragma library
.import "../notchpower/notchpower.js" as P
// YEMI-Shell: the Mac style's bar (owner, 2026-12-28; docs/BAR.md): its size, read by the bar, by the space kept free for
// windows (YemiShellRoot) and by the resting island, so they always sit on one line; and what its controls button shows.
// Tests: tests/js/bar.test.js.

var TOP = 8;                        // from the screen's top edge
var HEIGHT = 36;                    // the button, the date, the resting island
var SIDE = 12;                      // from the screen's sides
var ISLAND = 190;                   // how wide the resting island is with its face
var GAP = 8;                        // between two things on the bar
var ZONE = TOP + HEIGHT;            // kept free for windows
var LINE = 2 * TOP + HEIGHT;        // a strip this high has its middle where the bar has it: the island centres itself in it

// The open apps on the left: 30 for an icon in a strip with 4 around it and 2 between; the app in use may add its name.
var APP = 30, PAD = 4, SPACE = 2, NAME = 120;
var CENTRE = 330;                   // half of the screen's middle, kept for the island when it pops up
function room(screenWidth) { return screenWidth / 2 - CENTRE - SIDE; }
// Which apps are shown when not all fit: the first ones, the app in use always among them, and a number for the rest.
function fit(ids, current, width, named) {
    var n = Math.floor((width - 2 * PAD - (named ? NAME + 16 : 0) + SPACE) / (APP + SPACE));
    if (ids.length <= n) return { show: ids.slice(), rest: [] };
    n = Math.max(1, n - 1);         // the number takes a place
    var show = ids.slice(0, n);
    if (ids.indexOf(current) >= n) show[n - 1] = current;
    return { show: show, rest: ids.filter(function (i) { return show.indexOf(i) < 0 }) };
}

// The connection icon. A cable or a phone that is connected carries the internet before Wi-Fi does, so it wins.
// kind: "cable", "wifi", "wifi2" (a weak signal: two arcs), and off: drawn faint, nothing is connected.
function link(wired, wifiOn, active) {
    if (wired) return { kind: "cable", off: false };
    if (!wifiOn || !active) return { kind: "wifi", off: true };
    var pct = +active.strength || 0;
    if (pct > 0 && pct <= 1) pct *= 100;
    return { kind: pct >= 40 ? "wifi" : "wifi2", off: false };
}

// The battery's little picture is 16 wide inside: how much of it is filled, never quite empty.
function charge(pct) { return Math.max(1.5, Math.min(16, 16 * (+pct || 0) / 100)); }

// What sits behind the button. The bar's text can be light or dark (Settings, Colours): a dark text needs a light pill.
function lum(r, g, b) { return 0.2126 * r + 0.7152 * g + 0.0722 * b; }
function dark(c) { return lum(c.r, c.g, c.b) < 0.4; }
// The button's two colours. mode: the bar's colour choice (auto, light, dark, custom); bar: the bar's own text colour;
// lk: the shell's look. Following the wallpaper, the pill is the shell's own dark one with light text. No pill: only the
// icons, in the bar's text colour, as the date and time are.
function paint(open, backed, mode, bar, lk) {
    if (open) return backed ? { back: lk.accent, ink: lk.accentInk } : { back: lk.stage, ink: lk.text };
    if (!backed) return { back: "transparent", ink: bar };
    if (mode !== "dark" && mode !== "custom") return { back: lk.stage, ink: lk.text };
    return { back: dark(bar) ? "#f3f4f6" : lk.stage, ink: bar };
}

// Plugged in the battery is green at once: the owner's own charging colour, or a darker one where the bar's text is dark (on a
// light pill, on a light wallpaper), so that it can be read. onIt: the bolt's colour on that green.
var GREEN_DARK = "#0f766e";
function green(ink) { return dark(ink) ? GREEN_DARK : P.TEAL; }
function onIt(fill) { return dark(fill) ? "#ffffff" : "#000000"; }

// What the button says to a screen reader.
function words(net, name, muted, volume, pct, charging) {
    var out = [net.kind === "cable" ? "Cable connected" : net.off ? "Not connected" : "Wi-Fi " + (name || "connected")];
    out.push(muted ? "sound off" : "volume " + Math.round(volume) + " percent");
    if (pct >= 0) out.push("battery " + pct + " percent" + (charging ? ", charging" : ""));
    return "Controls: " + out.join(", ");
}
