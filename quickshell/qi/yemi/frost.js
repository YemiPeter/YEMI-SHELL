// YEMI-Shell: "frosted" glass, the owner's reference (2026-12-21): soft frosted panels like the
// widgets in docs/reference, no lens. Quickintosh's liquid glass bends the edges like a concave lens
// (magnify), splits colours at the rim (rgb drift) and is clear; this keeps its blur and rim and
// drops the lens. Two tones: light (white frost over the wallpaper's colours) and dark (tinted dark).
// Used by qi/services/Theme.qml glassValue() (patched by tools/qi-yemi.py) while Flags.glassFrost is
// on; a value set for one element in Settings still wins. Pure: tests/js/qi-frost.test.js.
.pragma library

var LIGHT = {
    refractionWidth: 10,        // only sets the width of the rim band now (no lens)
    magnifyGlassStrength: 0,    // no concave lens
    rgbDriftStrength: 0,        // no colour fringes at the edge
    highlightWidth: 1.6,        // a thin bright rim, brightest at the top
    highlightStrength: 0.45,
    saturation: 1.15,           // the wallpaper's colours stay alive through the frost
    materialOpacity: 1,
    centerOpacity: 1,
    blurRadius: 6,              // soft, well frosted
    tintAlpha: 0.16             // white frost
};

var DARK = {
    refractionWidth: 10,
    magnifyGlassStrength: 0,
    rgbDriftStrength: 0,
    highlightWidth: 1.4,
    highlightStrength: 0.22,    // a quieter rim on dark glass
    saturation: 1.05,
    materialOpacity: 1,
    centerOpacity: 1,
    blurRadius: 6,
    tintAlpha: 0.42             // tinted dark
};

// The frosted value for a glass dial, or undefined when frost does not set it.
function value(key, dark) {
    var t = dark ? DARK : LIGHT;
    return Object.prototype.hasOwnProperty.call(t, key) ? t[key] : undefined;
}

// The frost tint: white on light glass, black on dark glass.
function tint(dark, alpha) {
    return dark ? { r: 0, g: 0, b: 0, a: alpha } : { r: 1, g: 1, b: 1, a: alpha };
}
