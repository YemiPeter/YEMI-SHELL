// Glass in the Quickintosh style, done by Hyprland (YEMI-Shell). Pure logic, tested in
// tests/js/qi-glass.test.js; qi/yemi/CompositorGlass.qml runs it.
//
// Quickintosh's own glass captures the screen behind each panel; that capture is off here
// (the shell died after screencopy failures, 2026-12-21). Instead every panel paints a
// see-through fill (Flags.qiGlassOpacity) and Hyprland blurs what is behind it:
//   "frosted": layer rules with blur on for every Quickintosh layer, and Hyprland's blur
//              size set to Flags.qiGlassFrost (global: see-through windows get it too;
//              your own size comes back when the Mac style or Frosted is left);
//   "clear":   layer rules that leave nothing to blur: ignore_alpha 0.99 means "blur only where a
//              pixel is fully opaque", which a see-through panel never is. (blur = false alone is
//              not enough: Hyprland still blurs when any static rule in hypr/modules/rules.lua or
//              shell-layers.lua says blur; a later ignore_alpha does win. Checked live 2026-12-22.)
// Rules are added live with `hyprctl eval`. Hyprland's rule objects are read-only and can
// only be switched on or off, so each look is one cached set of rules: "clear", plus one
// "frosted" set per ignore_alpha step (at most 6). Switching enables one set and disables
// the rest; nothing piles up while the slider moves.
.pragma library

var MIN_OPACITY = 0.10;
var MAX_OPACITY = 1.00;
var STEP = 0.05;
var DEFAULT_OPACITY = 0.45;
var MIN_FROST = 1;
var MAX_FROST = 20;
var DEFAULT_FROST = 8;
// Clear: blur only where a pixel is fully opaque (see above).
var CLEAR_IGNORE_ALPHA = "0.99";

// Every layer the Quickintosh style draws a glass panel on. Rosa's island (qs-island and
// its dashboard) keeps its own rule and switch (Flags.islandGlass).
var NAMESPACES = [
    "quickshell",                      // menu bar and other unnamed Quickshell layers
    "quickshell:dock", "quickshell:launcher", "quickshell:desktop",
    "quickshell:applemenu", "quickshell:globalmenu", "quickshell:statusmenu",
    "quickshell:cc", "quickshell:notifcenter", "quickshell:notifpopup",
    "quickshell:spotlight", "quickshell:ai", "quickshell:power", "quickshell:about",
    "quickshell:osd", "quickshell:btbattery", "quickshell:batteryosd",
    "quickshell:switcher", "quickshell:reload-popup",
    "quickintosh:notification-banners", "quickintosh:widget-gallery",
    "quickintosh:widget-editor", "quickintosh:control-gallery",
    "quickintosh:workspace-overview"
];

function normMode(mode) {
    return mode === "clear" ? "clear" : "frosted";
}

function round2(v) {
    return Math.round(v * 100) / 100;
}

// Opacity of the panels' fill, 0.10 to 1.00 on 0.05 steps; anything else falls back to the default.
function clampOpacity(v) {
    if (v === null || v === undefined || v === "") return DEFAULT_OPACITY;
    var n = Number(v);
    if (!isFinite(n)) return DEFAULT_OPACITY;
    n = Math.max(MIN_OPACITY, Math.min(MAX_OPACITY, n));
    return round2(Math.round(n / STEP) * STEP);
}

// One step up (dir > 0) or down (dir < 0), like the pill's Look screen.
function stepOpacity(v, dir) {
    return clampOpacity(clampOpacity(v) + (dir > 0 ? STEP : -STEP));
}

// Hyprland blur size for Frosted, 1 to 20 (the concept uses 10; Hyprland's default is 8).
function clampFrost(v) {
    if (v === null || v === undefined || v === "") return DEFAULT_FROST;
    var n = Number(v);
    if (!isFinite(n)) return DEFAULT_FROST;
    return Math.round(Math.max(MIN_FROST, Math.min(MAX_FROST, n)));
}

