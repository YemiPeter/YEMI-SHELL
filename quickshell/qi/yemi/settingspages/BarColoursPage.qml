// YEMI-Shell: Settings → Menu Bar → Colours: the colour of the bar's text and icons (ShellConfig topbar.foregroundMode), and
// the owner's own one.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import qs.qi.components
import qs.qi.ui.settings.widgets
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "barpage.js" as B

ContentPage {
    id: root
    pageTitle: "Bar colours"
    readonly property var topbar: ShellConfig.options.topbar
    Look.Section {
        Layout.fillWidth: true
        title: "Text and icons"
        Repeater {
            model: B.COLOURS
            Look.PickRow {
                required property var modelData
                objectName: "colour-" + modelData.key
                label: modelData.label; hint: modelData.hint
                checked: B.colour(root.topbar.foregroundMode).key === modelData.key
                onPicked: root.topbar.foregroundMode = modelData.key
            }
        }
        Rectangle {
            visible: root.topbar.foregroundMode === "custom"
            Layout.fillWidth: true; implicitHeight: 52; radius: 14; color: QsSingletons.Look.well
            ColorSetting {
                objectName: "ownColour"
                anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                label: "Your own colour"; value: root.topbar.foregroundColor
                onPicked: colour => root.topbar.foregroundColor = String(colour)
            }
        }
    }
}
