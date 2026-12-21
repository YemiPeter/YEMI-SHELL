// YEMI-Shell: tray items the Mac style's menu bar leaves out. KDE Connect was already left out
// upstream; nm-applet and blueman are left out because the menu bar has its own Wi-Fi and
// Bluetooth menus, so their tray icons showed both twice. Used by
// ui/topbar/statusarea/systemtray/SystemTray.qml (patched by tools/qi-yemi.py).
// Pure function: tests/js/qi-tray.test.js.
.pragma library

var DUPLICATES = ["nm-applet", "blueman"];

function hidden(item) {
    if (!item) return true;
    var words = [item.id, item.title, item.iconName].join(" ");
    if (/kde.?connect/i.test(words)) return true;
    return DUPLICATES.indexOf(String(item.id || "").toLowerCase()) !== -1;
}
