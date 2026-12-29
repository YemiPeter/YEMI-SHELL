// YEMI-Shell: one arriving notification (the island's pop-up, all three looks; owner, 2026-12-26), straight on the island
// without a tile of its own (owner, 2026-12-29: a quick message, not a card of the dashboard); only the stack still has tiles: the sender's picture or the app's icon, the title, "App · now", the message (a chat's last
// messages), X; at the bottom a reply box for chat apps, else Open and up to two of the app's buttons.
// `more` > 0 shows "+N more" (look A), a tap goes to the next one.
import QtQuick
import Quickshell
import QtQuick.Controls.Basic
import QtQuick.Effects
import Quickshell.Widgets
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchnotif" as NN
import "notifpop.js" as P
import "../notchevents" as NE
import "../../../singletons" as QsSingletons

Item {
    id: card
    objectName: "popCard"
    property real u: 1
    property color accent: "white"
    property string app: ""
    property string summary: ""
    property string body: ""
    property var msgs: []
    property string image: ""
    property string icon: ""
    property int count: 1
    property bool critical: false
    property var live: null
    property bool replying: false
    property int more: 0
    property bool tile: false       // the stack: cards that lie on each other
    property bool front: true       // false: a card peeking behind the stack (no words, no keys)
    signal reply(bool on)
    signal done()
    signal next()

    // a sign-in code: shown big with Copy code (owner, 2026-12-26, "code card"); copied only on the key
    readonly property var code: P.findCode(card.summary, card.body)
    property var run: (cmd) => Quickshell.execDetached(cmd)   // tests swap this
    function copyCode() { if (card.code) card.run(["wl-copy", card.code.copy]); card.seen(); card.done(); }
    // progress apps send (a bar), favourite people (a warm edge, the star), Remind me later
    readonly property real progress: P.progressOf(card.live ? card.live.hints : null)
    readonly property string sender: P.plain(card.summary)
    readonly property bool favourite: NE.EventMemory.isFavourite(card.app, card.summary)
    property bool laterOpen: false
    onSummaryChanged: laterOpen = false
    function later(key) {
        NE.EventMemory.later({ app: card.app, summary: card.summary, body: card.body, image: card.image, icon: card.icon }, P.laterAt(key, Date.now()));
        card.seen();
        card.done();
    }
    readonly property bool canReply: !card.code && !!card.live && card.live.hasInlineReply === true
    readonly property var acts: P.buttons(card.live ? card.live.actions : null)
    readonly property real pad: (tile ? 14 : 5) * u
    implicitHeight: pad * 2 + head.height + 8 * u + (card.code ? codeText.implicitHeight + 4 * u : 0) + (words.text !== "" ? words.implicitHeight + 12 * u : 4 * u) + (card.progress >= 0 ? 14 * u : 0) + 30 * u

    // Something was pressed here: this sender's messages are read, so the bar's bell no longer counts them (qi/services/Waiting.qml).
    // First of all: an action or an answer may close the notification at once. What the island shows can be hidden ("Notification"), so
    // the names are the notification's own.
    function seen() { const n = card.live; Waiting.read(n && n.appName || card.app, n && n.summary || card.summary) }
    function open() {
        card.seen();
        const a = P.opener(card.live ? card.live.actions : null);
        if (a) a.invoke();
        card.done();
    }
    function send() {
        const t = field.text.trim();
        if (t === "" || !card.live) return;
        card.seen();
        card.live.sendInlineReply(t);
        field.text = "";
        card.reply(false);
        card.done();
    }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * card.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    NW.LiftCard { objectName: "popTile"; visible: card.tile; anchors.fill: parent; u: card.u; topColor: card.front ? QsSingletons.IslandTint.cardTop : "#2e2f35"; bottomColor: card.front ? QsSingletons.IslandTint.cardBottom : "#222327" }
    Rectangle { objectName: "popFavEdge"; visible: card.tile && card.favourite && !card.critical && card.front; anchors.fill: parent; radius: ST.R.card * card.u; color: "transparent"; border.width: 2; border.color: card.accent }
    Rectangle { visible: card.tile && card.critical && card.front; anchors.fill: parent; radius: ST.R.card * card.u; color: "transparent"; border.width: 2; border.color: ST.C.bad }

    Item {
        visible: card.front
        anchors.fill: parent; anchors.margins: card.pad
        Item {
            id: head
            width: parent.width; height: 34 * card.u
            Item {
                id: face
                width: 34 * card.u; height: width
                NN.NotifAppTile { visible: card.image === ""; s: 34; u: card.u; name: card.app; iconName: card.icon }
                ClippingRectangle {
                    visible: card.image !== ""; anchors.fill: parent; radius: width / 2; color: QsSingletons.IslandTint.pill
                    Image { anchors.fill: parent; source: card.image; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 96 }
                }
            }
            Column {
                x: face.width + 10 * card.u; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - right.width - 8 * card.u
                T { objectName: "popTitle"; width: parent.width; text: P.plain(card.summary) || card.app; color: card.critical && !card.tile ? ST.C.bad : ST.C.text; font.pixelSize: ST.T.lg * card.u; font.weight: Font.DemiBold }
                T { width: parent.width; text: (card.app || "Notification") + " · now" + (card.count > 1 ? " · " + card.count + " messages" : ""); color: ST.C.textDim; font.pixelSize: ST.T.sm * card.u }
            }
            Row {
                id: right
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6 * card.u
                NN.NotifPill { objectName: "popMore"; visible: card.more > 0; anchors.verticalCenter: parent.verticalCenter; u: card.u; accent: card.accent
                               text: P.moreLabel(card.more + 1); onPressed: card.next() }
                NW.RaisedKey { objectName: "popStar"; anchors.verticalCenter: parent.verticalCenter; size: 24 * card.u; filled: card.favourite; accent: card.accent
                               glyph: card.favourite ? "\u{f04ce}" : "\u{f04d2}"; visible: card.sender !== ""
                               Accessible.name: card.favourite ? "Remove from favourite people" : "Add to favourite people"
                               onPressed: NE.EventMemory.toggleFavourite(card.sender) }
                NW.RaisedKey { objectName: "popLater"; anchors.verticalCenter: parent.verticalCenter; size: 24 * card.u; filled: card.laterOpen; accent: card.accent
                               glyph: "\u{f0150}"; Accessible.name: "Remind me later"; onPressed: card.laterOpen = !card.laterOpen }
                NW.RaisedKey { objectName: "popClose"; anchors.verticalCenter: parent.verticalCenter; size: 24 * card.u; filled: false; glyph: "\u{f0156}"
                               Accessible.name: "Dismiss"; onPressed: { card.seen(); card.done() } }
            }
        }
        T {
            id: codeText
            objectName: "popCode"
            visible: !!card.code
            y: head.height + 6 * card.u; width: parent.width
            text: card.code ? card.code.show : ""
            font.pixelSize: ST.T.d2 * card.u; font.weight: Font.DemiBold; font.letterSpacing: 4 * card.u; font.features: { "tnum": 1 }
        }
        T {
            id: words
            objectName: "popWords"
            y: head.height + 8 * card.u + (card.code ? codeText.implicitHeight + 4 * card.u : 0); width: parent.width
            maximumLineCount: card.code ? 1 : 3
            visible: text !== ""
            text: P.message(card.msgs, card.body)
            color: card.code ? ST.C.textDim : "#c8c8cd"; wrapMode: Text.Wrap; lineHeight: 1.15
            TapHandler { onTapped: card.open() }
        }
        // a chat app: the reply box, its send key and Open
        Row {
            visible: card.canReply && !card.laterOpen
            anchors.bottom: parent.bottom; width: parent.width; spacing: 8 * card.u
            Rectangle {
                width: parent.width - openKey.width - 8 * card.u; height: 30 * card.u; radius: height / 2; color: QsSingletons.IslandTint.well
                border.width: field.activeFocus ? 1 : 0; border.color: card.accent
                TextField {
                    id: field
                    objectName: "popReply"
                    anchors.left: parent.left; anchors.right: sendKey.left; anchors.leftMargin: 12 * card.u; anchors.verticalCenter: parent.verticalCenter
                    background: null; color: ST.C.text; font.pixelSize: ST.T.md * card.u
                    placeholderText: (card.live && card.live.inlineReplyPlaceholder) || "Reply…"; placeholderTextColor: ST.C.textFaint
                    onAccepted: card.send()
                    onPressed: if (!card.replying) { card.reply(true); Qt.callLater(field.forceActiveFocus) }
                    Keys.onEscapePressed: { field.focus = false; card.reply(false) }
                }
                NW.RaisedKey { id: sendKey; anchors.right: parent.right; anchors.rightMargin: 2 * card.u; anchors.verticalCenter: parent.verticalCenter
                    size: 26 * card.u; accent: card.accent; glyph: "\u{f048a}"; active: field.text.trim().length > 0
                    Accessible.name: "Send reply"; onPressed: card.send() }
            }
            NN.NotifPill { id: openKey; anchors.verticalCenter: parent.verticalCenter; u: card.u; accent: card.accent; text: "Open"; onPressed: card.open() }
        }
        // a progress bar for apps that send one
        Rectangle {
            objectName: "popProgress"
            visible: card.progress >= 0
            y: words.y + words.implicitHeight + 6 * card.u; width: parent.width; height: 5 * card.u; radius: height / 2; color: QsSingletons.IslandTint.track
            Rectangle { width: parent.width * Math.max(0, card.progress); height: parent.height; radius: parent.radius; color: card.accent
                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } } }
        }
        // Remind me later: when it should come back
        Row {
            objectName: "popLaterRow"
            visible: card.laterOpen
            anchors.bottom: parent.bottom; spacing: 8 * card.u
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Bring it back in"; color: ST.C.textDim; font.pixelSize: ST.T.md * card.u }
            Repeater { model: P.LATER
                NN.NotifPill { required property var modelData; objectName: "popLater-" + modelData.key; u: card.u; accent: card.accent
                               text: modelData.text; onPressed: card.later(modelData.key) } }
        }
        // a code: Copy code (lit) and Open
        Row {
            visible: !!card.code && !card.laterOpen
            anchors.bottom: parent.bottom; spacing: 8 * card.u
            NN.NotifPill { objectName: "popCopyCode"; u: card.u; accent: card.accent; lit: true; text: "Copy code"; onPressed: card.copyCode() }
            NN.NotifPill { u: card.u; accent: card.accent; text: "Open"; onPressed: card.open() }
        }
        // any other app: Open (lit) and its own buttons
        Row {
            visible: !card.canReply && !card.code && !card.laterOpen
            anchors.bottom: parent.bottom; spacing: 8 * card.u
            NN.NotifPill { objectName: "popOpen"; u: card.u; accent: card.accent; lit: true; text: "Open"; onPressed: card.open() }
            Repeater { model: card.acts
                NN.NotifPill { required property var modelData; u: card.u; accent: card.accent; text: modelData.text; onPressed: { card.seen(); modelData.invoke(); card.done() } } }
        }
    }
}
