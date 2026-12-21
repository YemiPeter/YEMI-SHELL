import QtQuick
import Quickshell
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

    readonly property real cardWidth: (width - 2 * spacing) / 3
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
                checked: root.islandStyle && QsSingletons.Flags.islandKind !== "rosa"
                onClicked: { QsSingletons.Flags.islandKind = "island"; QsSingletons.Flags.barStyle = "island"; }
            }
            // Quickintosh's whole desktop (Flags.barStyle "quickintosh").
            QuickToggle {
                objectName: "islandBarStyleQuickintosh"
                icon: "grid"
                label: "Mac"
                checked: QsSingletons.Flags.barStyle === "quickintosh"
                onClicked: QsSingletons.Flags.barStyle = "quickintosh"
            }
            // Rosa's island (Flags.islandKind), Quickintosh's default island.
            QuickToggle {
                objectName: "islandKindRosa"
                icon: "grid"
                label: "Rosa"
                checked: root.islandStyle && QsSingletons.Flags.islandKind === "rosa"
                onClicked: { QsSingletons.Flags.islandKind = "rosa"; QsSingletons.Flags.barStyle = "island"; }
            }
        }
    }

    Card {
        width: root.cardWidth
        height: root.height
        title: "Look"

        Row {
            anchors.centerIn: parent
            spacing: 10

            QuickToggle {
                objectName: "islandGlassToggle"
                icon: "moon"
                label: "Glass"
                checked: Settings.glass
                onClicked: QsSingletons.Flags.islandGlass = !Settings.glass
            }
            // Lyrics on the media card; off also stops fetching from lrclib.net.
            QuickToggle {
                objectName: "islandLyricsToggle"
                icon: "music"
                label: "Lyrics"
                checked: Settings.showLyrics
                onClicked: QsSingletons.Flags.islandLyrics = !Settings.showLyrics
            }
            // The full Settings window (Quickintosh's Settings app; scripts/open-settings.sh).
            QuickToggle {
                objectName: "islandOpenSettings"
                icon: "settings"
                label: "Settings"
                checked: false
                onClicked: Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh"])
            }
        }
    }

    Card {
        width: root.cardWidth
        height: root.height
        title: "Dock"

        Row {
            anchors.centerIn: parent
            spacing: 8

            QuickToggle {
                objectName: "islandDockAutoHide"
                icon: "chevronRight"
                label: "Auto-hide"
                checked: QsSingletons.Flags.islandDockMode !== "always"
                onClicked: QsSingletons.Flags.islandDockMode = checked ? "always" : "autohide"
            }
            QuickToggle {
                objectName: "islandDockMagnify"
                icon: "focus"
                label: "Magnify"
                checked: QsSingletons.Flags.islandDockMagnify
                onClicked: QsSingletons.Flags.islandDockMagnify = !QsSingletons.Flags.islandDockMagnify
            }
        }
    }
}
