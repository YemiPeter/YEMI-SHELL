// YEMI-Shell: something small that springs in and bounces out (owner, 2026-12-28; docs/BAR.md): `value` is how large it is, 0..1
// and a little over. It starts from where it is, so a change in the middle of another does not jump. Without movement it is there
// or not. Nothing runs while nothing changes. The curves: motion.js.
import QtQuick
import "motion.js" as M

QtObject {
    id: s
    property bool on: false
    property bool moving: true
    property int wait: 0                      // ms before it starts, so parts can follow one another
    property real value: on ? 1 : 0
    property real from: 0
    property real p: 1
    readonly property bool runs: go.running
    property bool ready: false
    Component.onCompleted: { value = on ? 1 : 0; ready = true }
    onOnChanged: if (ready) { go.stop(); from = value; if (moving) { p = 0; go.start() } else end() }
    onMovingChanged: if (!moving && go.running) { go.stop(); end() }
    onPChanged: if (go.running) value = M.bounce(from, on ? 1 : 0, p)
    function end() { p = 1; value = on ? 1 : 0 }
    readonly property var anim: SequentialAnimation {
        id: go
        PauseAnimation { duration: s.wait }
        NumberAnimation { target: s; property: "p"; from: 0; to: 1; duration: s.on ? 760 : 360 }
        onFinished: s.end()
    }
}
