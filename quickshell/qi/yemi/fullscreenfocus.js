.pragma library
// YEMI-Shell: reads hyprctl's answer to `-j --batch 'activewindow;monitors'` for the hide-on-fullscreen check
// (services/PrivacyPresentation.qml). Hyprland puts blank lines between the two answers. When it cannot be reached,
// hyprctl says so in plain words and still exits 0, which used to log an error every time (1,123 in one boot), and a
// window title holding "} [" broke the old split. Tested in tests/js/fullscreenfocus.test.js.

// The two answers as [window, monitors], or null when this is not a full answer.
function parse(text) {
    var parts = String(text || "").trim().split(/\n{3,}/);
    if (parts.length !== 2) return null;
    try {
        var w = JSON.parse(parts[0]), m = JSON.parse(parts[1]);
        return w && typeof w === "object" && !Array.isArray(w) && Array.isArray(m) ? [w, m] : null;
    } catch (e) { return null; }
}

// { "<screen name>": true } for the screen whose focused window is really fullscreen; null = not known, keep the last.
function focused(text) {
    var p = parse(text);
    if (!p) return null;
    var w = p[0], out = {};
    if (!w.address || w.address === "0x0" || Number(w.fullscreen) !== 2) return out;
    var ws = w.workspace ? w.workspace.id : undefined;
    for (var i = 0; i < p[1].length; i++) {
        var mon = p[1][i];
        if (mon.id !== w.monitor || ws === undefined) continue;
        if ((mon.activeWorkspace && mon.activeWorkspace.id === ws) || (mon.specialWorkspace && mon.specialWorkspace.id === ws)) out[mon.name] = true;
    }
    return out;
}
