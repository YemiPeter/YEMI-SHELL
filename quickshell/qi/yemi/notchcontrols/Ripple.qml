// YEMI-Shell: a liquid ripple on a tap (owner, 2026-12-26): two soft rings spread from where the button was
// tapped and fade, like a drop on water. Put it inside a clipping, rounded parent; call splash(x, y).
import QtQuick

Item {
    id: rp
    property color tint: "white"
    property real cx: width / 2
    property real cy: height / 2
    function splash(x, y) { cx = x; cy = y; one.restart(); two.restart() }
    readonly property real reach: Math.hypot(Math.max(cx, width - cx), Math.max(cy, height - cy)) * 2.1
    component Ring: Rectangle {
        id: ring
        property real t: 1
        property real delay: 0
        width: rp.reach * t; height: width; radius: width / 2
        x: rp.cx - width / 2; y: rp.cy - height / 2
        color: Qt.alpha(rp.tint, 0.28 * (1 - t))
        border.width: 2; border.color: Qt.alpha(rp.tint, 0.5 * (1 - t))
        visible: t < 1
    }
    Ring { id: r1 }
    Ring { id: r2 }
    NumberAnimation { id: one; target: r1; property: "t"; from: 0; to: 1; duration: 620; easing.type: Easing.OutCubic }
    SequentialAnimation { id: two
        PauseAnimation { duration: 120 }
        NumberAnimation { target: r2; property: "t"; from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic } }
}
