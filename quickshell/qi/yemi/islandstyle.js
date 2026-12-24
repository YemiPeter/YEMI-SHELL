.pragma library
// YEMI-Shell: the island's one design (owner, 2026-12-24: "the entire design of the island should be one";
// the Widget Strip design, docs/ISLAND-TODO.md) as shared values, so every card reads the same colours,
// corners, spacing, shadows and text sizes, and a change here changes the whole island. The accent is
// not here: it is the wallpaper's colour (QsSingletons.Theme.vermLit), read by each card.
// Tested in tests/js/islandstyle.test.js.

// Colours. "ink" is text on the accent.
var C = {
    island: "#17181b",          // the island behind lifted cards
    islandTop: "#1b1c20",       // its faint light from the top
    cardTop: "#393a41",         // a lifted card: lit from the top...
    cardBottom: "#24252a",      // ...and darker below, still lighter than the island
    pill: "#2b2c32",            // raised pills and round buttons
    pillHover: "#3d3e45",
    well: "#1f2024",            // a sunk area inside a card (an event row, a clipboard line)
    track: "#2a2b30",           // empty rings, bars and switches
    text: "#e8e8ec",
    textDim: "#8e8e93",
    textFaint: "#6b6b70",
    textOff: "#4a4a50",         // days outside the month
    ink: "#111111",
    shadow: "#e6000000",        // under a card
    shadowSoft: "#b3000000",    // under a pill or key
    good: "#4ade80",
    warn: "#f59e0b",
    bad: "#ef4444"
};

// Corners: rectangles with rounded corners, never ovals.
var R = { card: 20, island: 30, well: 12, key: 14 };

// Spacing: content sits `pad` inside a card, cards `gap` apart, the island leaves `margin` all round.
var S = { pad: 10, gap: 10, margin: 22 };

// Shadows (y offset and blur): resting card, lifted (dragged) card, pill, key.
var SHADOW = {
    card: { y: 4, blur: 16 },
    lifted: { y: 10, blur: 26 },
    pill: { y: 2, blur: 8 },
    key: { y: 3, blur: 9 }
};

// Text sizes: one short scale (the audit found 15 sizes on Home alone). Icons keep their own sizes.
var T = { xs: 10, sm: 11, md: 12, lg: 13, xl: 15, d1: 24, d2: 30, d3: 40 };

// The nearest step of the scale for an old size. Half sizes go up (11.5 -> 12); a size exactly between
// two steps further apart goes down, so nothing grows (14 -> 13).
function step(px) {
    var v = Number(px), best = "md", diff = Infinity;
    for (var k in T) {
        var d = Math.abs(T[k] - v);
        if (d < diff || (d === diff && d === 0.5 && T[k] > T[best])) { best = k; diff = d; }
    }
    return best;
}

var ICON_FONT = "Material Design Icons";
