// YEMI-Shell: the Battery card of the bar's controls (docs/BAR.md): the battery as a cell of water that glows while it charges and
// that the pointer stirs; how full, how long; the power mode.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var modes: P.modes(model.hasPerformance)
    width: P.INNER; spacing: P.GAP

    Part {
        from: c.from; moving: c.moving
        Plate {
            width: c.width; height: 204
            Pictures.BatteryCell { x: (parent.width - width) / 2; y: 20; cell: 292; tall: 112; corner: 26; line: 4; touch: true; t: c.t; moving: c.moving; pct: c.model.battery.pct; charging: c.model.battery.charging }
            Word { objectName: "batteryPct"; x: 18; y: 144; size: 38; text: c.model.battery.pct + "%" }
            Word { objectName: "batteryLeft"; anchors.right: parent.right; anchors.rightMargin: 18; y: 164; strong: false; font.weight: Font.DemiBold; text: P.batteryLeft(c.model.battery) }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Row { spacing: 8
            Repeater { model: c.modes
                Pick { required property var modelData; objectName: "mode-" + modelData.key; width: (c.width - 8 * (c.modes.length - 1)) / c.modes.length; moving: c.moving; name: modelData.name; icon: modelData.icon
                       checked: c.model.mode === modelData.key; onTapped: c.model.setMode(modelData.key) } } }
    }
    Part {
        order: 2; from: c.from; moving: c.moving
        Word { objectName: "modeLine"; x: 8; width: c.width - 16; bottomPadding: 4; size: 13; strong: false; text: P.modeLine(c.model.mode) }
    }
}
