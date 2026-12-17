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
