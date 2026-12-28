.pragma library
// YEMI-Shell: Settings → Menu Bar (BarPage.qml and the pages behind its rows; docs/BAR.md): the choices it has and what they
// write. Tests: tests/js/barpage.test.js.

// The colour of the bar's text and icons (ShellConfig topbar.foregroundMode).
var COLOURS = [
    { key: "auto", label: "Follow the wallpaper", short: "Wallpaper", hint: "Light or dark, by what is behind the bar" },
    { key: "light", label: "Light", short: "Light", hint: "For dark wallpapers" },
    { key: "dark", label: "Dark", short: "Dark", hint: "For light wallpapers; the button turns light too" },
    { key: "custom", label: "Your own colour", short: "Your own", hint: "One colour for the text and the icons" }
];
function colour(key) { return COLOURS.filter(function (c) { return c.key === key; })[0] || COLOURS[0]; }

// The bar hides itself: on is "always", off is "never". The file may also hold the two finer ones the old page had: hidden
// only on the desktop counts as on, only in full screen as off.
function hides(menuBar) { var m = menuBar.hideMode || (menuBar.autoHide ? "always" : "never"); return m === "always" || m === "desktop"; }
function hideWrites(on) { return { hideMode: on ? "always" : "never", autoHide: on }; }

// How many of the panel's buttons show, for the row that leads to them.
function count(shown, all) { return shown === all ? "All" : shown + " of " + all; }
