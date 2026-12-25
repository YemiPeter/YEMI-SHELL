// YEMI-Shell: a live activity's round icon in its own colour, lit from the top (the Live activities page).
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST

Item {
    id: badge
    property string glyph: ""
    property color tint: "white"
    property real s: 28
    property real u: 1
    width: s * u; height: width
    RectangularShadow { anchors.fill: parent; radius: width / 2; offset.y: 2; blur: 7; color: ST.C.shadowSoft }
    Rectangle { anchors.fill: parent; radius: width / 2
        gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(badge.tint, 1.08) } GradientStop { position: 1; color: Qt.darker(badge.tint, 1.25) } } }
    Text { anchors.centerIn: parent; text: badge.glyph; font.family: ST.ICON_FONT; font.pixelSize: badge.width * 0.55; color: ST.C.ink }
}
