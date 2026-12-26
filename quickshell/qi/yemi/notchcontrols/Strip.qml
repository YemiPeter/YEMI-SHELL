// YEMI-Shell: a slider strip for the Display and Volume cards (owner, 2026-12-26): a rounded groove, the filled
// part in a gradient (or, `warmth`, the whole groove running cool white to candle amber), and a raised white
// knob. Drag along it, tap a spot, or scroll on it.
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "notchcontrols.js" as N
import "../../../singletons" as QsSingletons

Item {
    id: strip
    property real u: 1
    property real value: 0
    property bool warmth: false
    property color c0: "#ffe9b0"
    property color c1: "#ffc857"
    property color track: QsSingletons.IslandTint.track
    property color ring: "transparent"      // the knob's coloured rim (warmth)
    property real groove: 8
    signal moved(real v)
    height: 24 * u
    Rectangle {
        id: bed
        anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: strip.groove * strip.u; radius: height / 2
        color: strip.track
        gradient: strip.warmth ? cool : null
        Gradient { id: cool; orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#dbe9ff" } GradientStop { position: 0.5; color: "#ffe2b8" } GradientStop { position: 1; color: "#ff8a3d" } }
        Rectangle {
            visible: !strip.warmth
            width: Math.max(height, parent.width * N.clamp01(strip.value)); height: parent.height; radius: parent.radius
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: strip.c0 } GradientStop { position: 1; color: strip.c1 } }
        }
    }
    Rectangle {
        objectName: "stripKnob"
        x: N.clamp01(strip.value) * (strip.width - width); anchors.verticalCenter: parent.verticalCenter
        width: 24 * strip.u; height: width; radius: width / 2; color: "white"
        border.width: strip.warmth ? 3 * strip.u : 0; border.color: strip.ring
        scale: drag.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 3; blur: 9; color: "#a0000000" }
    }
    MouseArea {
        id: drag
        anchors.fill: parent; anchors.margins: -6 * strip.u
        cursorShape: Qt.PointingHandCursor
        function at(m) { var w = strip.width - 24 * strip.u; strip.moved(N.clamp01((m.x - 6 * strip.u - 12 * strip.u) / Math.max(1, w))) }
        onPressed: m => at(m)
        onPositionChanged: m => { if (pressed) at(m) }
        onWheel: w => strip.moved(N.stepped(strip.value, w.angleDelta.y > 0 ? 1 : -1))
    }
}
