// YEMI-Shell: a thin circle around a middle point (docs/BAR.md): a radar's ring, a pulse.
import QtQuick

Rectangle {
    property real cx: 0
    property real cy: 0
    property real r: 20
    property real line: 1
    x: cx - r; y: cy - r; width: 2 * r; height: 2 * r; radius: r
    color: "transparent"
    border.width: line
}
