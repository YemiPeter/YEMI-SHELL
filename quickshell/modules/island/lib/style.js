// Which bar style the shell loads: "pill", "island", or "mac" (YEMI SHELL's
// whole desktop, qi/yemi/YemiShellRoot.qml). Anything else (a typo, an old
// flags.json, a missing key) falls back to the pill.
// The Mac style was saved under this name until 2026-12-28 (scripts/migrate-names.sh renames it in flags.json).
// The Mac tile in Settings saved "yemi-shell" by mistake until 2026-12-29; the same script puts that right too.
var OLD_MAC = ["quick" + "intosh", "yemi-shell"];
function normalizeBarStyle(v) {
    if (OLD_MAC.indexOf(v) >= 0) return "mac";
    return v === "island" || v === "mac" ? v : "pill";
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

// Who shows the date and time (owner, 2026-12-28): never both. In the Mac style the bar's right side has them and the
// closed island shows no clock, unless "Date and time on the island" is on (Flags.islandTime): then the island has them
// and the bar's go. With the resting clock off the island has nowhere to show them, so they stay on the bar.
// The Dynamic Island style has no bar, so there the island always shows them.
function islandShowsTime(barStyle, islandTime, restClock) {
    if (normalizeBarStyle(barStyle) !== "mac") return true;
    return islandTime === true && restClock !== "off";
}
