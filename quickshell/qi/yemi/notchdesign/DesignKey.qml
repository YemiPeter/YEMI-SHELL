// YEMI-Shell: the edit key in the open island's top right corner (owner, 2026-12-26). It sits in the space the cards'
// round corners leave, so it covers nothing; a tap shows the card's layouts along the top (DesignRow.qml), and the
// pencil becomes a tick to close them. Hidden on a card with one design.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    id: key
    required property var row            // the DesignRow
    readonly property var lk: QsSingletons.Look
    width: 26; height: 26; radius: 13
    color: row.open ? lk.accent : hov.hovered ? lk.pillHover : lk.pill
    Behavior on color { ColorAnimation { duration: key.row.still ? 0 : 140 } }
    opacity: row.shown && row.card ? 1 : 0
    visible: opacity > 0.001
    enabled: row.shown && !!row.card
    Behavior on opacity { NumberAnimation { duration: key.row.still ? 0 : 160 } }
    Text { anchors.centerIn: parent; text: key.row.open ? "\u{f012c}" : "\u{f03eb}"; font.family: key.lk.iconFont; font.pixelSize: 14
           color: key.row.open ? key.lk.accentInk : hov.hovered ? key.lk.text : key.lk.textDim }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { margin: 4; onTapped: key.row.open = !key.row.open }
    Accessible.role: Accessible.Button
    Accessible.name: key.row.open ? "Done" : "Change this card's layout"
}
