// YEMI-Shell: the resting island's face (owner, 2026-12-26): the time in one of four clocks and the battery on the
// right, bold with the level inside (BoldBattery; smart: it pops up now and then). rosa's IslandPill shows it when nothing else is on the island (patch rosarestface) and
// sizes the island to it.
import QtQuick
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: face
    property string look: "twotone"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property int pct: 0
    property bool charging: false
    property bool hasBattery: false
    property bool showBattery: true
    property bool smart: false            // smart battery: hidden, popping up now and then (notchrest.js peekFor)
    property color accent: "#bcaee0"
    property color well: "#141915"
    property real h: 26
    readonly property bool batteryOn: showBattery && hasBattery && (!smart || peeking || R.stays(pct, charging))
    // smart battery: pop up for a few seconds on a plug change, past each tens mark down, and every 15 minutes
    property bool peeking: false
    property int lastPct: -1
    property bool lastCharging: false
    function peek() { peeking = true; peekEnd.restart() }
    onPctChanged: { if (smart && R.peekFor(lastPct, pct, lastCharging, charging)) peek(); lastPct = pct }
    onChargingChanged: { if (smart && R.peekFor(lastPct, pct, lastCharging, charging)) peek(); lastCharging = charging }
    Component.onCompleted: { lastPct = pct; lastCharging = charging }
    Timer { id: peekEnd; interval: R.PEEK_MS; onTriggered: face.peeking = false }
    Timer { interval: R.PEEK_EVERY_MS; repeat: true; running: face.smart && face.hasBattery && face.showBattery; onTriggered: face.peek() }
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
            visible: face.showTime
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

        // ── the battery: bold, the level inside (BoldBattery) ──
        BoldBattery {
            objectName: "restBattery"
            visible: face.batteryOn
            anchors.verticalCenter: parent.verticalCenter
            pct: face.pct; charging: face.charging
        }
    }
}
