// YEMI-written. In rosa mode (Flags.islandKind "rosa"), the island keys and IPC (Ipc.qml routes
// them to the island's IslandState) drive rosa's island instead of the hidden notch:
//  - a tab opens rosa's dashboard on the matching shelf page, the same tab again closes it;
//  - calendar opens rosa's calendar panel, settings opens the Settings window on Dynamic Island;
//  - `qs ipc call island close` closes the dashboard.
import QtQuick
import Quickshell
import qs.qi.services
import "../../modules/island/services" as IslandSvc

Scope {
    id: root

    // RosaIntegration, for its panels (calendar).
    property var integration: null
    property string openTab: ""

    // Shelf pages (rosa/overlays/IslandDashboard.qml): 0 overview, 1 forecast, 2 performance,
    // 3 media, 4 notifications, 7 clipboard.
    readonly property var pages: ({ overview: 0, weather: 1, stats: 2, media: 3, notifications: 4, clipboard: 7 })

    function pageFor(tab) { return pages.hasOwnProperty(tab) ? pages[tab] : 0 }

    function open(tab) {
        if (tab === "settings") { SettingsLauncher.open("island"); return }
        if (tab === "calendar") { if (integration) integration.openPanel("calendar"); return }
        ShelfState.reveal(pageFor(tab))
        openTab = tab || "overview"
    }

    function close() {
        ShelfState.closeRequested()
        openTab = ""
    }

    Connections {
        target: IslandSvc.IslandState
        function onToggleRequested(tab) {
            if (ShelfState.yemiDashboardOpen && root.openTab === (tab || "overview")) root.close()
            else root.open(tab)
        }
        function onOpenRequested(tab) { root.open(tab) }
        function onCloseRequested() { root.close() }
    }

    Connections {
        target: ShelfState
        function onYemiDashboardOpenChanged() { if (!ShelfState.yemiDashboardOpen) root.openTab = "" }
    }
}
