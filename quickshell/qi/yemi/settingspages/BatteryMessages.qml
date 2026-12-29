// YEMI-Shell: when the battery speaks on the island (owner, 2026-12-29: "20%, 50% to indicate low battery or mid battery"): the charger going
// in, out, and full; and the levels on the way down (Flags.batteryLevels). Above: what it looks like, with one of the four flips at random, as
// on the island. Logic: notchpower.js (levels, message) and notchflip.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../notchflip" as Flip
import "../notchbot" as Bot
import "../notchpower/notchpower.js" as P

ColumnLayout {
    id: page
    property bool front: Window.active             // it moves only while the window is in front
    readonly property var lk: QsSingletons.Look
    readonly property var flags: QsSingletons.Flags
    spacing: 16

    // show one of them above: a pretend battery, never the real one
    function show(kind, pct, plugged, full) { flip.kind = ""; flip.end(); flip.demo = { kind: kind, pct: pct, plugged: plugged, full: full }; flip.kind = kind; over.restart() }
    function level(l) { show("low", l, false, false) }

    Rectangle {
        Layout.fillWidth: true; implicitHeight: 138; radius: 22
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.darker(page.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(page.lk.accent, 3.6) } }
        Rectangle {
            id: isle
            objectName: "sampleIsland"
            anchors.centerIn: parent; clip: true; color: page.lk.stage; radius: height / 2
            width: 196 + (344 - 196) * flip.grow; height: 36 + (78 - 36) * flip.grow
            Bot.ClosedBot { id: bot; anchors.centerIn: parent; width: isle.width; height: 36; notch: 0; moving: page.front && ShellMotion.motionScale > 0; visible: page.flags.islandBot && !flip.hides }
            Flip.FlipMessage { id: flip; objectName: "sampleFlip"; anchors.fill: parent; notch: false; h: 36; still: !page.front || !(ShellMotion.motionScale > 0); rest: bot; restShown: page.flags.islandBot; ready: page.visible }
        }
        Timer { id: over; interval: P.CHARGE_MS; onTriggered: flip.kind = "" }
    }
    Look.Section {
        Layout.fillWidth: true
        title: "The charger"
        Look.SwitchTile { objectName: "onPlug"; label: "Plugged in"; hint: "Charging, and how long until it is full"
            checked: page.flags.batteryOnPlug; onToggled: on => { page.flags.batteryOnPlug = on; if (on) page.show("power", 64, true, false) } }
        Look.SwitchTile { objectName: "onUnplug"; label: "Taken out"; hint: "Only the percentage"
            checked: page.flags.batteryOnUnplug; onToggled: on => { page.flags.batteryOnUnplug = on; if (on) page.show("power", 64, false, false) } }
        Look.SwitchTile { objectName: "onFull"; label: "Full"; hint: "You can take the charger out"
            checked: page.flags.batteryOnFull; onToggled: on => { page.flags.batteryOnFull = on; if (on) page.show("power", 100, true, true) } }
    }
    Look.Section {
        Layout.fillWidth: true
        title: "Tell me at"
        Repeater {
            model: P.LEVELS
            Look.SwitchTile {
                required property int modelData
                objectName: "level-" + modelData
                label: modelData + "%"
                hint: P.levelWord(modelData)
                enabled: modelData !== P.LAST
                checked: P.levels(page.flags.batteryLevels).indexOf(modelData) >= 0
                onToggled: on => { page.flags.batteryLevels = P.toggled(page.flags.batteryLevels, modelData); if (on) page.level(modelData) }
            }
        }
    }
}
