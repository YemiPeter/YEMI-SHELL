// YEMI-Shell: the workspace message as it was until 2026-12-29: the numbers round the new workspace, the new one lit and named. It was a part of
// NotchEvent.qml: these two pieces, and "deskNow". Kept to look at; it does not run on its own.
/* the width it told the island
    // the workspace numbers grow and shrink as they come: the island is told their final width, or it would go past it and back
    readonly property real preferredCompactWidth: {
        if (desks.count === 0) return Math.ceil(pillRow.implicitWidth + 28);
        let sum = badge.width + pillRow.spacing * desks.count; for (let i = 0; i < desks.count; i++) { const d = desks.itemAt(i); if (d) sum += d.full } return Math.ceil(sum + 28) }
*/
/* the row, beside the round laptop icon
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
*/
import QtQuick
Item {}
