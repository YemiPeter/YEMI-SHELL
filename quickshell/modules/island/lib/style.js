// Which bar style the shell loads. Anything that is not exactly "island"
// (a typo, an old flags.json, a missing key) falls back to the pill.
function normalizeBarStyle(v) {
    return v === "island" ? "island" : "pill";
}
