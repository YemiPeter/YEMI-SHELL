// YEMI-Shell: a screen recording running, on the resting island (owner, 2026-12-26; notchrest.js RECORDS): the time and a
// Stop key (default), a pulsing red dot, the clock with a red chip, or an old camcorder's REC and counter. rosa's
// IslandPill shows it in place of its small icon. The window asks hitsStop() on a press, so Stop never opens the card.
import QtQuick
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: rf
    property string look: "stop"
    property int secs: 0
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    property bool beside: false     // music is playing too: only the time and a red dot (owner, 2026-12-27)
    readonly property string face: beside ? "beside" : R.normRecord(look)
    readonly property color red: "#ff5c5c"
    readonly property var p: R.parts(now)
    // a slow blink, two steps a second at most: nothing here redraws the island every frame
    property bool lit: true
    Timer { interval: 700; repeat: true; running: rf.visible; onTriggered: rf.lit = !rf.lit }
    function hitsStop(pt) {
        if (!rf.visible || rf.face !== "stop") return false;
        var q = stopKey.mapFromItem(null, pt.x, pt.y);
        return q.x >= -4 && q.y >= -8 && q.x <= stopKey.width + 4 && q.y <= stopKey.height + 8;
    }
    implicitWidth: row.implicitWidth + (face === "camcorder" ? 44 * k : 0)
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * rf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component G: Text { font.family: ST.ICON_FONT }
    component Dot: Rectangle { property real s: 10; width: s * rf.k; height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter
        opacity: rf.lit ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: 260 } } }

    Row {
        id: row
        objectName: "recordFace-" + rf.face
        anchors.centerIn: parent
        height: parent.height
        spacing: 9 * rf.k

        Row { visible: rf.showTime && (rf.face === "chip" || rf.face === "beside"); spacing: 1; anchors.verticalCenter: parent.verticalCenter
            T { text: rf.p.h; font.pixelSize: 17 * rf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * rf.k; font.weight: Font.Bold; color: rf.accent }
            T { text: rf.p.m; font.pixelSize: 17 * rf.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        Rectangle { objectName: "recordChip"; visible: rf.face === "chip"; anchors.verticalCenter: parent.verticalCenter
            height: 24 * rf.k; radius: height / 2; width: chipRow.implicitWidth + 18 * rf.k; color: "#e03131"
            Row { id: chipRow; anchors.centerIn: parent; height: parent.height; spacing: 6 * rf.k
                Dot { s: 8; color: "white" }
                T { objectName: "recordChipTime"; text: R.recTime(rf.secs); font.pixelSize: 13 * rf.k; font.weight: Font.Bold; color: "white"; anchors.verticalCenter: parent.verticalCenter } } }

        Dot { objectName: "recordBeside"; visible: rf.face === "beside"; s: 8; color: rf.red }
        Dot { objectName: "recordDot"; visible: rf.face === "dot"; s: 12; color: rf.red
            Rectangle { anchors.centerIn: parent; width: 20 * rf.k; height: width; radius: width / 2; color: Qt.alpha(rf.red, 0.25) } }
        T { objectName: "recordTime"; visible: rf.face === "dot" || rf.face === "stop"; anchors.verticalCenter: parent.verticalCenter
            text: R.recTime(rf.secs); font.pixelSize: 18 * rf.k; font.weight: Font.Bold; color: rf.face === "stop" ? rf.red : "#f0f0f2" }
        T { visible: rf.face === "dot"; text: "recording"; color: "#a9b2ae"; font.pixelSize: 12 * rf.k; anchors.verticalCenter: parent.verticalCenter }
        Rectangle { id: stopKey; objectName: "recordStop"; visible: rf.face === "stop"; anchors.verticalCenter: parent.verticalCenter
            height: 26 * rf.k; radius: height / 2; width: stopRow.implicitWidth + 24 * rf.k; color: sh.hovered ? "#ff6b6b" : "#e03131"
            Behavior on color { ColorAnimation { duration: 140 } }
            HoverHandler { id: sh; cursorShape: Qt.PointingHandCursor }
            Row { id: stopRow; anchors.centerIn: parent; spacing: 6 * rf.k
                Rectangle { width: 9 * rf.k; height: width; radius: 2; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                T { text: "Stop"; font.pixelSize: 13 * rf.k; font.weight: Font.Bold; color: "white" } } }

        G { visible: rf.face === "camcorder"; text: "\u{f0567}"; font.pixelSize: 18 * rf.k; color: rf.red; anchors.verticalCenter: parent.verticalCenter }
        T { objectName: "recordRec"; visible: rf.face === "camcorder"; text: "REC"; font.pixelSize: 13 * rf.k; font.weight: Font.Black; font.letterSpacing: 1.5; color: rf.red; anchors.verticalCenter: parent.verticalCenter
            opacity: rf.lit ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: 260 } } }
        T { objectName: "recordTape"; visible: rf.face === "camcorder"; text: R.tape(rf.secs); font.family: "JetBrains Mono"; font.pixelSize: 15 * rf.k; anchors.verticalCenter: parent.verticalCenter }
    }
    // the viewfinder's corners
    Repeater { model: rf.face === "camcorder" ? 4 : 0
        Item { id: cn; required property int index
            readonly property bool r: index % 2 === 1
            readonly property bool b: index > 1
            width: 10 * rf.k; height: 8 * rf.k; x: r ? rf.width - width : 0; y: b ? rf.h - height - 8 * rf.k : 8 * rf.k
            Rectangle { width: parent.width; height: 1.6; y: cn.b ? parent.height - height : 0; color: "#8f93a0" }
            Rectangle { width: 1.6; height: parent.height; x: cn.r ? parent.width - width : 0; color: "#8f93a0" } } }
}
