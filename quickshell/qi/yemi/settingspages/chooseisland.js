.pragma library
// YEMI-Shell: Settings → Bar & Island, the island's shape, looks and size (owner's design, 2026-12-26): what each button
// writes in rosa's island settings (qi/rosa/services/IslandConfig.qml). Plain logic so Node can test it
// (tests/js/chooseisland.test.js).

// The shape: Capsule (rosa's "island") or Notch, for the main screen and for other screens.
var SHAPES = [{ key: "island", label: "Capsule" }, { key: "notch", label: "Notch" }];
function shape(v) { return v === "notch" ? "notch" : "island"; }

// The resting look. Clean is rosa's "droppy" preset (plain black at rest); Glow is "classic" (a soft glow, an outline
// and the idle animation). "custom" is Glow with its parts set by hand in Advanced, so it shows as Glow and stays custom.
var RESTING = [{ key: "clean", label: "Clean", hint: "Plain, with nothing around it" },
               { key: "glow", label: "Glow", hint: "A soft glow, an outline and a little movement" }];
function resting(preset) { return preset === "droppy" || !preset ? "clean" : "glow"; }
function presetFor(key, current) {
    if (key === "clean") return "droppy";
    return current === "custom" ? "custom" : "classic";
}

// The material of the open island. Fade is rosa's "dynamic"; Liquid glass is shown but cannot be picked yet (the owner
// fixes it later).
var MATERIALS = [{ key: "dynamic", label: "Fade", hint: "From the wallpaper's colour down to black" },
                 { key: "black", label: "Solid black", hint: "Black all over" },
                 { key: "glass", label: "Liquid glass", hint: "Coming later", later: true }];
function material(v) { return v === "black" || v === "glass" ? v : "dynamic"; }

// The open island's size (rosa's limits).
var WIDTH = { from: 600, to: 1400, step: 20 };
var HEIGHT = { from: 200, to: 520, step: 10 };

// Other screens: only offered when there is more than one.
function showOtherScreens(count) { return (+count || 0) > 1; }
