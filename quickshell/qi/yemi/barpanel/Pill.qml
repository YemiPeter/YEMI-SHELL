// YEMI-Shell: the back of a small button that lies on a tile (docs/BAR.md): the island's raised pill, darker than the tile, with a
// soft shadow. `strong`: in the accent, the one to press.
import QtQuick
import QtQuick.Effects
import "../../../singletons" as QsSingletons

Item {
    id: p
    property bool strong: false
    property bool hovered: false
    readonly property var lk: QsSingletons.Look
    property color color: strong ? lk.accent : hovered ? lk.pillHover : lk.pill
    RectangularShadow { anchors.fill: parent; radius: height / 2; offset.y: p.lk.shadows.pill.y; blur: p.lk.shadows.pill.blur; color: p.lk.shadowSoft; opacity: 0.6 }
    Rectangle { anchors.fill: parent; radius: height / 2; color: p.color }
}
