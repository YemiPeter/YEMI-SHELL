// YEMI-Shell: Settings → Menu Bar → Buttons: which buttons the bar's controls show, a switch each (Flags.barControlsOff). The
// small key beside the battery in the controls opens this page.
import QtQuick
import QtQuick.Layouts
import qs.qi.ui.settings.widgets
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barpanel/barpanel.js" as Panel

ContentPage {
    id: root
    pageTitle: "Buttons in the controls"
    readonly property var flags: QsSingletons.Flags
    Look.Section {
        Layout.fillWidth: true
        title: "Shown in the controls"
        Repeater {
            model: Panel.BUTTONS
            Look.SwitchTile {
                required property var modelData
                objectName: "button-" + modelData.key
                label: modelData.name
                checked: !Panel.has(root.flags.barControlsOff, modelData.key)
                onToggled: on => root.flags.barControlsOff = Panel.switched(root.flags.barControlsOff, modelData.key, on)
            }
        }
    }
}
