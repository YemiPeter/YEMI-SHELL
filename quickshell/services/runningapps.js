.pragma library
// YEMI-Shell: which apps run, from the compositor's list of windows (RunningApps.qml). Tests: tests/js/runningapps.test.js.

function appId(tl) {
    if (!tl) return "";
    if (typeof tl.appId === "string" && tl.appId) return tl.appId;
    if (tl.wayland && typeof tl.wayland.appId === "string" && tl.wayland.appId) return tl.wayland.appId;
    if (typeof tl.app_id === "string" && tl.app_id) return tl.app_id;
    if (tl.clazz) return tl.clazz;
    return tl.lastIpcObject && tl.lastIpcObject.class || "";
}
// niri has workspace_id, Hyprland a workspace object
function wsId(tl) {
    if (tl.workspace_id !== undefined && tl.workspace_id !== null) return tl.workspace_id;
    if (tl.workspace && tl.workspace.id !== undefined && tl.workspace.id !== null) return tl.workspace.id;
    var o = tl.lastIpcObject;
    return o && o.workspace ? o.workspace.id : undefined;
}
// Hyprland only says which window is in use at the next switch, so right after the shell starts (active is still empty) the window's
// own word counts.
function focused(tl, active, niri) {
    if (!tl) return false;
    if (!active) return !niri && !!tl.wayland && tl.wayland.activated === true;
    if (niri) return (active.id != null && tl.id != null && String(active.id) === String(tl.id)) || tl.is_focused === true || tl.is_active === true;
    return tl.activated === true || (!!active.address && !!tl.address && String(active.address) === String(tl.address));
}

// One entry for each app: { appId, toplevels, focused, ws, pos }, in the order of the workspaces (an app stands where its first
// window is); on one workspace in the order they were opened, so nothing moves when another app is used. Hidden workspaces
// (Hyprland gives them negative numbers) come last.
function group(tls, active, workspaces, niri) {
    var rank = {}, map = {}, out = [];
    (workspaces || []).forEach(function (w) { if (w && w.id != null) rank[w.id] = w.idx != null ? w.idx : w.id < 0 ? 1e8 : w.id });
    (tls || []).forEach(function (tl, i) {
        var id = appId(tl);
        if (!id) return;
        var e = map[id];
        if (!e) out.push(e = map[id] = { appId: id, toplevels: [], focused: false, ws: 1e9, pos: i });
        e.toplevels.push(tl);
        var r = rank[wsId(tl)];
        if (r !== undefined && r < e.ws) e.ws = r;
        if (focused(tl, active, niri)) e.focused = true;
    });
    return out.sort(function (a, b) { return a.ws - b.ws || a.pos - b.pos });
}

// The window a press on the app goes to: its first; the next one when the app is already in use.
function target(app, active, niri) {
    var t = app ? app.toplevels : [];
    for (var i = 0; i < t.length; i++) if (focused(t[i], active, niri)) return t[(i + 1) % t.length];
    return t[0] || null;
}
