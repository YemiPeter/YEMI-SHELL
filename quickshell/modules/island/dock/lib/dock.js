// The island style's macOS-style dock: which apps it shows, the hover wave
// (macOS "magnification"), and its two modes (always show / auto-hide).
// Plain functions so they can be tested with Node.

// Dock entries: pinned apps first (pinned order), then open apps that are not
// pinned, in the order their first window was seen. `windows` are
// { appId, focused } from the compositor's window list.
function dockItems(pinned, windows) {
    var items = [];
    var byId = {};
    function add(appId, isPinned) {
        if (!appId || byId[appId])
            return;
        byId[appId] = { appId: appId, pinned: isPinned, running: false, windows: 0, focused: false };
        items.push(byId[appId]);
    }
    var p = pinned || [];
    for (var i = 0; i < p.length; i++)
        add(p[i], true);
    var w = windows || [];
    for (var j = 0; j < w.length; j++) {
        if (!w[j] || !w[j].appId)
            continue;
        add(w[j].appId, false);
        var e = byId[w[j].appId];
        e.running = true;
        e.windows++;
        if (w[j].focused)
            e.focused = true;
    }
    return items;
}

// Scale of an icon centred at `center` with the pointer at `pointerX` (a
// negative pointerX means the pointer is not on the dock): `max` right under
// the cursor, falling off smoothly (cosine) to 1 at `range` px away.
function magnify(center, pointerX, max, range) {
    if (pointerX < 0)
        return 1;
    var d = Math.abs(pointerX - center);
    if (d >= range)
        return 1;
    return 1 + (max - 1) * (Math.cos(Math.PI * d / range) + 1) / 2;
}

// Space kept clear for the dock at the bottom of the screen.
function dockReserve(mode, shelfHeight, margin) {
    return mode === "always" ? shelfHeight + margin : 0;
}

// Whether the dock is up: always in "always" mode; in auto-hide only while the
// pointer touches the bottom edge or is on the dock (or a menu is open there).
function dockShown(mode, atEdge, inUse) {
    if (mode === "always")
        return true;
    return !!(atEdge || inUse);
}

// Right-click on a dock icon: pin it (added at the end) or unpin it. Returns
// a new array, so a property holding it notifies.
function togglePinned(list, appId) {
    var out = (list || []).slice();
    if (!appId)
        return out;
    var i = out.indexOf(appId);
    if (i >= 0)
        out.splice(i, 1);
    else
        out.push(appId);
    return out;
}

// { appId, focused } for one compositor window, or null. Handles Hyprland's
// and Niri's window shapes (the same fields the bar's app icons read).
function windowOf(tl, active, isNiri) {
    if (!tl)
        return null;
    var appId = (typeof tl.appId === "string" && tl.appId) ? tl.appId
        : (tl.wayland && typeof tl.wayland.appId === "string" && tl.wayland.appId) ? tl.wayland.appId
        : (typeof tl.app_id === "string" && tl.app_id) ? tl.app_id
        : tl.clazz ? tl.clazz
        : (tl.lastIpcObject && tl.lastIpcObject.class) ? tl.lastIpcObject.class
        : "";
    if (!appId)
        return null;
    var focused = false;
    if (isNiri) {
        focused = !!(active && active.id != null && tl.id != null && String(active.id) === String(tl.id))
            || tl.is_focused === true || tl.is_active === true;
    } else {
        focused = tl.activated === true
            || !!(active && active.address && tl.address && String(active.address) === String(tl.address));
    }
    return { appId: appId, focused: focused };
}

// Icon names to try for an app, best first: its desktop entry's Icon=, the
// app id, the app id in lower case, and the part after the last dot
// ("com.microsoft.VSCode" -> "VSCode"), each once.
function iconNames(appId, entryIcon) {
    var out = [];
    function add(n) { if (n && out.indexOf(n) < 0) out.push(n); }
    add(entryIcon);
    if (appId) {
        add(appId);
        add(appId.toLowerCase());
        var tail = appId.split(".").pop();
        add(tail);
        add(tail.toLowerCase());
    }
    return out;
}
