// YEMI-Shell: the date and time on the bar's right side (owner, 2026-12-28: designs 1, 3, 4, 5, 6 and 7 of the seven
// shown; 7 with a choice of four fonts). The first of each list is the default. Tested in tests/js/barclock.test.js.
var DESIGNS = [
    { key: "twotone", label: "Two tones" },     // 1: one island pill, the date, bright hours, softer minutes
    { key: "tiles", label: "Flip tiles" },      // 3: one island pill, the date, flip-clock tiles
    { key: "light", label: "Thin" },            // 4: one island pill, thin 12-hour numbers
    { key: "badge", label: "Day badge" },       // 5: one island pill, the day in a badge of the accent
    { key: "split", label: "Two pills" },       // 6: the date and the time in a pill each
    { key: "plain", label: "No pill" }          // 7: letters straight on the bar, in the font picked below
];
// size: the date's; the time is 1 px bigger
var FONTS = [
    { key: "grotesk", label: "Space Grotesk", family: "Space Grotesk", size: 14, weight: 600 },
    { key: "oxanium", label: "Oxanium", family: "Oxanium", size: 14, weight: 600 },
    { key: "condensed", label: "Roboto Condensed", family: "Roboto Condensed", size: 14, weight: 600 },
    { key: "mono", label: "JetBrains Mono", family: "JetBrainsMono Nerd Font", size: 12, weight: 600 }
];
function pick(list, key) { for (var i = 0; i < list.length; i++) if (list[i].key === key) return list[i]; return list[0]; }
function design(key) { return pick(DESIGNS, key).key; }
function label(key) { return pick(DESIGNS, key).label; }
function font(key) { return pick(FONTS, key); }
// the narrow designs leave the month out
function dateFormat(key) { var d = design(key); return d === "light" || d === "badge" ? "ddd d" : "ddd d MMM"; }

if (typeof module !== "undefined") module.exports = { DESIGNS: DESIGNS, FONTS: FONTS, design: design, label: label, font: font, dateFormat: dateFormat };
