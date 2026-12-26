// YEMI-Shell: a round key in the island's one design (docs/ISLAND-TODO.md): raised with its own small
// shadow when filled with the accent (the main action), or a quiet track-coloured key; it grows a little
// under the cursor. `active` false: no hover, no tap (a card being edited).
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Rectangle {
    id: key
    property string glyph: ""
    property bool filled: true
    property bool active: true
    property color accent: "white"
    property real size: 28
    signal pressed()

    width: size; height: size; radius: size / 2
    color: filled ? accent : (hover.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.track)
    scale: hover.hovered ? 1.08 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }

    RectangularShadow {
        anchors.fill: parent; z: -1
        visible: key.filled
        radius: key.radius
        offset.y: ST.SHADOW.key.y; blur: ST.SHADOW.key.blur
        color: ST.C.shadowSoft
    }
    Text {
        anchors.centerIn: parent
        text: key.glyph
        font.family: ST.ICON_FONT; font.pixelSize: Math.round(key.size * 0.57)
        color: key.filled ? ST.C.ink : ST.C.text
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor; enabled: key.active }
    TapHandler { enabled: key.active; onTapped: key.pressed() }
    Accessible.role: Accessible.Button
}
