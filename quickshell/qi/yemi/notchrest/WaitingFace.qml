// YEMI-Shell: notifications waiting, on the resting island (owner, 2026-12-27: "1, 3, and 6"; notchrest.js WAITINGS): apps
// (default: the icons of the apps that sent something, overlapping, the clock and a red count), message (the newest one in
// words, "+4" for the rest) or clear (how many wait and a Clear key). The window asks hitsClear() on a press, so clearing
// never opens the island. An app without an icon gets its two letters on a colour of its own, as on the Notifications page.
import QtQuick
import "../islandstyle.js" as ST
import "../notchnotif/notchnotif.js" as NN
import "notchrest.js" as R

Item {
    id: wf
    property string look: "apps"
    property var items: []
    property var kept: []                    // the last ones, so the words stay while the face fades out
    onItemsChanged: if (items.length) kept = items
    Component.onCompleted: if (items.length) kept = items
    property color accent: "#bcaee0"
    property color base: "#1d1e24"           // the island's own colour, for the gap between two icons
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normWaiting(look)
    readonly property int count: kept.length
    readonly property var newest: count ? kept[0] : ({ app: "", who: "", what: "", icon: "" })
    readonly property var apps: R.waitingApps(kept)
    readonly property var p: R.parts(now)
    onCountChanged: if (visible && face === "apps") bump.restart()
    function hitsClear(pt) {
        if (!wf.visible || wf.face !== "clear") return false;
        var q = clearKey.mapFromItem(null, pt.x, pt.y);
        return q.x >= -4 && q.y >= -8 && q.x <= clearKey.width + 4 && q.y <= clearKey.height + 8;
    }
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * wf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; textFormat: Text.PlainText }
    component App: Rectangle { id: ap
        property var item: null
        property real s: 24
        readonly property var tint: NN.tint(item ? item.app : "")
        readonly property bool drawn: pic.status === Image.Ready
        width: s * wf.k; height: width; radius: width * 0.28; color: "transparent"
        Rectangle { anchors.fill: parent; radius: parent.radius; visible: !ap.drawn
            gradient: Gradient { GradientStop { position: 0; color: ap.tint[0] } GradientStop { position: 1; color: ap.tint[1] } } }
        Text { objectName: "waitingLetters"; anchors.centerIn: parent; visible: !ap.drawn; color: "white"; textFormat: Text.PlainText
            readonly property string glyph: ap.item && ap.item.glyph || ""
            text: glyph || NN.initials(ap.item ? ap.item.app : ""); font.family: glyph ? ST.ICON_FONT : "Inter Display"; font.weight: glyph ? Font.Normal : Font.Bold; font.pixelSize: ap.width * (glyph ? 0.62 : 0.42) }
        Image { id: pic; anchors.fill: parent; source: ap.item ? ap.item.icon || "" : ""; sourceSize: Qt.size(96, 96); fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true; asynchronous: true } }

    Row {
        id: row
        objectName: "waitingFace-" + wf.face
        anchors.centerIn: parent
        height: parent.height
        spacing: 10 * wf.k

        // apps: the icons, the clock, the count
        Item { objectName: "waitingApps"; visible: wf.face === "apps"; width: (24 + Math.max(0, wf.apps.length - 1) * 15) * wf.k; height: 24 * wf.k; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: wf.apps
                Rectangle { required property var modelData; required property int index; x: (index * 15 - 2) * wf.k; y: -2 * wf.k; z: 9 - index
                    width: 28 * wf.k; height: width; radius: 9 * wf.k; color: wf.base
                    App { anchors.centerIn: parent; item: parent.modelData } } } }
        Row { visible: wf.showTime && wf.face === "apps"; spacing: 1; anchors.verticalCenter: parent.verticalCenter
            T { text: wf.p.h; font.pixelSize: 17 * wf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * wf.k; font.weight: Font.Bold; color: wf.accent }
            T { text: wf.p.m; font.pixelSize: 17 * wf.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        Rectangle { id: badge; visible: wf.face === "apps"; anchors.verticalCenter: parent.verticalCenter; height: 18 * wf.k; radius: height / 2; width: Math.max(height, bt.implicitWidth + 10 * wf.k); color: "#fa5252"
            T { id: bt; objectName: "waitingCount"; anchors.centerIn: parent; text: R.waitingCount(wf.count); color: "white"; font.pixelSize: 11 * wf.k; font.weight: Font.Bold }
            SequentialAnimation { id: bump      // one more came in
                NumberAnimation { target: badge; property: "scale"; to: 1.3; duration: 120; easing.type: Easing.OutCubic }
                NumberAnimation { target: badge; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack } } }

        // message: the newest one in words
        App { visible: wf.face !== "apps"; item: wf.newest; s: wf.face === "clear" ? 22 : 26; anchors.verticalCenter: parent.verticalCenter }
        Column { visible: wf.face === "message"; anchors.verticalCenter: parent.verticalCenter; spacing: -1 * wf.k
            T { objectName: "waitingWho"; text: wf.newest.who; font.pixelSize: 13 * wf.k; font.weight: Font.Bold; elide: Text.ElideRight; width: Math.min(implicitWidth, 160 * wf.k) }
            T { objectName: "waitingWhat"; text: wf.newest.what; font.pixelSize: 11 * wf.k; color: "#a9b2ae"; elide: Text.ElideRight; width: Math.min(implicitWidth, 160 * wf.k) } }
        T { objectName: "waitingMore"; visible: wf.face === "message" && wf.count > 1; text: wf.count > 100 ? "99+" : "+" + (wf.count - 1); font.pixelSize: 13 * wf.k; color: "#74c0fc"; anchors.verticalCenter: parent.verticalCenter }

        // clear: how many, and the key
        T { objectName: "waitingText"; visible: wf.face === "clear"; text: R.waitingCount(wf.count) + " waiting"; anchors.verticalCenter: parent.verticalCenter }
        Rectangle { id: clearKey; objectName: "waitingClear"; visible: wf.face === "clear"; anchors.verticalCenter: parent.verticalCenter; height: 26 * wf.k; radius: height / 2; width: ct.implicitWidth + 24 * wf.k
            gradient: Gradient { GradientStop { position: 0; color: ch.hovered ? "#5a5e6e" : "#4a4d5a" } GradientStop { position: 1; color: ch.hovered ? "#434654" : "#33353f" } }
            HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
            T { id: ct; anchors.centerIn: parent; text: "Clear"; font.pixelSize: 13 * wf.k; font.weight: Font.Bold } }
    }
}
