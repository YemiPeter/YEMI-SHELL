.pragma library
// YEMI-Shell: the levels of Do Not Disturb (owner, 2026-12-28: "game mode, do not disturb, all of them with different
// levels of notification blocking"), lightest first. Flags.dnd is the switch, Flags.dndLevel the level; turning it off
// goes back to "dnd", so the plain switch (Home, the bar, a key) is always plain Do Not Disturb. No level makes a sound,
// and alarms, timers and calendar pop-ups are not notifications: they always come through. Game mode also turns
// services/GameMode.qml on (GameLevel.qml). Tests: tests/js/dndlevels.test.js.

var LEVELS = [
    { key: "quiet",  name: "Quiet",          line: "Pop-ups still show, without a sound" },
    { key: "dnd",    name: "Do not disturb", line: "Only favourites and urgent ones pop up" },
    { key: "game",   name: "Game mode",      line: "Only urgent ones. Full power, no animations" },
    { key: "silent", name: "Silence",        line: "Nothing pops up, not even urgent ones" }
];
function level(key) { for (var i = 0; i < LEVELS.length; i++) if (LEVELS[i].key === key) return LEVELS[i]; return LEVELS[1]; }

// Does this notification pop up? n: { critical, favourite, allowed } (allowed: let through in Settings → Focus)
function passes(on, key, n) {
    if (!on) return true;
    switch (level(key).key) {
    case "quiet":  return true;
    case "game":   return !!n.critical;
    case "silent": return false;
    }
    return !!(n.critical || n.favourite || n.allowed);
}
