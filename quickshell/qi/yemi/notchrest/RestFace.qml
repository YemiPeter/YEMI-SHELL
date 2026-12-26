// YEMI-Shell: the resting island's face (owner, 2026-12-26): the time in one of four clocks and the battery on the
// right (notchrest.js). rosa's IslandPill shows it when nothing else is on the island (patch rosarestface) and
// sizes the island to it.
import QtQuick
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: face
    property string look: "twotone"
    property date now: new Date()
    property int pct: 0
    property bool charging: false
    property bool hasBattery: false
    property bool showBattery: true
    property color accent: "#bcaee0"
    property color well: "#141915"
    property real h: 26
    readonly property bool batteryOn: showBattery && hasBattery
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    // the colon blinks once a second (clock 1)
    property bool tick: true
    Timer { interval: 1000; repeat: true; running: face.visible && face.look === "twotone"; onTriggered: face.tick = !face.tick }

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component Tile: Rectangle { property string d; width: 13; height: 19; radius: 4; color: face.well
        border.width: 1; border.color: "#0affffff"
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: "#30000000" }
        T { anchors.centerIn: parent; text: parent.d; font.pixelSize: 13; font.weight: Font.Bold } }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: face.batteryOn ? 16 : 0

        // ── the clock ──
        Item {
            id: clock
            objectName: "restClock-" + face.look
            anchors.verticalCenter: parent.verticalCenter
            width: (face.look === "twotone" ? twotone : face.look === "day" ? day : face.look === "tiles" ? tiles : light).implicitWidth
            height: face.h
            Row { id: twotone; visible: face.look === "twotone"; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                T { text: face.p.h; font.pixelSize: 16; font.weight: Font.Bold }
                T { objectName: "restColon"; text: ":"; font.pixelSize: 16; font.weight: Font.Bold; color: face.accent; opacity: face.tick ? 1 : 0.25
                    Behavior on opacity { NumberAnimation { duration: 260 } } }
                T { text: face.p.m; font.pixelSize: 16; font.weight: Font.Medium; color: "#a8aaa8" } }
            Column { id: day; visible: face.look === "day"; anchors.verticalCenter: parent.verticalCenter; spacing: -3
                T { text: face.p.h + ":" + face.p.m; font.pixelSize: 13; font.weight: Font.Bold }
                Text { text: R.dayLabel(face.now); color: "#8e908e"; font.family: "Inter Display"; font.pixelSize: 9; font.weight: Font.Medium } }
            Row { id: tiles; visible: face.look === "tiles"; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Repeater { model: R.digits(face.now).slice(0, 2); Tile { required property var modelData; d: modelData } }
                T { text: ":"; color: face.accent; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                Repeater { model: R.digits(face.now).slice(2); Tile { required property var modelData; d: modelData } } }
            Row { id: light; visible: face.look === "light"; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                T { id: lightTime; text: face.p.h12 + ":" + face.p.m; font.pixelSize: 17; font.weight: Font.Light }
                T { text: face.p.ampm; font.pixelSize: 8; font.weight: Font.Bold; color: "#8e908e"; anchors.baseline: lightTime.baseline } }
        }

        // ── the battery ──
        Row {
            objectName: "restBattery"
            visible: face.batteryOn
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Text { objectName: "restPct"; text: face.pct + "%"; color: R.batteryTint(face.pct, face.charging); font.family: "Inter Display"
                   font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
            Item { width: 22; height: 11; anchors.verticalCenter: parent.verticalCenter
                Rectangle { width: 19; height: 11; radius: 3.5; color: "transparent"; border.width: 1.2; border.color: Qt.alpha("#ffffff", 0.55)
                    Rectangle { x: 2; y: 2; height: 7; radius: 2; width: 15 * R.fill(face.pct); color: R.batteryTint(face.pct, face.charging)
                                Behavior on width { NumberAnimation { duration: 400 } } } }
                Rectangle { x: 20; y: 3.5; width: 2; height: 4; radius: 1; color: Qt.alpha("#ffffff", 0.55) }
                Text { visible: face.charging; anchors.centerIn: parent; anchors.horizontalCenterOffset: -1.5; text: "\u{f140b}"; font.family: ST.ICON_FONT
                       font.pixelSize: 10; color: "white"; style: Text.Outline; styleColor: "#1f2621" } }
        }
    }
}
