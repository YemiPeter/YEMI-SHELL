// YEMI-Shell: the island's Notifications page, layout C, "stacks" (owner, 2026-12-25; NotchNotif.qml chooses
// B or C): a sliding row with one card stack per app (newest app first; its newest card on top, two peeking
// behind, "+N"). Tap a stack: its cards spread out across the row and the other stacks slide away; the header
// reads the app's name with Back and "Clear <app>". Back (or Esc) folds it again. Positions in notchnotif.js
// (cardPos, rowWidth).
import QtQuick
import qs.qi.ui.topbar.statusarea.notifcenter
import "../islandstyle.js" as ST
import "notchnotif.js" as N
import "../../../singletons" as QsSingletons

Item {
    id: root
    objectName: "notifStacksLook"
    property real u: 1
    property color accent: "white"
    property var list: []              // N.apps(...)
    property var received: x => Date.now()
    property bool preview: true
    property string openApp: ""        // the spread app ("" none)
    property real spread: 0            // 0 folded .. 1 spread
    readonly property int openIndex: {
        for (var i = 0; i < list.length; i++) if (list[i].app === openApp) return i;
        return -1;
    }
    // the spread app went away (all dismissed): fold
    onOpenIndexChanged: if (openIndex < 0 && openApp !== "") { openApp = ""; spread = 0 }
    property double now: Date.now()
    Timer { interval: 15000; repeat: true; running: root.visible && root.list.length > 0; onTriggered: root.now = Date.now() }
    property bool animate: true       // recordings step the spread by hand
    Behavior on spread { enabled: root.animate; NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }

    function openStack(app) { row.contentX = 0; openApp = app; spread = 1 }
    function back() { row.contentX = 0; spread = 0; foldDone.restart() }
    Timer { id: foldDone; interval: 330; onTriggered: if (root.spread === 0) root.openApp = "" }
    Keys.onEscapePressed: ev => { if (root.openApp !== "") { root.back(); ev.accepted = true } else ev.accepted = false }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * root.u; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Pill: NotifPill { u: root.u; accent: root.accent }

    // ── header ────────────────────────────────────────────────────
    Row {
        x: 4 * root.u; height: N.HEAD_H * root.u; spacing: 8 * root.u
        Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{f009a}"; font.family: ST.ICON_FONT; font.pixelSize: 18 * root.u; color: root.accent }
        T { objectName: "notifStacksTitle"; anchors.verticalCenter: parent.verticalCenter; text: root.openApp !== "" ? root.openApp : "Notifications"
            font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: root.list.length > 0
            width: Math.max(22 * root.u, cnt.implicitWidth + 12 * root.u); height: 18 * root.u; radius: height / 2; color: QsSingletons.IslandTint.pill
            T { id: cnt; anchors.centerIn: parent; text: root.openIndex >= 0 ? root.list[root.openIndex].count : N.total(root.list); font.pixelSize: ST.T.sm * root.u; font.weight: Font.DemiBold } }
    }
    Row {
        anchors.right: parent.right; height: N.HEAD_H * root.u; spacing: 8 * root.u
        Pill { anchors.verticalCenter: parent.verticalCenter; visible: root.openApp === ""; objectName: "notifStacksDnd"; text: "Do not disturb"; lit: NotifService.dndEnabled
               onPressed: NotifService.dndEnabled = !NotifService.dndEnabled }
        Pill { anchors.verticalCenter: parent.verticalCenter; visible: root.openApp === "" && root.list.length > 0; text: "Clear all"; onPressed: NotifService.dismissAll() }
        Pill { anchors.verticalCenter: parent.verticalCenter; visible: root.openApp !== ""; objectName: "notifStacksBack"; text: "Back"; onPressed: root.back() }
        Pill { anchors.verticalCenter: parent.verticalCenter; visible: root.openApp !== ""; text: "Clear " + root.openApp
               onPressed: { var g = root.list[root.openIndex]; root.back(); if (g) NotifService.dismissGroup(g.items) } }
    }

    // nothing to show
    Column {
        anchors.centerIn: parent; anchors.verticalCenterOffset: N.HEAD_H / 2 * root.u; spacing: 6 * root.u
        visible: root.list.length === 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f009a}"; font.family: ST.ICON_FONT; font.pixelSize: 30 * root.u; color: ST.C.textFaint }
        T { anchors.horizontalCenter: parent.horizontalCenter; text: "No notifications"; font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
        T { anchors.horizontalCenter: parent.horizontalCenter; color: ST.C.textDim; text: NotifService.dndEnabled ? "Do not disturb is on" : "You're all caught up" }
    }

    // ── the row ───────────────────────────────────────────────────
    Flickable {
        id: row
        objectName: "notifStacksRow"
        y: (N.STACK_TOP - 6) * root.u; width: parent.width; height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        contentWidth: N.rowWidth(root.list.map(g => g.count), root.openIndex, root.spread) * root.u
        contentHeight: height
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                var d = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y
                row.contentX = Math.max(0, Math.min(row.contentWidth - row.width, row.contentX - d))
            }
        }
        Repeater {
            model: root.list
            Item {
                id: stack
                required property var modelData
                required property int index
                objectName: "notifStack-" + modelData.app
                Repeater {
                    // folded: the top card and two behind; spread (or spreading): all of them
                    model: root.openIndex === stack.index ? stack.modelData.items : stack.modelData.items.slice(0, N.MAX_PEEK + 1)
                    NotifCard {
                        id: nc
                        required property var modelData
                        required property int index
                        readonly property var pos: N.cardPos(stack.index, index, root.openIndex, root.spread)
                        readonly property bool spreadHere: root.openIndex === stack.index && root.spread > 0.99
                        objectName: "notifCard-" + stack.modelData.app + "-" + index
                        u: root.u; accent: root.accent; preview: root.preview; received: root.received; now: root.now
                        n: modelData
                        x: pos.x * root.u; y: (6 + pos.y) * root.u
                        z: pos.z; scale: pos.scale; opacity: pos.opacity; transformOrigin: Item.Center
                        visible: pos.shown && opacity > 0.01
                        front: pos.front
                        live: spreadHere
                        more: index === 0 && !spreadHere && root.openIndex !== stack.index ? stack.modelData.count - 1 : 0
                        // a folded stack: tap it to spread it
                        TapHandler { enabled: !nc.spreadHere && root.openIndex < 0; onTapped: root.openStack(stack.modelData.app) }
                        HoverHandler { enabled: !nc.spreadHere && root.openIndex < 0; cursorShape: Qt.PointingHandCursor }
                    }
                }
            }
        }
    }
    // soft edge where more cards wait
    Rectangle {
        visible: row.contentX < row.contentWidth - row.width - 1
        x: parent.width - width; y: row.y; width: 28 * root.u; height: row.height
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(QsSingletons.IslandTint.ground, 0) } GradientStop { position: 1; color: QsSingletons.IslandTint.ground } }
    }
}
