// Which notifications the island banners, and for how long. The shell's one
// notification server (modules/pill/Singletons/Notifs.qml) decides what pops
// up (Do Not Disturb with critical passthrough, startup noise, reloads); the
// island banners exactly those popups, once each.
// `critical` is the NotificationUrgency.Critical value, passed in so this
// file needs no Quickshell import.

// Popups not bannered yet (seen: { id: true }), oldest first.
function newPopups(popups, seen) {
    var out = [];
    var list = popups || [];
    var done = seen || {};
    for (var i = 0; i < list.length; i++) {
        var p = list[i];
        if (p && !done[p.id]) out.push(p);
    }
    return out;
}

// Milliseconds the banner stays; 0 = until handled (critical).
function bannerDuration(n, defaultMs, critical) {
    if (n.urgency === critical) return 0;
    if (n.expireTimeout > 0) return Math.max(2000, Math.min(15000, n.expireTimeout * 1000));
    return defaultMs;
}

// Activities priority latto used for notification banners.
function bannerPriority(n, critical) {
    return n.urgency === critical ? 95 : 65;
}
