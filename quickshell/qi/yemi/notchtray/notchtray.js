.pragma library
// YEMI-Shell: the island's File tray (owner, 2026-12-25), rosa's file tray in the island's one design. Three
// looks, all built, one shown (Flags.islandTrayLook; a Settings switch comes later, docs/ISLAND-TODO.md):
//   big   (B, the default): the chosen file big on one card with its keys, every file as a tile beside it
//   shelf (A): a row of lifted file cards with pills under them
//   list  (C): a list of files, the chosen file's keys and a drop well beside it
// Plain logic here so Node can test it (tests/js/notchtray.test.js).

var LOOKS = ["big", "shelf", "list"];
var LOOK_NAMES = { big: "Big file", shelf: "File shelf", list: "File list" };
function normLook(v) { return LOOKS.indexOf(v) >= 0 ? v : "big"; }

// Every look sits on the island at one size (scale 1), like Weather and Home.
var WIDTH = 800;
var HEIGHT = 300;
var MARGIN = 44;
var GAP = 10;
function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// What a file is, for its picture: a photo shows itself; the rest get a glossy badge.
var IMAGE = /\.(png|jpe?g|gif|webp|bmp|svg|avif|heic|tiff?)$/i;
var VIDEO = /\.(mp4|mkv|webm|mov|avi|m4v)$/i;
var AUDIO = /\.(mp3|flac|ogg|opus|wav|m4a|aac)$/i;
var ARCHIVE = /\.(zip|tar|gz|tgz|xz|zst|bz2|7z|rar)$/i;
var TEXT = /\.(txt|md|json|qml|js|py|sh|toml|ya?ml|ini|conf|css|html|c|cpp|h|rs|go|lua|log)$/i;
function kind(item) {
    if (!item) return "other";
    if (item.directory) return "folder";
    var name = String(item.name || item.path || ""), mime = String(item.mime || "");
    if (/^image\//.test(mime) || IMAGE.test(name)) return "photo";
    if (/^video\//.test(mime) || VIDEO.test(name)) return "video";
    if (/^audio\//.test(mime) || AUDIO.test(name)) return "audio";
    if (mime === "application/pdf" || /\.pdf$/i.test(name)) return "pdf";
    if (/zip|x-tar|compressed|x-7z|rar/.test(mime) || ARCHIVE.test(name)) return "zip";
    if (/^text\//.test(mime) || TEXT.test(name)) return "text";
    return "other";
}
// Badge colours (top, bottom) and Material Design glyphs per kind.
var TINT = {
    photo: ["#ffa94d", "#e8590c"], video: ["#b197fc", "#7048e8"], audio: ["#f783ac", "#c2255c"],
    pdf: ["#ff6b6b", "#c92a2a"], zip: ["#ffd43b", "#f08c00"], text: ["#e9ecef", "#adb5bd"],
    folder: ["#74c0fc", "#1c7ed6"], other: ["#adb5bd", "#495057"]
};
var GLYPH = {
    photo: "\u{f02e9}", video: "\u{f0567}", audio: "\u{f075a}", pdf: "\u{f0226}", zip: "\u{f05c4}",
    text: "\u{f0219}", folder: "\u{f024b}", other: "\u{f0214}"
};
function tint(k) { return TINT[k] || TINT.other; }
function glyph(k) { return GLYPH[k] || GLYPH.other; }
// Text badges are pale: their glyph is dark.
function glyphInk(k) { return k === "text" ? "#343a40" : "#ffffff"; }

function sizeText(n) {
    var v = Math.max(0, +n || 0);
    if (v < 1024) return v + " bytes";
    if (v < 1048576) return Math.round(v / 1024) + " KB";
    if (v < 1073741824) return (v / 1048576).toFixed(1) + " MB";
    return (v / 1073741824).toFixed(1) + " GB";
}
function plural(n, one, many) { return n + " " + (n === 1 ? one : many); }

// The short line under a file's name: a folder's item count, else its size.
function sizeLine(item) {
    if (!item) return "";
    return item.directory ? plural(item.count || 0, "item", "items") : sizeText(item.size);
}
// A second detail when there is one: a picture's size in pixels.
function detail(item) { return item && item.dimensions ? String(item.dimensions) : ""; }
// The folder a file came from ("/home/x/Downloads/a.png" -> "Downloads").
function folderOf(path) {
    var parts = String(path || "").replace(/\/+$/, "").split("/");
    return parts.length > 1 ? parts[parts.length - 2] : "";
}
// The chosen file's full line: size · pixels · from its folder.
function bigLine(item) {
    if (!item) return "";
    var bits = [sizeLine(item)];
    if (detail(item)) bits.push(detail(item));
    if (folderOf(item.path)) bits.push("from " + folderOf(item.path));
    return bits.join("  ·  ");
}

// The tray's count line: "7 files · 1 pinned"; and the total size of what is not a folder.
function summary(items) {
    var list = items || [], pinned = 0;
    for (var i = 0; i < list.length; i++) if (list[i].pinned) pinned++;
    var s = plural(list.length, "file", "files");
    return pinned ? s + "  ·  " + pinned + " pinned" : s;
}
function totalSize(items) {
    var t = 0;
    (items || []).forEach(function (it) { if (!it.directory) t += +it.size || 0; });
    return t;
}

// The chosen file: the first selected path still in the tray, else the newest (first) file.
function chosen(items, selected) {
    var list = items || [], sel = selected || [];
    for (var i = 0; i < sel.length; i++)
        for (var j = 0; j < list.length; j++) if (list[j].path === sel[i]) return list[j];
    return list.length ? list[0] : null;
}
// Click: a plain click picks one file; with Ctrl or in select mode it adds or drops that file.
function choose(selected, path, many) {
    var sel = (selected || []).slice();
    if (!many) return [path];
    var i = sel.indexOf(path);
    if (i >= 0) sel.splice(i, 1); else sel.push(path);
    return sel;
}
