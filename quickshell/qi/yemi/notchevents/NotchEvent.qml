// YEMI-Shell: one island pop-up in the one design (owner, 2026-12-26), in place of rosa's ActivitySurface
// (patch rosaevents in qi/tools/qi-yemi.py). "compact": a pill in the notch (copied, caps lock, keyboard layout,
// workspace numbers, sound output, Do not disturb, print, done / failed). "expanded": one lifted card with a
// round icon key, the main words big, what it is under them, and its key (call: Decline and Accept; device:
// a charge bar; weather: opens the Weather page). The same inputs and signals as ActivitySurface.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.qi.rosa.services
import qs.qi.services as Native
import "../../island-shelf"
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchnotif" as NN
import "../../../singletons" as QsSingletons
import "notchevents.js" as E
import "../dnd/dndlevels.js" as DL
import "../notchnotif/notchnotif.js" as N

Item {
    id: ev
    objectName: "notchEvent"
    property var activity: ({})
    property string presentation: "compact"
    property bool interactive: true
    property bool replying: false
    property var call: null
    property bool dndOn: Dnd.active
    property int deskNow: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    signal activate()
    signal action(string name, string value)

    readonly property string kind: activity && activity.kind ? activity.kind : ""
    readonly property bool expanded: presentation === "expanded"
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property var lk: E.look(kind, activity, accent)
    readonly property var two: E.lines(activity)
    // the workspace numbers grow and shrink as they come: the island is told their final width, or it would go past it and back
    readonly property real preferredCompactWidth: {
        if (desks.count === 0) return Math.ceil(pillRow.implicitWidth + 28);
        let sum = badge.width + pillRow.spacing * desks.count; for (let i = 0; i < desks.count; i++) { const d = desks.itemAt(i); if (d) sum += d.full } return Math.ceil(sum + 28) }
    readonly property real rowWide: pillRow.implicitWidth
    readonly property real wantW: E.CARD_W
    readonly property real wantH: E.CARD_H
    implicitWidth: expanded ? E.CARD_W - 24 : preferredCompactWidth
    implicitHeight: expanded ? E.CARD_H : 26
    Accessible.role: Accessible.Button
    Accessible.name: two.main

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md; elide: Text.ElideRight; textFormat: Text.PlainText; font.features: { "tnum": 1 } }
    // the round icon key: the kind's colour, its icon in ink
    component Badge: Rectangle {
        property real s: 24
        width: s; height: s; radius: s / 2; color: ev.lk.tint
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: ST.SHADOW.key.y; blur: ST.SHADOW.key.blur; color: ST.C.shadowSoft }
        ShelfIcon { visible: ev.lk.icon !== ""; anchors.centerIn: parent; size: parent.s * 0.56; icon: "notch/" + ev.lk.icon + ".svg"; color: ST.C.ink; forceTint: true }
        Text { visible: ev.lk.icon === ""; anchors.centerIn: parent; text: ev.lk.glyph || ""; color: ST.C.ink; font.pixelSize: parent.s * 0.6; font.weight: Font.Bold }
    }

    // ---- the pill in the notch ----
    Row {
        id: pillRow
        objectName: "eventPill"
        visible: !ev.expanded
        anchors.centerIn: parent
        spacing: 8
        Badge { id: badge; anchors.verticalCenter: parent.verticalCenter; s: 22 }
        T {
            objectName: "eventPillText"
            visible: ev.kind !== "desk"
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 260)
            text: (ev.kind === "focus" ? E.focusText(ev.dndOn, EventMemory.held, DL.level(QsSingletons.Flags.dndLevel).name) : E.pillText(ev.kind, ev.activity, ev.dndOn)) + (ev.activity && ev.activity.value && ev.kind !== "clip" && ev.kind !== "timer" ? "  " + ev.activity.value : "")   // a timer: the time is already its words
            font.pixelSize: ST.T.lg; font.weight: Font.DemiBold
        }
        // a workspace switch: the numbers round it, the new one lit and named
        Repeater {
            id: desks
            model: ev.kind === "desk" && !ev.expanded ? E.deskNumbers(ev.deskNow) : []
            Rectangle {
                required property int modelData
                readonly property bool now: modelData === ev.deskNow
                objectName: now ? "eventDeskNow" : "eventDesk"
                anchors.verticalCenter: parent.verticalCenter
                height: 22; radius: 11
                readonly property real full: now ? Math.max(30, nowText.implicitWidth + 18) : 22
                width: full
                color: now ? ev.accent : QsSingletons.IslandTint.pill
                T { id: nowText; anchors.centerIn: parent; font.pixelSize: ST.T.sm; font.weight: Font.DemiBold
                    color: parent.now ? ST.C.ink : ST.C.textDim
                    text: parent.now && String(ev.activity.label || "") !== String(parent.modelData) && (ev.activity.label || "") !== ""
                          ? parent.modelData + " · " + ev.activity.label : String(parent.modelData) }
                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
        }
    }

    // ---- the card when the island opens wide ----
    Item {
        objectName: "eventCard"
        visible: ev.expanded
        anchors.fill: parent
        NW.LiftCard { anchors.fill: parent }
        Item {
            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
            // the caller's picture or letters; any other kind its icon key
            Item {
                id: lead
                anchors.verticalCenter: parent.verticalCenter
                width: 38; height: 38
                Badge { visible: ev.kind !== "call"; s: 38 }
                Rectangle { visible: ev.kind === "call"; anchors.fill: parent; radius: width / 2; color: "#5b6cff"
                    T { anchors.centerIn: parent; text: E.initials(ev.call ? ev.call.name : ev.two.main); font.weight: Font.DemiBold } }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                x: lead.width + 12; width: parent.width - x - side.width - 10
                spacing: 3
                TapHandler { enabled: ev.interactive && ev.kind !== "call"; onTapped: ev.activate() }
                T { objectName: "eventMain"; width: parent.width; font.pixelSize: ev.kind === "record" || ev.kind === "timer" ? ST.T.xl + 2 : ST.T.lg
                    font.weight: Font.DemiBold
                    text: ev.kind === "call" && ev.call ? ev.call.name || "Call" : ev.kind === "away" ? "Welcome back · " + EventMemory.awayTotal + " new" : ev.two.main }
                T { objectName: "eventSub"; width: parent.width; color: ST.C.textDim; font.pixelSize: ST.T.sm
                    visible: text !== "" && ev.kind !== "peri" && ev.kind !== "away"
                    text: ev.kind === "call" ? "Incoming" + (ev.call && ev.call.app ? " · " + ev.call.app : "") : ev.kind === "route" ? "Now playing on" : ev.kind === "updates" ? EventMemory.updateLine : ev.two.sub }
                // while you were away: a pill per app with its count
                Row {
                    objectName: "eventAway"
                    visible: ev.kind === "away"
                    spacing: 6
                    Repeater {
                        model: ev.kind === "away" ? EventMemory.awayList : []
                        Rectangle {
                            required property var modelData
                            height: 22; radius: 11; color: QsSingletons.IslandTint.pill
                            width: awayRow.implicitWidth + 16
                            Row { id: awayRow; anchors.centerIn: parent; spacing: 5
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 4; color: N.tint(parent.parent.modelData.app)[0] }
                                T { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: ST.T.sm
                                    text: (parent.parent.modelData.more ? "More" : parent.parent.modelData.app) + " " + parent.parent.modelData.count } }
                        }
                    }
                }
                // a device's charge
                Rectangle {
                    objectName: "eventCharge"
                    visible: ev.kind === "peri" && E.charge(ev.activity) >= 0
                    width: parent.width; height: 5; radius: 3; color: QsSingletons.IslandTint.track
                    Rectangle { width: parent.width * Math.max(0, E.charge(ev.activity)); height: parent.height; radius: 3; color: ev.lk.tint }
                }
            }
            Row {
                id: side
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                T { visible: !!ev.activity.value && ev.kind !== "timer" && ev.kind !== "call"; anchors.verticalCenter: parent.verticalCenter
                    text: ev.activity.value || ""; color: ev.lk.tint; font.pixelSize: ST.T.xl; font.weight: Font.DemiBold }
                NN.NotifPill { objectName: "eventPlusMinute"; anchors.verticalCenter: parent.verticalCenter
                    visible: ev.kind === "timer" && !!Timers.soonest; accent: ev.accent; text: "+1 min"
                    onPressed: if (Timers.soonest) Timers.nudge(Timers.soonest.id, 60) }
                NN.NotifPill { objectName: "eventSwitchBack"; anchors.verticalCenter: parent.verticalCenter
                    visible: ev.kind === "route" && !!EventMemory.before; accent: ev.accent; lit: true; text: "Switch back"
                    onPressed: EventMemory.switchBack() }
                NN.NotifPill { objectName: "eventKey"; anchors.verticalCenter: parent.verticalCenter
                    visible: ev.kind !== "call" && (E.keyWord(ev.activity.action) !== "" || ev.kind === "weather" || ev.kind === "away" || ev.kind === "updates")
                    lit: true; accent: ev.kind === "record" ? ST.C.bad : ev.accent
                    text: ev.kind === "weather" ? "Weather" : ev.kind === "away" ? "Open" : ev.kind === "updates" ? "Update" : E.keyWord(ev.activity.action)
                    onPressed: ev.kind === "weather" ? Native.ShelfState.reveal(1) : ev.kind === "away" ? Native.ShelfState.reveal(4) : ev.kind === "updates" ? Quickshell.execDetached(E.UPDATE_CMD) : ev.action(ev.activity.action, "") }
                Rectangle { objectName: "eventDecline"; visible: ev.kind === "call"; width: 34; height: 34; radius: 17; color: ST.C.bad
                    ShelfIcon { anchors.centerIn: parent; size: 17; icon: "notch/close.svg"; color: "white"; forceTint: true }
                    TapHandler { onTapped: ev.action("decline", "") } Accessible.role: Accessible.Button; Accessible.name: "Decline" }
                Rectangle { objectName: "eventAccept"; visible: ev.kind === "call"; width: 34; height: 34; radius: 17; color: ST.C.good
                    ShelfIcon { anchors.centerIn: parent; size: 17; icon: "notch/phone.svg"; color: ST.C.ink; forceTint: true }
                    TapHandler { onTapped: ev.action("accept", "") } Accessible.role: Accessible.Button; Accessible.name: "Accept" }
            }
        }
    }
}
