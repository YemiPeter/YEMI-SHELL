// YEMI-Shell: the bouncy Bluetooth icon (owner, 2026-12-28; docs/BAR.md): crossed out when off, faint with nothing connected; a
// device that connects springs in as what it is (earbuds, a headset, a mouse...) and bounces out when it leaves.
// `state`: bar.js blue().
import QtQuick
import "motion.js" as M

Item {
    id: b
    property real size: 18
    property color ink: "white"
    property var look: ({ kind: "bluetooth", crossed: false, faint: true })
    property bool moving: true
    readonly property string want: look.kind + (look.faint ? " faint" : "")
    property string shown: ""                 // what is drawn: the old one until it has bounced out
    readonly property string kind: shown.split(" ")[0]
    readonly property bool faint: shown.indexOf(" ") > 0
    readonly property bool runs: go.running
    property real p: 1
    property bool leaving: false
    width: size; height: size

    onWantChanged: if (shown !== "") turn()
    onMovingChanged: if (!moving && go.running) { go.stop(); end() }
    Component.onCompleted: shown = want
    function end() { shown = want; leaving = false; p = 1 }
    function turn() { go.stop(); if (moving) go.start(); else end() }
    SequentialAnimation {
        id: go
        ScriptAction { script: { b.p = 0; b.leaving = true } }
        NumberAnimation { target: b; property: "p"; from: 0; to: 1; duration: 260 }
        ScriptAction { script: { b.shown = b.want; b.p = 0; b.leaving = false } }
        NumberAnimation { target: b; property: "p"; from: 0; to: 1; duration: 820 }
    }
    Icon {
        objectName: "blueIcon"
        name: b.kind || "bluetooth"; size: b.size; line: 2.3; solid: true; color: b.ink
        opacity: b.faint ? 0.4 : 1
        layer.enabled: b.faint                // faint as one picture: its lines cross each other
        scale: b.leaving ? M.leave(b.p) : M.spring(b.p)
        rotation: b.leaving || b.faint ? 0 : 26 * Math.sin(b.p * 4 * Math.PI) * (1 - b.p) * (1 - b.p)      // a small shake as it lands
    }
    Strike { objectName: "blueStrike"; size: b.size; ink: b.ink; on: b.look.crossed; moving: b.moving }
}
