.pragma library
// YEMI-Shell: the island's Notifications page (owner, 2026-12-25), in place of rosa's list (page 4). Two looks:
// "apps" (layout B, the default): your apps down the left with their counts, the chosen app's notifications
// on a big lifted card on the right; "stacks" (layout C, later): a card stack per app that spreads out when
// tapped. Chosen by Flags.islandNotifLook. Plain logic here so Node can test it (tests/js/notchnotif.test.js).

var LOOKS = ["apps", "stacks"];
function look(v) { return LOOKS.indexOf(v) >= 0 ? v : "apps"; }

// Sizes on the island (scale 1): the same body as Weather and Stats.
var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
var SIDE_W = 200;          // the apps column
var CARD_H = HEIGHT - MARGIN;
var APP_ROW = 42;          // one app in the column
var APP_GAP = 8;
var PILLS_H = 28;          // Do not disturb and Clear all under the apps
var MAIN_W = WIDTH - MARGIN - SIDE_W - GAP;

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// Rosa's groups (apps first, then system: battery, updates...) as one list of apps, newest app first.
// Each: { app, items (newest first), count, newest (received time) }. received(n) gives a notification's time.
function apps(appGroups, systemGroups, received) {
    var out = [];
    [appGroups || [], systemGroups || []].forEach(function (list) {
        for (var i = 0; i < list.length; i++) {
            var g = list[i];
            var items = Array.prototype.slice.call(g && g.items ? g.items : []);
            if (!items.length) continue;
            var newest = 0;
            for (var j = 0; j < items.length; j++) newest = Math.max(newest, received ? Number(received(items[j])) || 0 : 0);
            out.push({ app: String(g.appName || "Unknown"), items: items, count: items.length, newest: newest });
        }
    });
    out.sort(function (a, b) { return b.newest - a.newest; });   // the app that spoke last on top
    return out;
}

function total(list) {
    var n = 0;
    for (var i = 0; i < (list || []).length; i++) n += list[i].count;
    return n;
}

// The app shown on the right: the one picked if it is still there, else the newest.
function pick(list, chosen) {
    if (!list || !list.length) return "";
    for (var i = 0; i < list.length; i++) if (list[i].app === chosen) return chosen;
    return list[0].app;
}
function itemsOf(list, app) {
    for (var i = 0; i < (list || []).length; i++) if (list[i].app === app) return list[i].items;
    return [];
}

// "now", "5m", "3h", else a short date.
var MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
function age(received, now) {
    var m = Math.max(0, Math.floor((now - received) / 60000));
    if (m === 0) return "now";
    if (m < 60) return m + "m";
    if (m < 1440) return Math.floor(m / 60) + "h";
    var d = new Date(received);
    return d.getDate() + " " + MON[d.getMonth()];
}

// Notification text without markup (body text may carry <b>, <br>, links).
function plain(text) {
    return String(text || "").replace(/<br\s*\/?\s*>/gi, "\n").replace(/<[^>]*>/g, "")
        .replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").trim();
}

// Two letters for an app with no icon: "Discord" -> "DI", "Visual Studio Code" -> "VS".
function initials(name) {
    var words = String(name || "?").trim().split(/\s+/);
    var s = words.length > 1 ? words[0][0] + words[1][0] : words[0].slice(0, 2);
    return s.toUpperCase();
}

// A steady colour per app (for the letters tile), from its name.
var TINTS = [["#7289ff", "#4752c4"], ["#4dabf7", "#1864ab"], ["#ff8787", "#c92a2a"], ["#51cf66", "#2b8a3e"],
             ["#ffa94d", "#d9480f"], ["#da77f2", "#862e9c"], ["#38d9a9", "#087f5b"], ["#adb5bd", "#495057"]];
function tint(name) {
    var h = 0, s = String(name || "");
    for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0;
    return TINTS[h % TINTS.length];
}

// The buttons a notification offers, without the reply and the default (tapping the row does that).
function buttons(actions) {
    var out = [];
    var list = Array.prototype.slice.call(actions || []);
    for (var i = 0; i < list.length; i++) {
        var a = list[i];
        if (!a || a.identifier === "inline-reply" || a.identifier === "default") continue;
        out.push(a);
    }
    return out.slice(0, 3);
}

// A swipe this far (px) dismisses a row.
function swipeDismiss(dx, width) { return Math.abs(dx) > Math.max(58, width * 0.3); }
