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
