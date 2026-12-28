pragma Singleton
// YEMI-Shell: the bar's controls panel, open or closed (owner, 2026-12-28; docs/BAR.md). One for all screens: the button on a
// screen's bar opens it there, a second press closes it. The panel (qi/yemi/barpanel) draws from this, the island's face looks
// at it while it is open, and whatever covers the screen closes it. `card`: open straight on a card ("wifi", "volume"...).
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool opened: false
    property string screen: ""
    property string card: ""

    function open(screenName, cardKey) { root.screen = screenName || ""; root.card = cardKey || ""; root.opened = true }
    function close() { root.opened = false }
    function toggle(screenName) {
        if (root.opened && (!screenName || root.screen === screenName)) root.close();
        else root.open(screenName, "");
    }
}
