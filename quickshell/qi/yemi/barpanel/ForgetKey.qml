// YEMI-Shell: forget a saved network or device (docs/BAR.md): a bin; the first press turns it into the red word "Forget?", the second
// does it. Left alone it is a bin again after a moment.
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P

Tap {
    id: k
    property string what: ""                  // for a screen reader
    property bool asking: false
    signal sure()
    readonly property var lk: QsSingletons.Look
    function calm() { asking = false }
    label: (asking ? "Press again to forget " : "Forget ") + what
    height: 36; width: asking ? word.implicitWidth + 32 : 36
    Behavior on width { enabled: k.moving; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    onTapped: { if (asking) { asking = false; sure() } else asking = true }
    onVisibleChanged: calm()
    onWhatChanged: calm()                      // another one is shown now: never forget that by a press meant for the first
    Timer { interval: P.SURE_MS; running: k.asking; onTriggered: k.calm() }
    Rectangle { anchors.fill: parent; radius: height / 2; color: k.asking ? P.RED : k.hovered ? Qt.lighter(k.lk.lit, 1.15) : k.lk.lit; clip: true
        Icon { anchors.centerIn: parent; visible: !k.asking; name: "bin"; size: 17; color: k.lk.text }
        Word { id: word; anchors.centerIn: parent; visible: k.asking; text: "Forget?"; size: 13; color: "white" } }
}
