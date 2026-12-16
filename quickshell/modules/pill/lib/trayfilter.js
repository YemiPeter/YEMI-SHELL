// Tray items the pill hides because the shell already draws them itself.
// nm-applet and blueman-applet still run (they ask for Wi-Fi passwords and
// Bluetooth pairing PINs); only their tray icons are dropped, since the bar's
// connectivity pill already shows Wi-Fi and Bluetooth.
var HIDDEN_IDS = ["nm-applet", "blueman"];

function isHidden(item) {
    if (!item || item.id === undefined || item.id === null)
        return false;
    return HIDDEN_IDS.indexOf(String(item.id).toLowerCase()) !== -1;
}

function visibleCount(items) {
    var n = 0;
    for (var i = 0; i < (items ? items.length : 0); i++)
        if (!isHidden(items[i])) n++;
    return n;
}
