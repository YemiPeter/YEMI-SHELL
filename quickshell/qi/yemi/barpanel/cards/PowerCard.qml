// YEMI-Shell: the Power card of the bar's controls (owner, 2026-12-29: "Tiles"; docs/BAR.md): Lock and Sleep with one press; Hibernate
// (where the computer can), Log out, Restart and Shut down held until their tile is full; the power mode, as on the Battery card.
import QtQuick
import Quickshell.Widgets
import "../../../../singletons" as QsSingletons
import ".."
import "../../notchcontrols" as NC
import "../barpanel.js" as P

Column {
    id: c
    property var model
    property bool moving: true
    property real from: 0
    property string doing: ""                 // one at a time: what was asked for
    readonly property var modes: P.modes(model.hasPerformance)
    readonly property var rows: P.heldRows(model.canHibernate)
    function ask(key) { if (doing || !model.act(key)) return false; doing = key; return true }
    width: P.INNER; spacing: 10
    Timer { id: leave; interval: P.DONE_MS; onTriggered: c.model.leavePanel() }

    Part {
        from: c.from; moving: c.moving
        Row { spacing: 10
            Repeater { model: P.QUICK
                Tap {
                    id: q
                    required property var modelData
                    objectName: "power-" + modelData.key
                    width: (c.width - 10) / 2; height: 54; corner: 20; moving: c.moving
                    label: modelData.name; more: modelData.line
                    onTapped: { drop.splash(width / 2, height / 2); if (c.ask(modelData.key)) c.model.leavePanel() }
                    ClippingRectangle { anchors.fill: parent; radius: 20; color: "transparent"
                        Plate { anchors.fill: parent; radius: 0; on: q.hovered }
                        NC.Ripple { id: drop; anchors.fill: parent; visible: c.moving; tint: Qt.lighter(q.modelData.ink, 1.5) }
                        Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: q.modelData.icon; color: QsSingletons.Look.text }
                        Column { x: 48; width: parent.width - 58; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                            Word { width: parent.width; text: q.modelData.name }
                            Word { width: parent.width; size: 12; strong: false; text: q.modelData.line } } }
                } } }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Column { spacing: 10
            Repeater { model: c.rows
                Row {
                    id: row
                    required property var modelData
                    spacing: 10
                    Repeater { model: row.modelData
                        HoldTile {
                            id: tile
                            required property var modelData
                            objectName: "power-" + modelData.key
                            width: (c.width - 10 * (row.modelData.length - 1)) / row.modelData.length; height: modelData.tall
                            name: modelData.name; icon: modelData.icon; line: modelData.line; done: modelData.done; ink: modelData.ink
                            moving: c.moving; free: !c.doing
                            onFilled: if (c.ask(modelData.key)) leave.start()
                        } }
                } } }
    }
    Part {
        order: 2; from: c.from; moving: c.moving
        Row { spacing: 8
            Repeater { model: c.modes
                Pick { required property var modelData; objectName: "mode-" + modelData.key; width: (c.width - 8 * (c.modes.length - 1)) / c.modes.length; moving: c.moving; name: modelData.name; icon: modelData.icon
                       checked: c.model.mode === modelData.key; onTapped: c.model.setMode(modelData.key) } } }
    }
}
