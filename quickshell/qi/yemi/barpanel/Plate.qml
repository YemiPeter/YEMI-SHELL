// YEMI-Shell: the tile everything in the bar's two drawers is made of (docs/BAR.md): the island's own lifted card (look/Card.qml:
// lit from the top, a thin light along its edge, a soft shadow under it), leaning to the accent as the drawer does, so it always
// lies on it. `on`: in the accent's light. `toned` 0..1: how far it is in `tone` (chosen, or asking something).
import QtQuick
import "../../../singletons" as QsSingletons
import "../../../look" as Look

Item {
    id: p
    property bool on: false
    property real radius: 20
    readonly property var lk: QsSingletons.Look
    property color high: lk.tileTop
    property color low: lk.tileBottom
    property color tone: lk.accent
    property real toned: 0
    property alias shade: card.shade          // its shadow
    function toward(c) { const lit = p.on ? Qt.tint(c, lk.accentSoft) : c; return p.toned > 0 ? Qt.tint(lit, Qt.rgba(p.tone.r, p.tone.g, p.tone.b, p.toned)) : lit }
    Look.Card { id: card; anchors.fill: parent; radius: p.radius; topColor: p.toward(p.high); bottomColor: p.toward(p.low) }
}
