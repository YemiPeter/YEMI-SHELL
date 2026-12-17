// Which bar style the shell loads. Anything that is not exactly "island"
// (a typo, an old flags.json, a missing key) falls back to the pill.
function normalizeBarStyle(v) {
    return v === "island" ? "island" : "pill";
}

// Whether PillOverlay draws (and takes input for) the pill. In the pill
// style always. In the island style ("surfaces only") just while a surface
// is open (settings, launcher...) or the quick-record chooser/countdown runs,
// which are pill modes with no surface and would otherwise be invisible.
function pillShown(surfacesOnly, surfaceOpen, mode) {
    if (!surfacesOnly) return true;
    return surfaceOpen || mode === "quickChoose" || mode === "quickCount";
}
