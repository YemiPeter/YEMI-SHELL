// YEMI-Shell: behind the resting island's timer (owner, 2026-12-26): the flat orange liquid that drains as time
// runs out (look "liquid": a soft wave, a lighter layer behind, bubbles drifting up; no 3D), and the red pulse of
// the last 10 seconds. Fills the island under the timer's words; it sits in rosa's island clip (IslandWindow
// activityClip, patch rosawintimerback), so it takes the island's real shape: a flat-topped notch or a capsule.
import QtQuick
import QtQuick.Shapes
import "../notchcontrols/notchcontrols.js" as NC
import "notchrest.js" as R

Item {
    id: tb
    property bool liquid: false
    property real level: 0
    property bool urgent: false
    property real phase: 0
    property real slow: 0
    NumberAnimation on phase { running: tb.visible && tb.liquid; from: 0; to: 2 * Math.PI; duration: 1400; loops: Animation.Infinite }
    NumberAnimation on slow { running: tb.visible && tb.liquid; from: 0; to: 2 * Math.PI; duration: 2600; loops: Animation.Infinite }
    readonly property real shownLevel: Math.max(0, Math.min(1, level))
    property real lv: shownLevel        // the level, eased so the liquid slides down smoothly
    Behavior on lv { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }

    Item {
        objectName: "timerLiquid"
        anchors.fill: parent
        visible: tb.liquid
        // the lighter layer behind, slower, a little ahead
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha("#ffb870", 0.45)
                PathPolyline { path: { if (!tb.visible) return []; var p = NC.pour(tb.width, tb.height, Math.min(1, tb.lv + 0.035), tb.slow + 1.3, 13, 4); var o = p.map(q => Qt.point(q.x, q.y)); o.push(o[0]); return o } } } }
        // the liquid: flat orange, a little deeper at the start
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: tb.width; y2: 0
                    GradientStop { position: 0; color: "#e8590c" } GradientStop { position: 1; color: "#ff922b" } }
                PathPolyline { path: { if (!tb.visible) return []; var p = NC.pour(tb.width, tb.height, tb.lv, tb.phase, 13, 3); var o = p.map(q => Qt.point(q.x, q.y)); o.push(o[0]); return o } } } }
        // bubbles drifting up
        Repeater { model: 6
            Rectangle { required property int index
                property real t: (index * 0.17) % 1
                readonly property real lane: [0.12, 0.3, 0.46, 0.22, 0.58, 0.38][index]
                width: [3.5, 2.5, 4, 3, 2.2, 3.2][index]; height: width; radius: width / 2
                color: "transparent"; border.width: 0.9; border.color: "#d0fff4e6"
                x: lane * tb.width * tb.lv
                y: tb.height - 4 - t * (tb.height - 8) + 1.5 * Math.sin(t * 12 + index)
                opacity: tb.lv > 0.08 ? Math.sin(Math.PI * t) : 0
                NumberAnimation on t { running: tb.visible && tb.liquid; from: 0; to: 1; duration: 1300 + index * 230; loops: Animation.Infinite } } }
    }
    // the last 10 seconds: a red pulse over everything
    Rectangle {
        objectName: "timerUrgent"
        anchors.fill: parent
        color: "#e03131"
        opacity: 0
        visible: tb.urgent
        SequentialAnimation on opacity { running: tb.urgent && tb.visible; loops: Animation.Infinite
            NumberAnimation { from: 0.18; to: 0.55; duration: 500; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.55; to: 0.18; duration: 500; easing.type: Easing.InOutSine } }
    }
}
