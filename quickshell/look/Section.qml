// YEMI-Shell: a titled card of settings (owner's Settings look A, 2026-12-26): a small grey title, then its rows.
// Put Choice, SwitchTile or anything else inside; set `columns` for a grid.
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Card {
    id: sec
    property string title: ""
    property int columns: 1
    default property alias content: grid.data
    readonly property var lk: QsSingletons.Look
    implicitHeight: grid.y + grid.implicitHeight + 14 * u
    Text { x: 18 * sec.u; y: 14 * sec.u; text: sec.title; visible: !!text; color: sec.lk.textDim; font.family: sec.lk.font; font.pixelSize: sec.lk.size.sm * sec.u }
    GridLayout {
        id: grid
        x: 14 * sec.u; y: (sec.title ? 36 : 14) * sec.u; width: sec.width - 28 * sec.u
        columns: sec.columns; columnSpacing: 12 * sec.u; rowSpacing: 10 * sec.u
    }
}
