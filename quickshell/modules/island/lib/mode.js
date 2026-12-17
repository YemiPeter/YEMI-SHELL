// What the island shows right now (IslandWindow.mode), as a pure function so
// it can be tested with Node. Precedence is latto's:
//   a pill surface open on this monitor (hidden, so the island never covers
//   Settings or the launcher) > expanded > fullscreen (hidden, unless a notification is queued)
//   > the current activity > media (when always shown and playing) > idle.
// s = { surfaceOpen, expanded, fullscreen, notificationQueued, activityKind, mediaAlwaysShown, playing }
// `fullscreen` is already gated by Settings.hideInFullscreen.
function modeForKind(kind) {
    if (kind === "notification") return "notification";
    if (kind === "nowPlaying") return "media";
    if (kind === "claude") return "claude";
    return "alert";
}

function islandMode(s) {
    if (s.surfaceOpen) return "hidden";
    if (s.expanded) return "expanded";
    if (s.fullscreen) return s.notificationQueued ? "notification" : "hidden";
    if (s.activityKind) return modeForKind(s.activityKind);
    return s.mediaAlwaysShown === true && s.playing ? "media" : "idle";
}
