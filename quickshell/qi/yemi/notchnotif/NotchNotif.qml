// YEMI-Shell: the island's Notifications page, layout B (owner, 2026-12-25), in place of rosa's list (page 4):
// your apps down the left (newest first, each with its count; the chosen one lit in the accent), Do not
// disturb and Clear all under them; the chosen app's notifications on a big lifted card on the right. The
// newest is open (its message, picture, reply box and buttons); tap another to open it; swipe a row or tap
// its X to dismiss. Reads rosa's NotifService (the shell's one notification server feeds it). Layout C
// (app stacks) comes later, chosen by Flags.islandNotifLook. Logic in notchnotif.js.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchnotif.js" as N

Item {
    id: root
    objectName: "notchNotif"
    property real u: 1
    readonly property var wantSize: N.size(u)
    readonly property color accent: QsSingletons.Theme.vermLit
    // rosa's groups (tests hand in their own)
    property var appGroups: NotifService.appGroupsList
    property var systemGroups: NotifService.systemGroupsList
    property var received: n => NotifService.receivedTime(n)
    readonly property var list: N.apps(appGroups, systemGroups, received)
    property string chosen: ""
    readonly property string app: N.pick(list, chosen)
    readonly property var items: N.itemsOf(list, app)
    property int openIndex: 0
    onAppChanged: openIndex = 0
    readonly property bool preview: SettingsPreferences.canPreview()
    property double now: Date.now()
    Timer { interval: 15000; repeat: true; running: root.visible && root.list.length > 0; onTriggered: root.now = Date.now() }
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * root.u; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Dim: T { color: ST.C.textDim }
    component Pill: Rectangle {
        id: pill
        property string text: ""
        property bool lit: false
        signal pressed()
        implicitWidth: lbl.implicitWidth + 22 * root.u; height: 26 * root.u; radius: height / 2
        color: lit ? root.accent : (ph.hovered ? ST.C.pillHover : ST.C.pill)
        RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        T { id: lbl; anchors.centerIn: parent; text: pill.text; font.weight: Font.DemiBold; color: pill.lit ? ST.C.ink : ST.C.text }
        HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: pill.pressed() }
        Accessible.role: Accessible.Button; Accessible.name: text
    }
    // an app's icon on a rounded tile, or its letters on its colour
    component AppTile: Item {
        id: tile
        property string name: ""
        property var sample: null
        property real s: 30
        width: s * root.u; height: width
        readonly property var tint: N.tint(name)
        RectangularShadow { anchors.fill: parent; radius: width * 0.27; offset.y: 2; blur: 6; color: ST.C.shadowSoft }
        Rectangle { anchors.fill: parent; radius: width * 0.27; border.width: 1; border.color: "#33ffffff"
            gradient: Gradient { GradientStop { position: 0; color: tile.tint[0] } GradientStop { position: 1; color: tile.tint[1] } } }
        T { anchors.centerIn: parent; visible: !icon.resolvedSource; text: N.initials(tile.name); color: "white"; font.weight: Font.DemiBold; font.pixelSize: tile.width * 0.38 }
        NotifIcon { id: icon; anchors.fill: parent; anchors.margins: tile.width * 0.12; size: tile.width * 0.76
            icon: tile.sample ? LayeredIcons.notificationIcon(tile.sample) : ""; appName: tile.name; visible: !!resolvedSource }
    }

    // ── the apps ──────────────────────────────────────────────────
    ListView {
        id: appsView
        objectName: "notifApps"
        width: N.SIDE_W * root.u; height: (N.CARD_H - N.PILLS_H - N.GAP) * root.u
        spacing: N.APP_GAP * root.u
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.list
        topMargin: 6 * root.u; bottomMargin: 6 * root.u   // room for the lifted rows' shadows
        delegate: NW.LiftCard {
            required property var modelData
            readonly property bool here: modelData.app === root.app
            objectName: "notifApp-" + modelData.app
            u: root.u
            x: 0; width: appsView.width; height: N.APP_ROW * root.u
            AppTile { x: 6 * root.u; anchors.verticalCenter: parent.verticalCenter; name: modelData.app; sample: modelData.items[0] }
            T { x: 46 * root.u; width: parent.width - 86 * root.u; anchors.verticalCenter: parent.verticalCenter
                text: modelData.app; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * root.u }
            Rectangle { anchors.right: parent.right; anchors.rightMargin: 8 * root.u; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(22 * root.u, cnt.implicitWidth + 12 * root.u); height: 18 * root.u; radius: height / 2
                color: here ? root.accent : ST.C.pill
                T { id: cnt; anchors.centerIn: parent; text: modelData.count; font.pixelSize: ST.T.sm * root.u; font.weight: Font.DemiBold; color: here ? ST.C.ink : ST.C.text } }
            Rectangle { visible: here; anchors.fill: parent; radius: ST.R.card * root.u; color: "transparent"; border.width: 2; border.color: root.accent }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.chosen = modelData.app }
        }
    }
    Row {
        y: (N.CARD_H - N.PILLS_H) * root.u + 1
        spacing: 8 * root.u
        Pill { objectName: "notifDnd"; text: "Do not disturb"; lit: NotifService.dndEnabled; onPressed: NotifService.dndEnabled = !NotifService.dndEnabled }
        Pill { objectName: "notifClearAll"; text: "Clear all"; visible: root.list.length > 0; onPressed: NotifService.dismissAll() }
    }

    // ── the chosen app ────────────────────────────────────────────
    NW.LiftCard {
        id: main
        objectName: "notifMain"
        u: root.u
        x: (N.SIDE_W + N.GAP) * root.u
        width: N.MAIN_W * root.u; height: N.CARD_H * root.u

        // nothing to show
        Column {
            anchors.centerIn: parent; spacing: 6 * root.u
            visible: root.list.length === 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f009a}"; font.family: ST.ICON_FONT; font.pixelSize: 30 * root.u; color: ST.C.textFaint }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: "No notifications"; font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
            Dim { anchors.horizontalCenter: parent.horizontalCenter; text: NotifService.dndEnabled ? "Do not disturb is on" : "You're all caught up" }
        }

        Item {
            visible: root.list.length > 0
            anchors.fill: parent; anchors.margins: 14 * root.u
            Row {
                id: head
                spacing: 8 * root.u
                AppTile { s: 26; name: root.app; sample: root.items[0] || null }
                T { objectName: "notifMainTitle"; anchors.verticalCenter: parent.verticalCenter; text: root.app; font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
            }
            Row {
                anchors.right: parent.right; spacing: 8 * root.u
                Pill { text: "Open app"; onPressed: if (root.items.length) NotifService.openNotificationApp(root.items[0]) }
                Pill { objectName: "notifClearApp"; text: "Clear"; onPressed: NotifService.dismissGroup(root.items) }
            }
            ListView {
                id: rows
                objectName: "notifRows"
                y: 38 * root.u; width: parent.width; height: parent.height - y
                spacing: 8 * root.u
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.items
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool open: index === root.openIndex
                    readonly property string title: root.preview && modelData.summary ? N.plain(modelData.summary) : (modelData.appName || "Notification")
                    readonly property string body: root.preview ? N.plain(modelData.body) : ""
                    readonly property bool canReply: open && root.preview && !SettingsPreferences.locked && !!modelData.hasInlineReply
                    readonly property var acts: open && root.preview ? N.buttons(modelData.actions) : []
                    property string sent: ""
                    property bool replyHeld: false
                    objectName: "notifRow-" + index
                    width: rows.width
                    height: col.implicitHeight + 16 * root.u
                    radius: ST.R.well * root.u
                    color: ST.C.well
                    x: swipe.active ? swipe.activeTranslation.x : 0
                    Behavior on x { enabled: !swipe.active; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    function send() { var t = field.text.trim(); if (!canReply || !t) return; modelData.sendInlineReply(t); sent = t; field.text = "" }
                    Component.onDestruction: if (replyHeld) ShelfState.interaction(false)
                    DragHandler {
                        id: swipe
                        target: null; yAxis.enabled: false
                        property real distance: 0
                        onActiveTranslationChanged: if (active) distance = activeTranslation.x
                        onActiveChanged: { if (active) distance = 0; else if (N.swipeDismiss(distance, row.width)) NotifService.dismissNotification(row.modelData) }
                    }
                    TapHandler { onTapped: root.openIndex = row.index }
                    Column {
                        id: col
                        x: 12 * root.u; y: 8 * root.u; width: parent.width - 24 * root.u
                        spacing: 4 * root.u
                        Item {
                            width: parent.width; height: Math.max(ttl.height, 22 * root.u)
                            Row { id: ttl; width: parent.width - 30 * root.u; spacing: 6 * root.u; anchors.verticalCenter: parent.verticalCenter
                                T { width: Math.min(implicitWidth, parent.width - ageText.width - 6 * root.u); text: row.title; font.weight: Font.DemiBold }
                                Dim { id: ageText; text: N.age(root.received(row.modelData), root.now); font.pixelSize: ST.T.sm * root.u } }
                            NW.RaisedKey { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 22 * root.u; filled: false; glyph: "\u{f0156}"
                                Accessible.name: "Dismiss"; onPressed: NotifService.dismissNotification(row.modelData) }
                        }
                        T {
                            width: parent.width; visible: text !== ""
                            text: row.sent ? "You: " + row.sent : row.body
                            color: row.sent ? root.accent : "#c8c8cd"
                            wrapMode: Text.Wrap; maximumLineCount: row.open ? 4 : 1
                        }
                        Image {
                            visible: row.open && root.preview && !row.sent && !!row.modelData.image
                            width: parent.width; height: visible ? 96 * root.u : 0
                            source: visible ? row.modelData.image : ""
                            fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft
                            sourceSize: Qt.size(width * 2, height * 2); asynchronous: true
                        }
                        Rectangle {
                            visible: row.canReply && !row.sent
                            width: parent.width; height: visible ? 30 * root.u : 0; radius: height / 2; color: ST.C.island
                            TextField {
                                id: field
                                objectName: "notifReply"
                                anchors.left: parent.left; anchors.right: sendKey.left; anchors.leftMargin: 12 * root.u; anchors.verticalCenter: parent.verticalCenter
                                background: null; color: ST.C.text; font.pixelSize: ST.T.md * root.u
                                placeholderText: row.modelData.inlineReplyPlaceholder || "Reply…"; placeholderTextColor: ST.C.textFaint
                                onAccepted: row.send()
                                onActiveFocusChanged: if (row.replyHeld !== activeFocus) { row.replyHeld = activeFocus; ShelfState.interaction(activeFocus) }
                            }
                            NW.RaisedKey { id: sendKey; anchors.right: parent.right; anchors.rightMargin: 2 * root.u; anchors.verticalCenter: parent.verticalCenter
                                size: 26 * root.u; accent: root.accent; glyph: "\u{f048a}"; active: field.text.trim().length > 0
                                Accessible.name: "Send reply"; onPressed: row.send() }
                        }
                        Flow {
                            visible: row.open && !row.sent
                            width: parent.width; spacing: 8 * root.u
                            Pill { text: "Open"; onPressed: NotifService.activateNotification(row.modelData) }
                            Repeater { model: row.acts
                                Pill { required property var modelData; text: modelData.text || "Open"; onPressed: modelData.invoke() } }
                        }
                    }
                }
            }
        }
    }
}
