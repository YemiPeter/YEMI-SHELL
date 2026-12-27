// YEMI-Shell: the island's Notifications page (owner, 2026-12-25), in place of rosa's list (page 4), in one
// of two looks, chosen by Flags.islandNotifLook (a switch in Settings later; "apps" the default):
//   "apps"   layout B: your apps down the left, the chosen app's notifications on a lifted card (NotifApps.qml)
//   "stacks" layout C: a card stack per app on a sliding row that spreads out on a tap (NotifStacks.qml)
// Both read rosa's NotifService (the shell's one notification server feeds it). Logic in notchnotif.js.
import QtQuick
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchnotif.js" as N

Item {
    id: root
    onVisibleChanged: NotifService.markRead()      // seen here: none wait on the resting island any more, also those Do Not Disturb held back
    objectName: "notchNotif"
    property real u: 1
    readonly property var wantSize: N.size(u)
    readonly property string look: N.look(lookOverride || QsSingletons.Flags.islandNotifLook)
    property string lookOverride: ""   // tests
    readonly property color accent: QsSingletons.Theme.vermLit
    property var appGroups: NotifService.appGroupsList
    property var systemGroups: NotifService.systemGroupsList
    property var received: n => NotifService.receivedTime(n)
    readonly property var list: N.apps(appGroups, systemGroups, received)
    readonly property bool preview: SettingsPreferences.canPreview()
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    readonly property alias appsLook: apps
    readonly property alias stacksLook: stacks
    NotifApps {
        id: apps
        anchors.fill: parent
        visible: root.look === "apps"
        u: root.u
        appGroups: root.appGroups; systemGroups: root.systemGroups; received: root.received
    }
    Loader {
        id: stacks
        anchors.fill: parent
        active: root.look === "stacks"
        focus: active
        sourceComponent: NotifStacks {
            u: root.u; accent: root.accent; list: root.list; received: root.received; preview: root.preview
            focus: true
        }
    }
}
