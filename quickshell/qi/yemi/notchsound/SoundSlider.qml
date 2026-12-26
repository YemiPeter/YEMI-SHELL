// YEMI-Shell: a raised volume slider in the island's one design (Sound sources, owner 2026-12-25): a sunk track,
// a fill in the accent (grey while muted), a white knob lit from the top with its own shadow. Across or up;
// drag or click anywhere on it. While dragged the island stays open (rosa's ShelfState.interaction).
import QtQuick
import QtQuick.Effects
import qs.qi.services
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Item {
    id: slider
    property real value: 0           // 0 .. to
    property real to: 1
    property bool muted: false
    property bool vertical: false
    property color accent: "white"
    property real u: 1
    property real track: 8 * u
    property real knob: 18 * u
    signal moved(real value)
    readonly property real pos: to > 0 ? Math.max(0, Math.min(1, value / to)) : 0
    readonly property real length: vertical ? height : width

    implicitWidth: vertical ? knob + 4 : 120 * u
    implicitHeight: vertical ? 120 * u : knob + 4

    Rectangle {   // the sunk track
        x: slider.vertical ? (slider.width - slider.track) / 2 : 0
        y: slider.vertical ? 0 : (slider.height - slider.track) / 2
        width: slider.vertical ? slider.track : slider.width
        height: slider.vertical ? slider.height : slider.track
        radius: slider.track / 2
        color: QsSingletons.IslandTint.well
        Rectangle {   // the fill
            x: 0
            y: slider.vertical ? parent.height * (1 - slider.pos) : 0
            width: slider.vertical ? parent.width : parent.width * slider.pos
            height: slider.vertical ? parent.height * slider.pos : parent.height
            radius: parent.radius
            color: slider.muted ? "#4a4a50" : slider.accent
        }
        Rectangle {   // past 100 % with the boost: a mark at 100 %
            visible: slider.to > 1
            x: slider.vertical ? -2 : parent.width / slider.to - 1
            y: slider.vertical ? parent.height * (1 - 1 / slider.to) - 1 : -2
            width: slider.vertical ? parent.width + 4 : 2
            height: slider.vertical ? 2 : parent.height + 4
            color: "#80ffffff"
        }
    }
    Item {   // the knob
        width: slider.knob; height: slider.knob
        x: slider.vertical ? (slider.width - width) / 2 : slider.width * slider.pos - width / 2
        y: slider.vertical ? slider.height * (1 - slider.pos) - height / 2 : (slider.height - height) / 2
        scale: drag.pressed ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        RectangularShadow { anchors.fill: parent; radius: width / 2; offset.y: 2; blur: 6; color: ST.C.shadowSoft }
        Rectangle { anchors.fill: parent; radius: width / 2
            gradient: Gradient { GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: "#c9c9cf" } } }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.margins: -6 * slider.u
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(m) {
            var p = slider.vertical ? 1 - (m.y - 6 * slider.u) / slider.height : (m.x - 6 * slider.u) / slider.width
            slider.moved(Math.max(0, Math.min(1, p)) * slider.to)
        }
        onPressed: m => { ShelfState.interaction(true); at(m) }
        onPositionChanged: m => { if (pressed) at(m) }
        onReleased: ShelfState.interaction(false)
        onCanceled: ShelfState.interaction(false)
        onWheel: w => slider.moved(Math.max(0, Math.min(slider.to, slider.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
