// What the island shows right now (IslandWindow.mode), as a pure function so
// it can be tested with Node. Precedence is latto's:
//   expanded > fullscreen (hidden, unless a notification is queued)
//   > the current activity > media (when always shown and playing) > idle.
// s = { expanded, fullscreen, notificationQueued, activityKind, mediaAlwaysShown, playing }
// `fullscreen` is already gated by Settings.hideInFullscreen.
function modeForKind(kind) {
    if (kind === "notification") return "notification";
    if (kind === "nowPlaying") return "media";
    if (kind === "claude") return "claude";
    return "alert";
}

function islandMode(s) {
    if (s.expanded) return "expanded";
    if (s.fullscreen) return s.notificationQueued ? "notification" : "hidden";
    if (s.activityKind) return modeForKind(s.activityKind);
    return s.mediaAlwaysShown === true && s.playing ? "media" : "idle";
}

// Size of the open island for a tab, in px at UI scale u. The media page is a
// card (reference card 7's layout at the Mac island card's width, see
// docs/ISLAND.md 9.3); the other pages keep latto's full size.
function expandedSize(tab, u) {
    var s = tab === "media" ? [440, 248] : [600, 276];
    return { width: Math.round(s[0] * u), height: Math.round(s[1] * u) };
}
