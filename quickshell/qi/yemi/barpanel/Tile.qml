// YEMI-Shell: a network or a device in a list of the controls panel, two side by side (docs/BAR.md). While the list is for
// tidying up (`removing`) a press asks "Forget?" and the second press forgets it; otherwise a press is `tapped`.
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P

Tap {
    id: row
    property string icon: "bluetooth"
    property string name: ""
    property string note: ""
    property bool on: false
    property bool removing: false
    property bool asking: false
    signal chosen()
    signal forgotten()
    readonly property var lk: QsSingletons.Look
    width: (P.INNER - P.LIST.gap) / 2; height: P.LIST.row; corner: 18
    checked: on
    label: removing ? (asking ? "Press again to forget " : "Forget ") + name : name + ", " + note
    onTapped: { if (!removing) chosen(); else if (asking) { asking = false; forgotten() } else asking = true }
    onRemovingChanged: asking = false
    Timer { interval: P.SURE_MS; running: row.asking; onTriggered: row.asking = false }
    Plate { anchors.fill: parent; radius: 18; on: row.hovered || row.on }
    Rectangle { anchors.fill: parent; radius: 18; visible: row.asking; color: P.RED }
    Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: row.removing ? "bin" : row.icon; size: 19; color: row.asking ? "white" : row.lk.text }
    Column { x: 44; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; spacing: 1
        Word { width: parent.width; text: row.name; color: row.asking ? "white" : row.lk.text }
        Word { width: parent.width; size: 12; strong: false; text: row.asking ? "Press to forget" : row.note; color: row.asking ? "white" : row.lk.textDim } }
}
