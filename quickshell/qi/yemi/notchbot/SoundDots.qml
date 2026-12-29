// YEMI-Shell: five dots; while music plays they grow into bars that follow the sound (bot.js). At rest a small wave runs through
// them every five seconds, and between two waves nothing is drawn.
import QtQuick
import qs.qi.rosa.services as Rosa
import "../../../singletons" as QsSingletons
import "bot.js" as B

Item {
    id: dots
    property bool music: false
    property bool moving: true
    property real unit: 36 / B.TALL
    property real t: moving ? 1.1 : -1
    property var loud: [0, 0, 0, 0, 0]
    property real bars: music ? 1 : 0
    Behavior on bars { enabled: dots.moving; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    implicitWidth: 64 * unit; implicitHeight: 30 * unit

    onMovingChanged: t = moving ? 1.1 : -1
    Timer {
        running: dots.moving && dots.visible && !dots.music
        property real last: 0
        interval: 33; repeat: true
        onRunningChanged: { last = Date.now(); interval = 33 }
        onTriggered: { var n = Date.now(); dots.t += Math.min(5, (n - last) / 1000); last = n; interval = B.rest(dots.t) }
    }
    // the sound is listened to only while the bars can be seen
    readonly property bool listens: music && moving && visible
    property bool holding: false
    function hold(on) { if (on === holding) return; holding = on; if (on) Rosa.Cava.hold(); else Rosa.Cava.release() }
    onListensChanged: hold(listens)
    Component.onCompleted: hold(listens)
    Component.onDestruction: hold(false)
    Connections {
        target: Rosa.Cava
        enabled: dots.listens
        function onSmoothChanged() { var s = Rosa.Cava.smooth; dots.loud = [6, 3, 1, 4, 8].map(k => Math.min(1, 1.5 * (s[k] || 0))) }
    }
    Repeater {
        model: 5
        Rectangle {
            required property int index
            readonly property var d: B.dot(index, dots.bars, dots.listens ? dots.loud[index] : 1, dots.music ? -1 : dots.t)
            objectName: "soundDot-" + index
            width: d.w * dots.unit; height: d.h * dots.unit; radius: width / 2
            x: dots.width / 2 + d.x * dots.unit - width / 2; y: (dots.height - height) / 2
            color: QsSingletons.Look.text; opacity: 0.9; antialiasing: true
        }
    }
}