// Blur only where a pixel is at least half as opaque as the fill: the panel body is blurred,
// its soft shadow is not (no halo). 0.05 to 0.30 in 0.05 steps, so at most 6 frosted sets.
function ignoreAlpha(opacity) {
    var half = clampOpacity(opacity) / 2;
    var q = Math.floor(half / 0.05 + 1e-9) * 0.05;
    return round2(Math.max(0.05, Math.min(0.30, q)));
}

function setKey(mode, opacity) {
    return normMode(mode) === "clear" ? "clear" : "frosted-" + Math.round(ignoreAlpha(opacity) * 100);
}

function luaString(s) {
    return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
}

function anchored(ns) {
    return "^(" + ns.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")$";
}

var RESTORE_SIZE = "if _G.yemi_qi_blur_size ~= nil then hl.config({ decoration = { blur = { size = _G.yemi_qi_blur_size } } }) end";

// Lua that switches every set off and gives the owner's blur size back (the Mac style is closing).
function offLua() {
    return "for _, rules in pairs(_G.yemi_qi_glass or {}) do for _, r in ipairs(rules) do pcall(function() r:set_enabled(false) end) end end\n"
        + RESTORE_SIZE;
}

// Lua for `hyprctl eval`: switch to the set for this look, creating it the first time, and set
// the blur size. fresh = true switches off and forgets cached sets and the saved size
// (start-up, and after a Hyprland config reload, which drops live rules and resets the size).
// stamp keeps rule names unique across such restarts.
function applyLua(mode, opacity, frost, fresh, stamp) {
    var key = setKey(mode, opacity);
    var frosted = key !== "clear";
    var tag = stamp === undefined ? "" : "-" + String(stamp);
    var lines = [];
    if (fresh) {
        lines.push("for _, rules in pairs(_G.yemi_qi_glass or {}) do for _, r in ipairs(rules) do pcall(function() r:set_enabled(false) end) end end");
        lines.push("_G.yemi_qi_glass = nil");
        lines.push("_G.yemi_qi_blur_size = nil");
    }
    lines.push("if _G.yemi_qi_blur_size == nil then _G.yemi_qi_blur_size = hl.get_config(\"decoration.blur.size\") end");
    lines.push("_G.yemi_qi_glass = _G.yemi_qi_glass or {}");
    lines.push("local sets, want = _G.yemi_qi_glass, " + luaString(key));
    lines.push("for k, rules in pairs(sets) do if k ~= want then for _, r in ipairs(rules) do pcall(function() r:set_enabled(false) end) end end end");
    lines.push("if sets[want] then for _, r in ipairs(sets[want]) do r:set_enabled(true) end else");
    lines.push("  local rules = {}");
    for (var i = 0; i < NAMESPACES.length; i++) {
        var ns = NAMESPACES[i];
        var rule = "{ name = " + luaString("yemi-qi-glass-" + key + "-" + ns + tag) +
            ", match = { namespace = " + luaString(anchored(ns)) + " }, blur = " + (frosted ? "true" : "false") +
            ", ignore_alpha = " + (frosted ? ignoreAlpha(opacity).toFixed(2) : CLEAR_IGNORE_ALPHA) + " }";
        lines.push("  table.insert(rules, hl.layer_rule(" + rule + "))");
    }
    lines.push("  sets[want] = rules");
    lines.push("end");
    if (frosted)
        lines.push("hl.config({ decoration = { blur = { size = " + clampFrost(frost) + " } } })");
    else
        lines.push(RESTORE_SIZE);
    return lines.join("\n");
}

// Panel fill: black (dark appearance) or white (light) at the chosen opacity.
function fill(opacity, light) {
    var a = clampOpacity(opacity);
    return light ? { r: 1, g: 1, b: 1, a: a } : { r: 0, g: 0, b: 0, a: a };
}
