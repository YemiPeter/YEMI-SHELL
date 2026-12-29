pragma Singleton
// YEMI-Shell: what is open under the bar's right side (owner, 2026-12-28; docs/BAR.md): the controls panel (`what` "controls") or the
// board with the calendar and the notifications ("board"); one at a time, on one screen. The button on a screen's bar opens it there,
// a second press closes it. The panels (qi/yemi/barpanel, qi/yemi/barboard) draw from this, the island's face looks at them while one
// is open, and whatever covers the screen closes them. `card`: open the controls straight on a card ("wifi", "volume"...).
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool opened: false
    property string what: "controls"
    property string screen: ""
    property string card: ""
    readonly property bool controls: opened && what === "controls"
    readonly property bool board: opened && what === "board"

    function open(screenName, cardKey) { root.show("controls", screenName, cardKey) }
    function show(what, screenName, cardKey) { root.screen = screenName || ""; root.card = cardKey || ""; root.what = what; root.opened = true }
    function close() { root.opened = false }
    function toggle(screenName) { root.swap("controls", screenName) }
    function toggleBoard(screenName) { root.swap("board", screenName) }
    function swap(what, screenName) {
        if (root.opened && root.what === what && (!screenName || root.screen === screenName)) root.close();
        else root.show(what, screenName, "");
    }
}
