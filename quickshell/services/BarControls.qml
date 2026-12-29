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
    property bool swapped: false              // the other one is still out: this one waits a moment, until that one is nearly gone
    // Where the buttons are, for the drawer they pull out: screen -> { controls: [left, right], board: [left, right], edge }, null where there is none.
    property var places: ({})
    function place(screenName, spots) { const p = Object.assign({}, root.places); if (spots) p[screenName] = spots; else delete p[screenName]; root.places = p }
    // A drawer that is out, also while it still closes: its button belongs to it.
    property bool controlsOut: false
    property bool boardOut: false
    function pulled(what, out) { if (what === "board") root.boardOut = out; else root.controlsOut = out }
    // How far the drawer has taken the accent (0..1): its button takes it in the same moment, so the two are never two colours.
    property real controlsWarm: 0
    property real boardWarm: 0
    function warmed(what, k) { if (what === "board") root.boardWarm = k; else root.controlsWarm = k }
    readonly property bool controls: opened && what === "controls"
    readonly property bool board: opened && what === "board"

    function open(screenName, cardKey) { root.show("controls", screenName, cardKey) }
    function show(what, screenName, cardKey) { root.swapped = what === "board" ? root.controlsOut : root.boardOut; root.screen = screenName || ""; root.card = cardKey || ""; root.what = what; root.opened = true }
    function close() { root.opened = false }
    function toggle(screenName) { root.swap("controls", screenName) }
    function toggleBoard(screenName) { root.swap("board", screenName) }
    function swap(what, screenName) {
        if (root.opened && root.what === what && (!screenName || root.screen === screenName)) root.close();
        else root.show(what, screenName, "");
    }
}
