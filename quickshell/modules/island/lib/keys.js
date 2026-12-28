// In the island bar style every key and `qs ipc call pill <screen>` request is
// answered by the island (docs/ISLAND.md items 3 and 4): this maps a pill
// screen name to the island tab that does the same job, or "" when the
// island has no version yet (that request then does nothing).
var TABS = {
    clipboard: "clipboard",
    calendar: "calendar",
    media: "media",
    sysmon: "stats",
    settings: "settings",
    link: "overview",
    bluetooth: "overview",
    battery: "overview"
};

function islandTabFor(surface) {
    return Object.prototype.hasOwnProperty.call(TABS, surface) ? TABS[surface] : "";
}

// The launcher and the wallpaper picker are full-screen windows of their own
// (modules/island/launcher), each on its own key: this gives the page a pill
// screen request opens there, or "". The Mac style has the launcher only.
var PANES = {
    launcher: "apps",
    wallpaper: "walls"
};

function launcherPaneFor(surface, style) {
    if (style === "mac" && surface !== "launcher") return "";
    return Object.prototype.hasOwnProperty.call(PANES, surface) ? PANES[surface] : "";
}
