// YEMI-Shell (not imported): connects YEMI SHELL's notch to the shell.
//  - Notifications: the shell's one notification server (pill Singletons/Notifs)
//    hands each kept notification to their NotifService and the notch, as their
//    shell.qml / TopBar.qml do with their own server (never a second server).
//  - One Do Not Disturb: rosa's island silences pop-ups by NotifService.dndEnabled, the shell's keys
//    (Home, Extensions, the bar) flip Flags.dnd; each follows the other (owner's find, 2026-12-25).
//  - Keys and IPC (Ipc.qml routes them to the island's IslandState) and the
//    media card's collapse button open or close the notch.
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../modules/pill/Singletons" as PillS
import "../../modules/island/services" as IslandSvc
import "../../singletons" as QsSingletons
import "dnd"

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
            if (QsSingletons.Flags.barStyle === "mac") root.follow(notification)
            if (NotifService.passesDnd(notification) && ShellConfig.options.topbar.notchVisible)
                NotchState.notifyIncoming(notification.appName, notification.summary, notification.appIcon)
        }
    }

    // On the Mac style a message stays open after its preview, so its sender can change it: "2 new messages". Then it is news again: it
    // rings and shows, as a new one would. Not while its preview is up, nor for something that counts up (a download).
    function follow(n) {
        let heard = Date.now(), due = false;
        const changed = () => {
            if (due) return;
            due = true;
            Qt.callLater(() => {
                due = false;
                if (NotifService.indexOf(n) < 0 || (n.hints || {}).value !== undefined || Date.now() - heard < SettingsPreferences.notifications.duration) return;
                heard = Date.now();
                NotifService.pushPopup(n);
            });
        };
        n.summaryChanged.connect(changed);
        n.bodyChanged.connect(changed);
    }

    // One Do Not Disturb (see the top): either switch turned on or off turns the other the same way.
    Connections {
        target: root.enabled ? QsSingletons.Flags : null
        function onDndChanged() { if (NotifService.dndEnabled !== (QsSingletons.Flags.dnd === true)) NotifService.dndEnabled = QsSingletons.Flags.dnd === true }
    }
    Connections {
        target: root.enabled ? NotifService : null
        function onDndEnabledChanged() { if ((QsSingletons.Flags.dnd === true) !== NotifService.dndEnabled) QsSingletons.Flags.dnd = NotifService.dndEnabled }
    }
    // Game mode is a level of it
    GameLevel { enabled: root.enabled }
    // At start the shell's saved switch wins: NotifService restores its own when ShellConfig is ready, so
    // this runs after that too.
    function keepShellDnd() { if (root.enabled && QsSingletons.Flags.dnd === true) NotifService.dndEnabled = true }
    Component.onCompleted: keepShellDnd()
    Connections { target: ShellConfig; function onReadyChanged() { Qt.callLater(root.keepShellDnd) } }

    Connections {
        target: root.enabled && root.keys ? IslandSvc.IslandState : null
        function onToggleRequested(tab) { NotchState.toggleExpanded() }
        function onOpenRequested(tab) { if (!NotchState.expanded) NotchState.toggleExpanded() }
        function onCloseRequested() { NotchState.close() }
    }
}
