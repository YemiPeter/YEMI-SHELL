// YEMI-Shell: the Bluetooth card of the bar's controls (owner's pick: the device; docs/BAR.md): the connected device big, with its
// battery; the others below, and new ones while the card is open: a press connects, pairs or disconnects.
import QtQuick
import Quickshell
import "../../../../singletons" as QsSingletons
import "../../notchnet/notchnet.js" as N
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P
import "../motion.js" as M

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var lk: QsSingletons.Look
    readonly property var waited: { for (const d of model.devices) if (d.address === model.btBusy) return d; return null }
    readonly property var hero: waited || model.device
    readonly property var others: model.devices.filter(d => (!hero || d.address !== hero.address) && (d.named || d.paired)).slice(0, 6)
    readonly property var byAddress: { const by = {}; for (const d of model.devices) by[d.address] = d; return by }
    function icon(d) { return d ? P.deviceIcon(N.kindWord(d.icon)) : "bluetooth" }
    width: P.INNER; spacing: P.GAP
    Component.onCompleted: model.look(true)
    Component.onDestruction: model.look(false)

    Part {
        from: c.from; moving: c.moving
        Item {
            width: c.width; height: 140
            Rectangle { anchors.fill: parent; radius: 20; gradient: Gradient { GradientStop { position: 0; color: Qt.tint(c.lk.cardTop, Qt.rgba(c.lk.accent.r, c.lk.accent.g, c.lk.accent.b, 0.17)) } GradientStop { position: 1; color: Qt.darker(c.lk.cardBottom, 1.25) } } }
            Pictures.Device { x: 18; y: 18; t: c.t; icon: c.icon(c.hero); beat: c.waited ? 1.1 : c.hero ? 3.4 : 0 }
            Column {
                x: 140; width: parent.width - 158; anchors.verticalCenter: parent.verticalCenter
                Word { objectName: "btName"; width: parent.width; size: 20; text: c.hero ? c.hero.name : "Nothing connected" }
                Word { objectName: "btNote"; width: parent.width; size: 13; strong: false; topPadding: 3; text: c.model.deviceNote(c.hero) }
                Item { width: 1; height: 12; visible: level.visible }
                Rectangle {
                    id: level
                    property real shown: c.hero && c.hero.battery > 0 ? c.hero.battery / 100 : 0
                    visible: !!c.hero && !c.waited && c.hero.battery >= 0; width: parent.width; height: 8; radius: 4; color: c.lk.groove
                    Rectangle { width: Math.max(8, parent.width * level.shown * grow.p); height: 8; radius: 4; color: c.lk.accent }
                    NumberAnimation { id: grow; property real p: 1; target: grow; property: "p"; from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic; running: c.moving && level.visible }
                }
                Item { width: 1; height: 12; visible: end.visible }
                Action { id: end; objectName: "btKey"; visible: !!c.hero && !c.waited; height: 32; strong: false; name: "Disconnect"; moving: c.moving; onTapped: c.model.press(c.hero) }
            }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving; visible: c.others.length > 0
        Column {
            width: c.width; spacing: 8
            Word { x: 8; text: "Other devices"; size: 13; strong: false; font.weight: Font.DemiBold }
            Grid {
                columns: 2; spacing: 8
                Repeater {
                    model: ScriptModel { values: c.others.map(d => d.address) }
                    Tap {
                        id: row
                        required property string modelData
                        property var d: c.byAddress[modelData] || d
                        objectName: "device-" + modelData
                        width: (c.width - 8) / 2; height: 54; corner: 18; moving: c.moving
                        label: d.name + ", " + c.model.deviceNote(d)
                        onTapped: c.model.press(d)
                        Plate { anchors.fill: parent; radius: 18; on: row.hovered || row.d.connected }
                        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: c.icon(row.d); size: 19; color: c.lk.text }
                        Column { x: 44; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                            Word { width: parent.width; text: row.d.name } Word { width: parent.width; size: 12; strong: false; text: c.model.deviceNote(row.d) } }
                    }
                }
            }
        }
    }
}
