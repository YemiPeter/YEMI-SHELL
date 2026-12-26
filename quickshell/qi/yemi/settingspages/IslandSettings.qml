// YEMI-Shell: the Settings window's Dynamic Island page, its first sections (owner, 2026-12-26: Settings look A, "start
// with the Dynamic Island page first"): the island's material, the look of every island card, how a notification
// arrives, and which optional cards have an icon in Extensions. Each writes the setting the island already reads
// (singletons/Flags.qml; docs/FLAGS.md), so the running island changes at once. Built from the shell's shared
// parts (quickshell/look/), in the one look (singletons/Look.qml). The lists are in islandsettings.js.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "islandsettings.js" as IS

ColumnLayout {
    id: page
    objectName: "yemiIslandSettings"
    property real u: 1
    property var flags: QsSingletons.Flags          // tests hand in a stand-in
    spacing: 14 * u

    function set(key, value) { page.flags[key] = value }

    Look.Section {
        objectName: "yemiIslandMaterial"
        Layout.fillWidth: true
        u: page.u
        title: "Material"
        Look.Choice {
            Layout.fillWidth: true; u: page.u
            label: "The island's colour"
            hint: "Transparent and glass come later"
            options: IS.MATERIALS
            current: IS.current(page.flags.islandMaterial, IS.MATERIALS)
            onPicked: key => page.set("islandMaterial", key)
        }
    }

    Look.Section {
        objectName: "yemiIslandLooks"
        Layout.fillWidth: true
        u: page.u
        title: "Looks"
        columns: page.width > 620 * page.u ? 2 : 1
        Repeater {
            model: IS.LOOKS
            Look.Choice {
                required property var modelData
                objectName: "look-" + modelData.flag
                Layout.fillWidth: true; u: page.u
                label: modelData.name
                options: modelData.options
                current: IS.current(page.flags[modelData.flag], modelData.options)
                onPicked: key => page.set(modelData.flag, key)
            }
        }
    }

    Look.Section {
        objectName: "yemiIslandPop"
        Layout.fillWidth: true
        u: page.u
        title: "A notification arriving"
        Look.Choice {
            objectName: "look-islandNotifPop"
            Layout.fillWidth: true; u: page.u
            label: "How it shows on the island"
            options: IS.NOTIF_POP
            current: IS.current(page.flags.islandNotifPop, IS.NOTIF_POP)
            onPicked: key => page.set("islandNotifPop", key)
        }
    }

    Look.Section {
        objectName: "yemiIslandCards"
        Layout.fillWidth: true
        u: page.u
        title: "Cards in Extensions"
        columns: page.width > 620 * page.u ? 3 : 2
        Repeater {
            model: IS.CARDS
            Look.SwitchTile {
                required property var modelData
                objectName: "card-" + modelData.flag
                u: page.u
                label: modelData.name
                checked: page.flags[modelData.flag] !== false
                onToggled: on => page.set(modelData.flag, on)
            }
        }
    }
}
