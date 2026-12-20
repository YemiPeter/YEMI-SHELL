// YEMI-Shell (not imported): connects Quickintosh's notch to the shell.
//  - Notifications: the shell's one notification server (pill Singletons/Notifs)
//    hands each kept notification to their NotifService and the notch, as their
//    shell.qml / TopBar.qml do with their own server (never a second server).
//  - Keys and IPC (Ipc.qml routes them to the island's IslandState) and the
//    media card's collapse button open or close the notch.
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../modules/pill/Singletons" as PillS
import "../../modules/island/services" as IslandSvc

Scope {
    id: root

    property bool enabled: true
    // Keys and IPC open the notch; off in rosa mode, where RosaBridge answers them
    // (notifications still flow: rosa's island reads the same service).
    property bool keys: true

    Connections {
        target: root.enabled ? PillS.Notifs : null
        function onReceived(notification) {
            NotifService.receive(notification)
            if (!NotifService.dndEnabled && ShellConfig.options.topbar.notchVisible)
                NotchState.notifyIncoming(notification.appName, notification.summary, notification.appIcon)
        }
    }

    Connections {
        target: root.enabled && root.keys ? IslandSvc.IslandState : null
        function onToggleRequested(tab) { NotchState.toggleExpanded() }
        function onOpenRequested(tab) { if (!NotchState.expanded) NotchState.toggleExpanded() }
        function onCloseRequested() { NotchState.close() }
    }
}
