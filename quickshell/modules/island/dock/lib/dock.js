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
