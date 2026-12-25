.pragma library
// YEMI-Shell: the island's Clipboard page (owner, 2026-12-25), in place of rosa's clipboard (page 7). Two looks:
// "board" (layout C, the default): your pinned clips on a wide card on top, the rest as a board of small
// tiles; "row" (layout A): a sliding row of lifted cards. Chosen by Flags.islandClipLook (a switch later).
// Clips come from rosa's ShelfState.clips (island-shelf/backend.py: path, text, image, kind text|image|link|
// color, pinned, favorite, tags, sourceApp, added). Plain logic here so Node can test it
// (tests/js/notchclip.test.js).

var LOOKS = ["board", "row"];
function look(v) { return LOOKS.indexOf(v) >= 0 ? v : "board"; }

// Sizes on the island (scale 1): the same body as Weather and Notifications.
var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
var HEAD_H = 26;              // filters and search
var PIN_H = 56;               // the pinned card (board)
var COLS = 6;                 // board tiles in a row
var TILE_H = 70;
var CARD_W = 178;             // a card in the row (look A)
var INNER_W = WIDTH - MARGIN;
var TILE_W = (INNER_W - (COLS - 1) * GAP) / COLS;

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// The filters along the top: all, favourites, then by kind. glyph: Material Design Icons.
var FILTERS = [
    { key: "all", label: "All", glyph: "" },
    { key: "favorite", label: "Favourites", glyph: "\u{f02d1}" },
    { key: "color", label: "Colours", glyph: "\u{f03d8}" },
    { key: "link", label: "Links", glyph: "\u{f0337}" },
    { key: "image", label: "Pictures", glyph: "\u{f02e9}" },
    { key: "code", label: "Code", glyph: "\u{f0169}" },
    { key: "text", label: "Text", glyph: "\u{f0284}" }
];
var GLYPH = { text: "\u{f0284}", link: "\u{f0337}", color: "\u{f03d8}", image: "\u{f02e9}", code: "\u{f0169}" };

// A clip's kind: the backend's, and code told apart from text (rosa's rule). #abc counts as a colour too.
var CODE = /^(?:func|function|class|def|import|export|const|let|var|async|local|package|public)\s+\w+|^#include\s*[<"]|^\{\s*"[^"]+"\s*:|=>\s*\{|\b(?:print|console\.log)\s*\(/m;
function kind(item) {
    if (!item) return "text";
    if (item.kind && item.kind !== "text") return item.kind;
    var t = String(item.text || "").trim();
    if (/^#[a-f0-9]{3}$/i.test(t)) return "color";
    if (/^https?:\/\/\S+$/i.test(t)) return "link";
    if (CODE.test(t)) return "code";
    return "text";
}

// The clips a filter and a search show, in the backend's order (pinned and favourites first, then newest).
function filter(items, category, query) {
    var q = String(query || "").toLowerCase().trim();
    return (items || []).filter(function (x) {
        var k = kind(x);
        if (category === "favorite" ? !x.favorite : category && category !== "all" && k !== category) return false;
        if (!q) return true;
        return [x.text, k, x.sourceApp, (x.tags || []).join(" ")].join(" ").toLowerCase().indexOf(q) >= 0;
    });
}
function pinned(items) { return (items || []).filter(function (x) { return x.pinned; }); }
// The board shows pinned clips on their own card, so its tiles are the rest.
function unpinned(items) { return (items || []).filter(function (x) { return !x.pinned; }); }

// A link's parts: "github.com" and "/YemiPeter/YEMI-SHELL" (no "user@" in front of the host).
function host(url) {
    return String(url || "").trim().replace(/^https?:\/\//i, "").split(/[/?#]/)[0].split("@").pop();
}
function linkPath(url) {
    var s = String(url || "").trim().replace(/^https?:\/\//i, "");
    var i = s.search(/[/?#]/);
    return i < 0 ? "" : s.slice(i);
}

// Text or white on a colour swatch, whichever reads.
function ink(hex) {
    var h = String(hex || "").replace("#", "");
    if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    if (!/^[0-9a-f]{6}$/i.test(h)) return "#ffffff";
    var r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
    return (r * 0.299 + g * 0.587 + b * 0.114) / 255 > 0.53 ? "#111114" : "#ffffff";
}

// Code with colours, as Qt's StyledText: the text escaped first, then only <font> and <br> added (rosa's rule).
function highlight(code) {
    return String(code || "").slice(0, 600).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        .replace(/\b(?:func|function|class|def|return|import|export|const|let|var|async|local|package|public|if|else|for|in|true|false|null)\b|\b\d+\b|"[^"\n]*"|'[^'\n]*'/g,
            function (part) { return '<font color="' + (/^["']/.test(part) ? "#ffad86" : /^\d/.test(part) ? "#94d6fc" : "#d79bff") + '">' + part + "</font>"; })
        .replace(/\n/g, "<br>").replace(/  /g, "&nbsp;&nbsp;");
}

// "now", "4m", "2h", "3d" from the backend's added time (seconds).
function age(addedSec, nowMs) {
    var m = Math.max(0, Math.floor((nowMs - (addedSec || 0) * 1000) / 60000));
    return m < 1 ? "now" : m < 60 ? m + "m" : m < 1440 ? Math.floor(m / 60) + "h" : Math.floor(m / 1440) + "d";
}

// One line for a clip in small places (the pinned card).
function line(item) {
    var k = kind(item);
    if (k === "image") return "Picture";
    if (k === "link") return host(item.text);
    return String(item.text || "").trim().split("\n")[0].slice(0, 120);
}

// What a card or tile says under its content: where it came from and when.
function from(item, nowMs) {
    var who = String(item && item.sourceApp || "");
    var k = kind(item);
    var what = who || (k === "code" ? "Code" : k === "image" ? "Picture" : k === "color" ? "Colour" : k === "link" ? "Link" : "Text");
    return what + " · " + age(item ? item.added : 0, nowMs);
}

// Clear all: every clip's path (all of them: pinned, favourites, whatever the filter shows), each once.
function allPaths(items) {
    var out = [];
    (items || []).forEach(function (x) { if (x && x.path && out.indexOf(x.path) < 0) out.push(x.path); });
    return out;
}
// How long Clear all waits for its second tap (ms).
var CLEAR_ARM_MS = 3000;

// How long the "Copied" mark stays on a clip (ms).
var COPIED_MS = 1400;
