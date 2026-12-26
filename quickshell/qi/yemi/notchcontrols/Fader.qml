// YEMI-Shell: a tall fader for the Display and Volume cards (owner, 2026-12-26): a sunk well that fills from the
// bottom with a gradient, the percentage at the top, a glyph in the fill. Drag up and down, or scroll on it.
import QtQuick
import "../islandstyle.js" as ST
import "notchcontrols.js" as N
import "../../../singletons" as QsSingletons

Rectangle {
    id: fader
    property real u: 1
    property real value: 0
    property color topColor: "#fff4d6"
    property color bottomColor: "#ffc857"
    property string glyph: ""
    property color glyphColor: "#4a3208"
    property string family: ""
    property string label: N.percent(value) + "%"
    signal moved(real v)
    radius: 26 * u; color: QsSingletons.IslandTint.well; clip: true
    Rectangle {
        objectName: "faderFill"
        anchors.bottom: parent.bottom; width: parent.width; height: Math.max(parent.radius * 2 * (fader.value > 0.004 ? 1 : 0), parent.height * N.clamp01(fader.value))
        radius: parent.radius
        gradient: Gradient { GradientStop { position: 0; color: fader.topColor } GradientStop { position: 1; color: fader.bottomColor } }
        Behavior on height { enabled: !drag.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 16 * fader.u
           text: fader.glyph; font.family: ST.ICON_FONT; font.pixelSize: 26 * fader.u
           color: fader.value > 0.12 ? fader.glyphColor : ST.C.textDim }
    Text { objectName: "faderPct"; anchors.horizontalCenter: parent.horizontalCenter; y: 14 * fader.u; text: fader.label
           font.pixelSize: ST.T.xl * fader.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
           color: fader.value > 0.9 ? ST.C.ink : ST.C.text }
    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function at(m) { fader.moved(N.clamp01(1 - m.y / fader.height)) }
        onPressed: m => at(m)
        onPositionChanged: m => { if (pressed) at(m) }
        onWheel: w => fader.moved(N.stepped(fader.value, w.angleDelta.y > 0 ? 1 : -1))
    }
}
