// YEMI-Shell: Settings → Bar & Island (owner, 2026-12-28; docs/BAR.md): one place for the bar, the date and time and the island.
// Its tabs are in BarIslandTabs.qml, the pages behind its rows in BarIslandSub.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.qi.services
import qs.qi.ui.settings.widgets
import qs.qi.rosa.services as Rosa
import "../../island-shelf"

ContentPage {
    id: root
    signal navigate(string page)
    function reveal(what) { tabs.reveal(what) }      // called by the window: the tab for a search result or an old page's name
    pageTitle: "Bar & Island"
    BarIslandTabs {
        id: tabs
        objectName: "barIslandTabs"
        Layout.fillWidth: true
        config: Rosa.IslandConfig; prefs: Rosa.Prefs
        topbar: ShellConfig.options.topbar; menuBar: ShellConfig.options.menuBar
        nav: ShelfNavigation; policy: ActivityIconPolicy
        screens: Quickshell.screens.length
        onOpen: page => root.navigate(page)
        onTabChanged: root.contentItem.contentY = 0
    }
}
