// YEMI-Shell: Settings → Menu Bar (owner, 2026-12-28; docs/BAR.md): the bar beside the island. One row per feature; its designs
// and longer choices are on the page behind the row. Mac style only: the other two have no bar.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import qs.qi.ui.settings.widgets
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock/barclock.js" as C
import "../barpanel/barpanel.js" as Panel
import "barpage.js" as B

ContentPage {
    id: root
    signal navigate(string page)
    pageTitle: "Menu Bar"
    readonly property var flags: QsSingletons.Flags
    readonly property var menuBar: ShellConfig.options.menuBar

    Look.Section {
        Layout.fillWidth: true
        title: "Left side"
        Look.SwitchTile {
            objectName: "barAppIcons"
            label: "Open apps"; hint: "One icon for each app that is open"
            checked: root.flags.barAppIcons; onToggled: on => root.flags.barAppIcons = on
        }
        Look.SwitchTile {
            objectName: "barAppName"
            label: "App name"; hint: "The app you are using shows its name"
            checked: root.flags.barAppName; onToggled: on => root.flags.barAppName = on
        }
    }
    Look.Section {
        Layout.fillWidth: true
        title: "Right side"
        Look.SwitchTile {
            objectName: "barControls"
            label: "Controls"; hint: "Wi-Fi, Bluetooth, brightness, volume"
            checked: root.flags.barControls; onToggled: on => root.flags.barControls = on
        }
        Look.SwitchTile {
            objectName: "barPercent"
            label: "Battery percentage"; hint: "The number inside the battery"
            checked: root.flags.barBatteryPercent; onToggled: on => root.flags.barBatteryPercent = on
        }
        Look.LinkRow {
            objectName: "barDateTime"
            Layout.fillWidth: true
            label: "Date and time"; hint: "What it shows, its design and its font"
            value: root.flags.islandShowsTime ? "On the island" : C.label(root.flags.barClock)
            onOpened: root.navigate("bar-datetime")
        }
    }
    Look.Section {
        Layout.fillWidth: true
        title: "The whole bar"
        Look.SwitchTile {
            objectName: "barBackground"
            label: "Background"; hint: "Off leaves only the icons, buttons, date and time"
            checked: root.flags.barBackground; onToggled: on => root.flags.barBackground = on
        }
        Look.SwitchTile {
            objectName: "barHides"
            label: "Hide when not in use"; hint: "Comes back at the top edge of the screen"
            checked: B.hides(root.menuBar)
            onToggled: on => { const to = B.hideWrites(on); root.menuBar.hideMode = to.hideMode; root.menuBar.autoHide = to.autoHide }
        }
        Look.LinkRow {
            objectName: "barColours"
            Layout.fillWidth: true
            label: "Colours"; hint: "Of the text and the icons"
            value: B.colour(ShellConfig.options.topbar.foregroundMode).short
            onOpened: root.navigate("bar-colours")
        }
    }
    Look.Section {
        Layout.fillWidth: true
        title: "Inside the controls"
        Look.LinkRow {
            objectName: "barButtons"
            Layout.fillWidth: true
            label: "Buttons"; hint: "Which ones the controls show"
            value: B.count(Panel.shown(root.flags.barControlsOff, []).length, Panel.BUTTONS.length)
            onOpened: root.navigate("bar-controls")
        }
        Look.SwitchTile {
            objectName: "barAnimated"
            label: "Animated buttons"; hint: "Off brings back the simple buttons and sliders"
            checked: root.flags.barControlsAnimated; onToggled: on => root.flags.barControlsAnimated = on
        }
    }
}
