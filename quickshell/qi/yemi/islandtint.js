.pragma library
// YEMI-Shell: the island's material (owner, 2026-12-26): "solid", the island's own grey (islandstyle.js), or
// "dynamic", that grey leaning toward the wallpaper's colours from the dominance theme engine (colors.json, the
// same scheme the original pill uses): about 45 % of the way to the scheme's dark surfaces, so it follows every
// wallpaper but never goes deep (the full scheme was too deep a green on the owner's wallpaper). Later:
// "transparent" and "glass". Read through singletons/IslandTint.qml; tested in tests/js/islandtint.test.js.

var MATERIALS = ["solid", "dynamic"];
function normMaterial(v) { return MATERIALS.indexOf(v) >= 0 ? v : "dynamic"; }
var LEAN = 0.45;

function hex2(n) { var s = Math.round(Math.max(0, Math.min(255, n))).toString(16); return s.length < 2 ? "0" + s : s; }
function parse(c) {
    var s = String(c || "").replace("#", "");
    if (s.length === 8) s = s.slice(2);                 // #aarrggbb: drop the alpha
    if (!/^[0-9a-fA-F]{6}$/.test(s)) return null;
    return [parseInt(s.slice(0, 2), 16), parseInt(s.slice(2, 4), 16), parseInt(s.slice(4, 6), 16)];
}
// a toward b by t (0..1), as "#rrggbb"; a bad b gives a unchanged
function mix(a, b, t) {
    var x = parse(a), y = parse(b);
    if (!x) return String(a);
    if (!y) return "#" + hex2(x[0]) + hex2(x[1]) + hex2(x[2]);
    var k = Math.max(0, Math.min(1, +t || 0));
    return "#" + hex2(x[0] + (y[0] - x[0]) * k) + hex2(x[1] + (y[1] - x[1]) * k) + hex2(x[2] + (y[2] - x[2]) * k);
}

// The island's colours for a material. base: islandstyle.js C plus the pop-up grey; scheme: colors.json "dark".
// Each grey leans toward the scheme surface of about the same depth.
var PAIRS = {
    island: "surface_container_high", islandTop: "surface_container_high", pop: "surface_container_high",
    cardTop: "surface_container_highest", cardBottom: "surface_container_high",
    pill: "surface_container_highest", pillHover: "surface_container_highest",
    well: "surface_container", track: "surface_container_high"
};
function colours(material, base, scheme) {
    var out = {}, dyn = normMaterial(material) === "dynamic" && scheme && typeof scheme === "object";
    for (var k in PAIRS) out[k] = dyn ? mix(base[k], scheme[PAIRS[k]], LEAN) : base[k];
    return out;
}
