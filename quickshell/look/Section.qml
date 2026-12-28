// YEMI-Shell: a titled card of settings (owner's Settings drawing, 2026-12-28; docs/BAR.md): the title, then what is put
// inside, one under the other, or side by side with `columns`. Rows (SettingRow, Choice, Slider) bring their own space and
// lie against each other; for pictures and tiles give it more: pad (round them) and gap (between them).
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Card {
    id: sec
    property string title: ""
    property int columns: 1
    property real pad: 10
    property real gap: 0
    default property alias content: grid.data
    readonly property var lk: QsSingletons.Look
    radius: 22
    implicitHeight: grid.y + grid.implicitHeight + pad
    Text { id: head; x: 22; y: 18; width: parent.width - 44; visible: !!text; text: sec.title; elide: Text.ElideRight
           color: sec.lk.text; font.family: sec.lk.font; font.pixelSize: 16; font.weight: Font.DemiBold }
    GridLayout {
        id: grid
        x: sec.pad; y: sec.title ? head.y + head.height + 8 : sec.pad; width: sec.width - 2 * sec.pad
        columns: sec.columns; columnSpacing: sec.gap; rowSpacing: sec.gap
    }
}
