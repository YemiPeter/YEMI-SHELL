// YEMI-Shell: a raised pill with a word (the Notifications page, both looks): grey, or lit in the accent.
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Rectangle {
    id: pill
    property string text: ""
    property bool lit: false
    property real u: 1
    property color accent: "white"
    signal pressed()
    implicitWidth: lbl.implicitWidth + 22 * u; height: 26 * u; radius: height / 2
    color: lit ? accent : (ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
    RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
    Text { id: lbl; anchors.centerIn: parent; text: pill.text; font.pixelSize: ST.T.md * pill.u; font.weight: Font.DemiBold; color: pill.lit ? ST.C.ink : ST.C.text }
    HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: pill.pressed() }
    Accessible.role: Accessible.Button; Accessible.name: text
}
