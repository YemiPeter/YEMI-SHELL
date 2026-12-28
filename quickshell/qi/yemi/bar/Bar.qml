// YEMI-Shell: the bar, bare on purpose (owner, 2026-12-28: "leave just the calendar and time at the far right", to build
// something of their own here). Only the date and time; a press opens the island's Calendar. The bar that was here
// (logo, app menus, tray, Wi-Fi, Bluetooth, battery, volume, search, quick controls) is kept in quickshell/attic/old-bar.
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.rosa.services as Rosa
import "../../../modules/island/services" as IslandSvc
import "../../../singletons" as QsSingletons
import "../barclock" as BarClock

Item {
    id: bar
    property var hostWindow: null
    property bool overviewVisible: false
    // the open island may take the whole strip: the bar steps aside for it
    readonly property bool islandOver: ShellConfig.options.topbar.notchVisible && Rosa.IslandConfig.s("enabled") && Rosa.IslandConfig.s("barTakeover")
        && !!hostWindow && !!hostWindow.screen && Rosa.IslandBus.expandedScreens[hostWindow.screen.name] === true
    implicitHeight: 32
    anchors { top: parent.top; left: parent.left; right: parent.right }

    Item {
        objectName: "menubar-date"
        anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
        width: clock.implicitWidth; height: clock.implicitHeight
        // gone while the island shows the date and time
        visible: ShellConfig.options.topbar.clockVisible && !(QsSingletons.Flags.islandShowsTime && ShellConfig.options.topbar.notchVisible)
        enabled: !bar.islandOver
        opacity: bar.islandOver || bar.overviewVisible ? 0 : press.containsMouse ? 0.7 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(180); easing.type: Easing.OutCubic } }

        SystemClock { id: tick; precision: SystemClock.Minutes }
        BarClock.BarClock {
            id: clock
            look: QsSingletons.Flags.barClock; font: QsSingletons.Flags.barClockFont
            now: tick.date; showDate: ShellConfig.options.topbar.clockTextVisible; locale: Qt.locale(I18n.localeName)
            color: TopBarStyle.colorFor(bar.hostWindow ? bar.hostWindow.screen : null, "right")
        }
        MouseArea {
            id: press
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: IslandSvc.IslandState.toggleRequested("calendar")
        }
    }
}
