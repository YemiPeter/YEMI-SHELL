// Which bar style the shell loads. Anything that is not exactly "island"
// (a typo, an old flags.json, a missing key) falls back to the pill.
function normalizeBarStyle(v) {
    return v === "island" ? "island" : "pill";
}

// The strip the island reserves at the top of its screen (docs/ISLAND.md
// item 1, option A): just the small island and the gap above it, so windows
// start below it. The open island grows over the windows for a moment.
// Nothing is reserved while a fullscreen window hides the island.
function islandReserve(topMargin, compactHeight, fullscreen) {
    return fullscreen ? 0 : topMargin + compactHeight;
}
