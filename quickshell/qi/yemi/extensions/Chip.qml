// YEMI-Shell: a raised pill with a word on it (a preset, a choice) in the island's one design: grey and
// quiet, or lit in the accent when it is the current choice.
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Rectangle {
    id: chip
    property string text: ""
    property bool lit: false
    property color accent: "white"
    property real u: 1
    signal pressed()

    implicitWidth: label.implicitWidth + 24 * u
    implicitHeight: 28 * u
    radius: height / 2
    color: lit ? accent : (hover.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
    scale: tap.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 140 } }

    RectangularShadow {
        anchors.fill: parent; z: -1
        radius: chip.radius
        offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur
        color: ST.C.shadowSoft
    }
    Text {
        id: label
        anchors.centerIn: parent
        text: chip.text
        color: chip.lit ? ST.C.ink : ST.C.text
        font.pixelSize: ST.T.md * chip.u; font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: chip.pressed() }
    Accessible.role: Accessible.Button
    Accessible.name: text
}
