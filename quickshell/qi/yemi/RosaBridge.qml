// YEMI-written. In rosa mode (Flags.islandKind "rosa"), the island keys and IPC (Ipc.qml routes
// them to the island's IslandState) drive rosa's island instead of the hidden notch:
//  - a tab opens rosa's dashboard on the matching shelf page, the same tab again closes it;
//  - with the NotchBar dashboard on, overview / stats / calendar open the owner's Home, Stats and
//    Calendar cards; otherwise calendar opens rosa's calendar panel; settings opens the Settings window;
//  - `qs ipc call island close` closes the dashboard.
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.rosa.services as Rosa
import "../rosa/design" as RosaDesign
import "../../modules/island/services" as IslandSvc
import "../../singletons" as QsSingletons

Scope {
    id: root

    // RosaIntegration, for its panels (calendar).
    property var integration: null
    property string openTab: ""

    // Shelf pages (rosa/overlays/IslandDashboard.qml): 0 overview, 1 forecast, 2 performance,
    // 3 media, 4 notifications, 7 clipboard.
    readonly property var pages: ({ overview: 0, weather: 1, stats: 2, media: 3, notifications: 4, clipboard: 7 })

    function pageFor(tab) { return pages.hasOwnProperty(tab) ? pages[tab] : 0 }

    // The owner's NotchBar cards (Flags.islandDashboard): Home, Stats and Calendar are views of page 0.
    readonly property var views: ({ overview: "home", home: "home", stats: "stats", calendar: "calendar", widgets: "widgets" })

    function open(tab) {
        if (tab === "settings") { SettingsLauncher.open("island"); return }
        if (QsSingletons.Flags.islandDashboard && views.hasOwnProperty(tab || "overview")) {
            ShelfState.yemiViewRequest = "";
            ShelfState.yemiViewRequest = views[tab || "overview"];
            ShelfState.reveal(0);
            openTab = tab || "overview";
            return;
        }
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

    // Pop-ups rosa listens for but nothing here sent (found 2026-12-28).
    // "Apps opening": started from our dock or launcher. `running: true` because an app may open under another window name;
    // without it rosa would say "didn't open" after 10 seconds about an app that did.
    Connections {
        target: QsSingletons.AppLaunches
        function onLaunched(entry) {
            Rosa.IslandBus.launching({ id: entry.id, name: entry.name, icon: entry.icon, startupClass: entry.startupClass, running: true })
        }
    }
    // "Wallpaper": the wallpaper file changed (the first read at start-up is not a change).
    property string lastWallpaper: QsSingletons.WallpaperState.current
    Connections {
        target: QsSingletons.WallpaperState
        function onCurrentChanged() {
            const now = QsSingletons.WallpaperState.current, was = root.lastWallpaper;
            if (now !== "") root.lastWallpaper = now;
            if (was !== "" && now !== "" && now !== was) Rosa.IslandBus.wallApplied(now, RosaDesign.Colors.accent)
        }
    }

    Connections {
        target: ShelfState
        function onYemiDashboardOpenChanged() { if (!ShelfState.yemiDashboardOpen) root.openTab = "" }
    }

    // `qs ipc call island open <tab>` / `close` (IslandState's handler) also answer while this bridge runs,
    // in the Mac style with rosa too, where the first island is not live: one handler, never two.
    Component.onCompleted: IslandSvc.IslandState.bridged = true
    Component.onDestruction: IslandSvc.IslandState.bridged = false
}
