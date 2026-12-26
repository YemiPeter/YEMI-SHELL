// YEMI-Shell: one notification as a lifted card in layout C, "stacks" (owner, 2026-12-25): the app's icon,
// name and age; the X (or "+N" on a folded stack); the title and two lines; a reply box for chat apps, else
// Open and the app's own buttons. `front` false: a plain card peeking behind its stack. `live` false: the
// card only shows (a folded stack: a tap spreads it, see NotifStacks.qml).
import QtQuick
import QtQuick.Controls.Basic
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchnotif.js" as N
import "../../../singletons" as QsSingletons

NW.LiftCard {
    id: card
    property var n: null
    property bool front: true
    property bool live: true
    property int more: 0               // cards behind it on a folded stack
    property double now: Date.now()
    property var received: x => Date.now()
    property color accent: "white"
    property bool preview: true
    property string sent: ""
    property bool replyHeld: false
    readonly property string app: n ? String(n.appName || "Notification") : ""
    readonly property string title: preview && n && n.summary ? N.plain(n.summary) : app
    readonly property string body: preview && n ? N.plain(n.body) : ""
    readonly property bool canReply: live && preview && !SettingsPreferences.locked && !!(n && n.hasInlineReply)
    readonly property var acts: live && preview && n ? N.buttons(n.actions) : []
    width: N.CARD_W * u; height: N.CARD_HC * u
    function send() { var t = field.text.trim(); if (!canReply || !t) return; n.sendInlineReply(t); sent = t; field.text = "" }
    Component.onDestruction: if (replyHeld) ShelfState.interaction(false)

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * card.u; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Dim: T { color: ST.C.textDim }

    Item {
        visible: card.front && !!card.n
        anchors.fill: parent; anchors.margins: 12 * card.u
        Row {
            spacing: 8 * card.u; width: parent.width - 36 * card.u
            NotifAppTile { s: 28; u: card.u; name: card.app; sample: card.n }
            Dim { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 36 * card.u
                  text: card.app + " · " + N.age(card.received(card.n), card.now); font.pixelSize: ST.T.sm * card.u }
        }
        Rectangle {
            visible: card.more > 0
            anchors.right: parent.right
            width: Math.max(30 * card.u, moreText.implicitWidth + 14 * card.u); height: 20 * card.u; radius: height / 2; color: card.accent
            T { id: moreText; anchors.centerIn: parent; text: "+" + card.more; font.pixelSize: ST.T.sm * card.u; font.weight: Font.DemiBold; color: ST.C.ink }
        }
        NW.RaisedKey {
            visible: card.live && card.more === 0
            anchors.right: parent.right; size: 22 * card.u; filled: false; glyph: "\u{f0156}"
            Accessible.name: "Dismiss"; onPressed: NotifService.dismissNotification(card.n)
        }
        Column {
            y: 38 * card.u; width: parent.width; spacing: 3 * card.u
            T { width: parent.width; text: card.title; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * card.u }
            T { width: parent.width; visible: text !== ""; text: card.sent ? "You: " + card.sent : card.body
                color: card.sent ? card.accent : "#c8c8cd"; wrapMode: Text.Wrap; maximumLineCount: 2 }
        }
        // a tap on the words opens the notification (a live card)
        TapHandler { enabled: card.live; onTapped: NotifService.activateNotification(card.n) }
        Rectangle {
            visible: card.canReply && !card.sent
            anchors.bottom: parent.bottom; width: parent.width; height: 30 * card.u; radius: height / 2; color: QsSingletons.IslandTint.well
            TextField {
                id: field
                objectName: "notifCardReply"
                anchors.left: parent.left; anchors.right: sendKey.left; anchors.leftMargin: 12 * card.u; anchors.verticalCenter: parent.verticalCenter
                background: null; color: ST.C.text; font.pixelSize: ST.T.md * card.u
                placeholderText: (card.n && card.n.inlineReplyPlaceholder) || "Reply…"; placeholderTextColor: ST.C.textFaint
                onAccepted: card.send()
                onActiveFocusChanged: if (card.replyHeld !== activeFocus) { card.replyHeld = activeFocus; ShelfState.interaction(activeFocus) }
            }
            NW.RaisedKey { id: sendKey; anchors.right: parent.right; anchors.rightMargin: 2 * card.u; anchors.verticalCenter: parent.verticalCenter
                size: 26 * card.u; accent: card.accent; glyph: "\u{f048a}"; active: field.text.trim().length > 0
                Accessible.name: "Send reply"; onPressed: card.send() }
        }
        // a folded stack shows the reply box quietly, so the top card looks the same before and after
        Rectangle {
            visible: !card.live && card.preview && !!(card.n && card.n.hasInlineReply)
            anchors.bottom: parent.bottom; width: parent.width; height: 30 * card.u; radius: height / 2; color: QsSingletons.IslandTint.well
            Dim { x: 12 * card.u; anchors.verticalCenter: parent.verticalCenter; text: "Reply…" }
        }
        Row {
            visible: !(card.n && card.n.hasInlineReply && card.preview) && !card.sent
            anchors.bottom: parent.bottom; spacing: 8 * card.u
            NotifPill { u: card.u; accent: card.accent; text: "Open"; enabled: card.live; onPressed: NotifService.activateNotification(card.n) }
            Repeater { model: card.acts.slice(0, 2)
                NotifPill { required property var modelData; u: card.u; accent: card.accent; text: modelData.text || "Open"; onPressed: modelData.invoke() } }
        }
    }
}
