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
// kind: "cable" or "wifi"; bars: how many of the Wi-Fi's three parts are lit (0: on, not connected); crossed: switched off.
function link(wired, wifiOn, connected, bars) {
    if (wired) return { kind: "cable", bars: 0, crossed: false };
    if (!wifiOn) return { kind: "wifi", bars: 0, crossed: true };
    return { kind: "wifi", bars: connected ? Math.max(1, bars) : 0, crossed: false };
}
// The parts for a signal of 0..100. `now`: the parts lit already; a signal that wavers round a limit does not make the icon
// bounce all the time: it must pass the limit by SLACK first.
var LIMITS = [1, 30, 60], SLACK = 5;
function parts(pct, now) {
    var n = 0;
    for (var i = 0; i < 3; i++) if (pct >= LIMITS[i] + (i === 0 || !now ? 0 : now > i ? -SLACK : SLACK)) n = i + 1;
    return n;
}
// The Wi-Fi icon's three parts, from the bottom, in a 24 x 24 box: a drop and two bands round the point they stand on.
var FOOT = 20.3, RINGS = [[0, 4.3], [7.6, 10.6], [13.8, 16.7]];
// grow: a little larger all round, for the faint ones, which have no line round them.
function band(i, grow) {
    var g = grow || 0, r = RINGS[i][0] ? RINGS[i][0] - g : 0, R = RINGS[i][1] + g, s = Math.SQRT1_2, at = function (q, side) { return (12 + side * q * s).toFixed(2) + " " + (FOOT - q * s).toFixed(2); };
    return "M" + at(r, -1) + "L" + at(R, -1) + "A" + R + " " + R + " 0 0 1 " + at(R, 1) + "L" + at(r, 1) + (r ? "A" + r + " " + r + " 0 0 0 " + at(r, -1) : "") + "z";
}
// The Bluetooth icon: crossed out when off, faint with nothing connected, else the device's own (`icon`).
function blue(on, icon) { return { kind: on && icon ? icon : "bluetooth", crossed: !on, faint: !on || !icon }; }

// How much of a battery `inside` wide is filled, never quite empty.
function charge(pct, inside) { return Math.max(2, Math.min(inside, inside * (+pct || 0) / 100)); }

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
// The battery's colour: green plugged in, red at 15 % and below (as on the island), else the ink.
var RED_DARK = "#c92a2a";
function tone(pct, plugged, ink) { var t = P.batteryTone(pct, plugged); return t === "teal" ? green(ink) : t === "red" ? (dark(ink) ? RED_DARK : P.RED) : ink; }
// The colour behind the icons, for what is cut out of them (the number in the battery).
// Without a pill it is only the opposite of the ink.
function hole(p, backed, open) { return backed || open ? p.back : dark(p.ink) ? "#ffffff" : "#16171a"; }
function onIt(fill) { return dark(fill) ? "#ffffff" : "#000000"; }

// What the button says to a screen reader.
// device: the connected one's name, "" for none; bt: null without Bluetooth.
function words(net, name, bt, device, pct, charging) {
    var out = [net.kind === "cable" ? "Cable connected" : net.crossed ? "Wi-Fi off" : net.bars ? "Wi-Fi " + (name || "connected") : "Wi-Fi not connected"];
    if (bt) out.push(bt.crossed ? "Bluetooth off" : device ? device + " connected" : "no Bluetooth device");
    if (pct >= 0) out.push("battery " + pct + " percent" + (charging ? ", charging" : ""));
    return "Controls: " + out.join(", ");
}
