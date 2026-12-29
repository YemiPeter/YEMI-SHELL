// YEMI-Shell: the Bluetooth card of the bar's controls (owner's pick: the device; docs/BAR.md): the connected device big, with its
// battery; the others below, and new ones while it searches: a press connects, pairs or disconnects. Search looks again, or
// stops looking; Forget devices turns the list into one to tidy up (owner, 2026-12-29).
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
    readonly property var others: model.devices.filter(d => (!hero || d.address !== hero.address) && (d.named || d.paired) && (!tidy || d.paired))
    property bool tidy: false                 // a press forgets
    readonly property var byAddress: { const by = {}; for (const d of model.devices) by[d.address] = d; return by }
    function icon(d) { return model.iconOf(d) || "bluetooth" }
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
                Row {
                    id: end
                    visible: !!c.hero && !c.waited; spacing: 8
                    Action { objectName: "btKey"; visible: !drop.asking; height: 32; strong: false; name: "Disconnect"; moving: c.moving; onTapped: c.model.press(c.hero) }
                    ForgetKey { id: drop; objectName: "btForget"; height: 32; moving: c.moving; what: c.hero ? c.hero.name : ""; onSure: c.model.forgetDevice(c.hero) }
                }
            }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        CardKeys {
            moving: c.moving; t: c.t; searching: c.model.looking; stops: true; second: c.tidy ? "Done" : "Forget devices"; secondIcon: c.tidy ? "done" : "bin"; secondOn: c.tidy
            onSearch: { const on = !c.model.looking; c.tidy = false; c.model.look(on) }
            onOther: { c.tidy = !c.tidy; if (c.tidy) c.model.look(false) }
        }
    }
    Part {
        order: 2; from: c.from; moving: c.moving
        Column {
            width: c.width; spacing: 8
            Word { objectName: "btList"; x: 8; size: 13; strong: false; font.weight: Font.DemiBold
                   text: c.tidy ? (c.others.length ? "Press a device to forget it" : "No other saved devices") : c.others.length ? "Other devices" : c.model.looking ? "Looking for devices near you" : "No other devices found" }
            Tiles {
                count: c.others.length
                Repeater {
                    model: ScriptModel { values: c.others.map(d => d.address) }
                    Tile {
                        required property string modelData
                        readonly property var d: c.byAddress[modelData] || ({ name: "", icon: "", connected: false })
                        objectName: "device-" + modelData
                        icon: c.icon(d); name: d.name; note: c.model.deviceNote(d); on: d.connected; moving: c.moving; removing: c.tidy
                        onChosen: c.model.press(d)
                        onForgotten: c.model.forgetDevice(d)
                    }
                }
            }
        }
    }
}
