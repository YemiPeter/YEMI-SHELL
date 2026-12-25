// YEMI-Shell: a raised round key that holds a pop-up's icon (the island's one design, pop-ups look A, owner
// 2026-12-25): lit from the top with its own small shadow. Filled with `tint` (the icon then in ink), or a
// quiet grey key (the icon keeps its colour, e.g. the Wi-Fi arcs). Not a button: put the icon inside as a
// child, or set `glyph` for an icon-font glyph.
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST

Item {
    id: key
    property real size: 24
    property bool filled: true
    property color tint: "white"
    property string glyph: ""
    property real glyphSize: size * 0.56
    readonly property color ink: filled ? ST.C.ink : ST.C.text
    default property alias content: inner.data

    width: size; height: size
    RectangularShadow {
        anchors.fill: parent
        radius: key.size / 2
        offset.y: Math.max(1, key.size * 0.08); blur: key.size * 0.33
        color: ST.C.shadowSoft
    }
    Rectangle {
        anchors.fill: parent
        radius: key.size / 2
        gradient: Gradient {
            GradientStop { position: 0; color: key.filled ? Qt.lighter(key.tint, 1.08) : "#45464d" }
            GradientStop { position: 1; color: key.filled ? Qt.darker(key.tint, 1.2) : "#303137" }
        }
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }
    Text {
        visible: key.glyph !== ""
        anchors.centerIn: parent
        text: key.glyph
        color: key.ink
        font.family: ST.ICON_FONT; font.pixelSize: key.glyphSize
    }
    Item { id: inner; anchors.fill: parent }
}
