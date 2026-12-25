.pragma library
// YEMI-Shell: the island's Storage page (owner, 2026-12-25), rosa's storage page in the island's one design:
// a disk card (used, free of total, rosa's dotted bar), the biggest folders (read with du, never changed), and
// tiles for rosa's cleanup review, generated previews and app manager. Plain logic here so Node can test it
// (tests/js/notchstorage.test.js).

var WIDTH = 800;
var HEIGHT = 300;
var DOTS = 64 * 6;        // rosa's dotted bar: 64 across, 6 down

function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

// Bytes as the owner reads them: "312 GB", "4.2 GB", "820 MB", "12 KB".
function bytes(n) {
    var v = Math.max(0, +n || 0);
    if (v >= 1e12) return (v / 1e12).toFixed(1) + " TB";
    if (v >= 1e10) return Math.round(v / 1e9) + " GB";
    if (v >= 1e9) return (v / 1e9).toFixed(1) + " GB";
    if (v >= 1e6) return Math.round(v / 1e6) + " MB";
    if (v >= 1e3) return Math.round(v / 1e3) + " KB";
    return v + " B";
}
function share(part, total) { return total > 0 ? Math.max(0, Math.min(1, part / total)) : 0; }
function percent(part, total) { return Math.round(share(part, total) * 100); }
// How many of rosa's dots are lit for the used space.
function litDots(used, total) { return Math.round(share(used, total) * DOTS); }
// Warn when the disk is nearly full.
function level(used, total) { var p = share(used, total); return p >= 0.95 ? "bad" : p >= 0.85 ? "warn" : "good"; }
function freeLine(free, total) { return bytes(free) + " free of " + bytes(total); }

// The folders the page measures, relative to home, with their names and glyphs.
var FOLDERS = [
    { rel: "Downloads", name: "Downloads", glyph: "\u{f01da}" },
    { rel: "Pictures", name: "Pictures", glyph: "\u{f02e9}" },
    { rel: "Videos", name: "Videos", glyph: "\u{f0567}" },
    { rel: "Documents", name: "Documents", glyph: "\u{f0219}" },
    { rel: "Music", name: "Music", glyph: "\u{f075a}" },
    { rel: ".cache", name: "Cache", glyph: "\u{f024b}" },
    { rel: ".local/share/Trash", name: "Trash", glyph: "\u{f0a7a}" }
];
function folderPaths(home) {
    var h = String(home || "").replace(/\/+$/, "");
    return FOLDERS.map(function (f) { return h + "/" + f.rel; });
}
// du -sb output ("123\t/home/y/Downloads" per line) as { path: bytes }.
function parseDu(text) {
    var out = {};
    String(text || "").split("\n").forEach(function (line) {
        var m = /^(\d+)\s+(.+)$/.exec(line.trim());
        if (m) out[m[2]] = Number(m[1]);
    });
    return out;
}
// The folders that exist, biggest first, each with its share of the biggest (for the bars).
function folderRows(sizes, home) {
    var h = String(home || "").replace(/\/+$/, "");
    var rows = FOLDERS.map(function (f) { var p = h + "/" + f.rel; return { name: f.name, glyph: f.glyph, path: p, size: sizes[p] }; })
                      .filter(function (r) { return typeof r.size === "number"; });
    rows.sort(function (a, b) { return b.size - a.size; });
    var top = rows.length ? rows[0].size : 0;
    rows.forEach(function (r) { r.part = share(r.size, top); });
    return rows;
}
