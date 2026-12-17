import QtQuick
import "../../services"
import "../../theme"
import "../../../../singletons" as QsSingletons
import ".."

// The island's own settings (docs/ISLAND.md item 2). In the island style the
// pill is off, so this is where the bar style is switched back to Pill.
// More sections come later.
Row {
    id: root

    spacing: 10

    readonly property real cardWidth: (width - spacing) / 2
    readonly property bool islandStyle: QsSingletons.Flags.barStyle === "island"

    Card {
        width: root.cardWidth
        height: root.height
        title: "Bar style"

        Row {
            anchors.centerIn: parent
            spacing: 8

            QuickToggle {
                objectName: "islandBarStylePill"
                icon: "grid"
                label: "Pill"
                checked: !root.islandStyle
                onClicked: QsSingletons.Flags.barStyle = "pill"
            }
            QuickToggle {
                objectName: "islandBarStyleIsland"
                icon: "music"
                label: "Island"
                checked: root.islandStyle
                onClicked: QsSingletons.Flags.barStyle = "island"
            }
        }
    }

    Card {
        width: root.cardWidth
        height: root.height
        title: "Look"

        QuickToggle {
            anchors.centerIn: parent
            objectName: "islandGlassToggle"
            icon: "moon"
            label: "Glass"
            checked: Settings.glass
            onClicked: QsSingletons.Flags.islandGlass = !Settings.glass
        }
    }
}
