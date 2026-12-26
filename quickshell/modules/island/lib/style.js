// Which bar style the shell loads: "pill", "island", or "quickintosh" (Quickintosh's
// whole desktop, qi/yemi/QuickintoshRoot.qml). Anything else (a typo, an old
// flags.json, a missing key) falls back to the pill.
function normalizeBarStyle(v) {
    return v === "island" || v === "quickintosh" ? v : "pill";
}

// The strip the island reserves at the top of its screen (docs/ISLAND.md
// item 1, option A): just the small island and the gap above it, so windows
// start below it. The open island grows over the windows for a moment.
// Nothing is reserved while a fullscreen window hides the island.
function islandReserve(topMargin, compactHeight, fullscreen) {
    return fullscreen ? 0 : topMargin + compactHeight;
}

// Which island the Island and Mac styles show. The owner's Original Island (modules/island/FirstIsland.qml, latto's
// with the media card) is PARKED (owner, 2026-12-26: "pack it one corner, don't let any of the code run till I want
// to revisit it"): while ORIGINAL_ISLAND_PARKED is true the Dynamic Mac Island (rosa's) is the only island, whatever
// flags.json says. To bring the Original Island back: set this to false (and offer it again in Settings → Dynamic
// Island → card 1, and in Ipc.qml islandKind).
var ORIGINAL_ISLAND_PARKED = true;
function islandKind(v) {
    if (ORIGINAL_ISLAND_PARKED) return "rosa";
    return v === "rosa" ? "rosa" : "island";
}
