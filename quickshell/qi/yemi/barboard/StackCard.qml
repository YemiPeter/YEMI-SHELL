// YEMI-Shell: one notification on the board (docs/BAR.md, step 6). In a folded stack only the front card says something, and a press
// spreads the stack; two look out below it. In a spread one: Open, a reply for a chat or two of its own buttons, and an x. `place`
// is where it stands (barboard.js arrange()); without a card it is gone and slides out, still saying what it said.
import QtQuick
import QtQuick.Effects
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "../barpanel/motion.js" as M
import "../notchnotif" as Notif
import "barboard.js" as B

Item {
    id: c
    property var board                        // Stacks
    property var model
    property var card: null
    property var place: null
    property bool moving: true
    property bool glides: true
    readonly property var lk: QsSingletons.Look
    // the last it was, for the time it leaves; and its picture, for the notification itself is gone by then
    property var was: null
    property var stood: ({ y: 0, h: B.FOLD, k: 0, live: false, count: 1 })
    property string picture: ""
    onCardChanged: take()
    onPlaceChanged: if (place) stood = place
    Component.onCompleted: { if (place) stood = place; if (speaks) wordy = true; take(); ready = true; if (glides) come.start(); else here = 1 }
    function take() { if (card) { was = { key: card.key, app: card.app, title: card.title, body: card.body, chat: card.chat, hint: card.hint, at: card.at, acts: card.acts.map(a => String(a.text || "Open")) }; picture = model.picture(card) } }
    readonly property bool on: !!card
    readonly property bool live: stood.live
    readonly property bool front: stood.k === 0
    property bool wordy: false                // it said something once: that stays built
    readonly property bool speaks: front || live
    onSpeaksChanged: if (speaks) wordy = true
    readonly property bool typing: on && live && !!was && board.typing === was.key
    readonly property string note: on ? model.noteOf(card) : said      // gone, it still says what it said
    property string said: ""
    onNoteChanged: if (on) said = note
    property bool ready: false
    property real here: 0                     // it comes in from above
    NumberAnimation { id: come; target: c; property: "here"; from: 0; to: 1; duration: 340; easing.type: Easing.OutCubic }
    property real out: on ? 0 : 1             // and goes to the side
    Behavior on out { enabled: c.glides; NumberAnimation { duration: 260; easing.type: Easing.InOutQuad } }
    onGlidesChanged: if (!glides) { come.stop(); here = 1 }

    width: B.INNER; height: stood.h; y: stood.y; z: 40 - Math.min(39, stood.k)
    opacity: (stood.k > B.BEHIND ? 0 : 1) * here * (1 - out)
    visible: opacity > 0
    enabled: on
    readonly property bool runs: ready && glides
    Behavior on y { enabled: c.runs; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    Behavior on height { enabled: c.runs; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    Behavior on opacity { enabled: c.runs && c.on && !come.running; NumberAnimation { duration: 240 } }
    property real thin: live ? 1 : 1 - Math.min(B.BEHIND, stood.k) * 0.06
    Behavior on thin { enabled: c.runs; NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
    transform: [Scale { origin.x: c.width / 2; origin.y: c.height; xScale: c.thin }, Translate { x: 90 * c.out; y: -26 * (1 - c.here) }]

    RectangularShadow { anchors.fill: parent; radius: 20; offset.y: 3; blur: 6; color: c.lk.shadowSoft; visible: !c.live && c.stood.count > 1 && c.stood.k < B.BEHIND }
    Panel.Plate { anchors.fill: parent; on: c.front && !c.live && spreads.containsMouse }
    Rectangle { anchors.fill: parent; radius: 20; visible: !c.speaks; color: c.stood.k > 1 ? c.lk.pill : c.lk.pillHover }       // one that looks out: only its edge is seen, so it is lighter

    Loader {
        active: c.wordy
        anchors.fill: parent
        visible: c.speaks
        sourceComponent: Item {
            y: c.live || !c.was || c.was.body !== "" || c.note !== "" ? 0 : 7      // no words: in the middle
            Notif.NotifAppTile { x: 12; y: 12; s: 36; name: c.was ? c.was.app : ""; iconName: c.picture }
            Item {
                x: 59; y: 11; width: parent.width - 71
                Panel.Word { id: from; objectName: "cardFrom"; width: Math.min(implicitWidth, parent.width - 34 - age.width); text: c.was ? c.was.app : ""; size: 12; strong: false }
                Panel.Word { id: age; objectName: "cardAge"; x: from.width; text: c.was ? " · " + c.model.age(c.was) : ""; size: 12; strong: false }
                Panel.Word { objectName: "cardTitle"; y: 17; width: parent.width; text: c.was ? c.was.title.replace(/\s+/g, " ") : ""; size: 14 }
                Panel.Word { objectName: "cardBody"; y: 36; width: parent.width; text: c.note !== "" ? c.note : c.was ? c.live ? c.was.body : c.was.body.replace(/\s+/g, " ") : ""; size: 13; strong: false
                             color: c.note !== "" ? c.lk.accentPale : c.lk.textSoft; wrapMode: Text.Wrap; maximumLineCount: c.live ? 2 : 1 }
            }
            Rectangle {
                visible: !c.live && c.stood.count > 1
                anchors.right: parent.right; anchors.rightMargin: 12; y: 11; width: Math.max(22, many.implicitWidth + 14); height: 20; radius: 10; color: c.lk.accent
                Panel.Word { id: many; objectName: "cardCount"; anchors.centerIn: parent; text: c.stood.count; size: 12; color: c.lk.accentInk }
            }
        }
    }
    MouseArea {
        id: spreads
        anchors.fill: parent; enabled: c.front && !c.live && c.on; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: enabled
        Accessible.role: Accessible.Button; Accessible.name: c.was ? B.cardWords(c.was, c.stood.count) : ""; Accessible.ignored: !enabled
        Accessible.onPressAction: go(); Keys.onSpacePressed: go(); Keys.onReturnPressed: go(); onClicked: go()
        function go() { c.board.open(c.was.app) }
        Rectangle { anchors.fill: parent; radius: 20; visible: parent.activeFocus; color: "transparent"; border.width: 2; border.color: c.lk.text }
    }
    Loader {
        active: c.live
        anchors.fill: parent
        sourceComponent: Item {
            Key { objectName: "cardClose"; anchors.right: parent.right; anchors.rightMargin: 9; y: 8; tall: 26; icon: "cross"; label: "Dismiss"; moving: c.moving; onTapped: c.model.dismiss(c.was.key) }
            Row {
                x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; spacing: 8
                Rectangle {
                    id: field
                    objectName: "cardField"
                    visible: !!c.was && c.was.chat && !c.note
                    width: B.INNER - 24 - 8 - openKey.width; height: 32; radius: 16; color: c.lk.groove
                    border.width: c.typing ? 1.5 : 0; border.color: c.lk.accent
                    TextInput {
                        id: reply
                        objectName: "cardReply"
                        x: 13; width: parent.width - 49; anchors.verticalCenter: parent.verticalCenter; clip: true
                        color: c.lk.text; font.family: c.lk.font; font.pixelSize: 13; selectByMouse: true; selectionColor: c.lk.accent; selectedTextColor: c.lk.accentInk
                        Accessible.name: "Reply to " + (c.was ? c.was.title : "")
                        text: c.was ? c.model.drafts[c.was.key] || "" : ""
                        onTextEdited: c.model.drafts[c.was.key] = text
                        onAccepted: field.send()
                        onActiveFocusChanged: if (activeFocus) c.board.typing = c.was.key
                        Keys.onEscapePressed: c.board.typing = ""
                        readonly property bool on: c.typing
                        onOnChanged: if (on) forceActiveFocus(); else focus = false
                        Panel.Word { anchors.verticalCenter: parent.verticalCenter; visible: reply.text === ""; width: reply.width; text: c.was ? c.was.hint : ""; size: 13; strong: false; color: c.lk.textDim }
                    }
                    MouseArea { anchors.fill: parent; anchors.rightMargin: 34; enabled: !c.typing; cursorShape: Qt.IBeamCursor; onClicked: c.board.typing = c.was.key }
                    Key { objectName: "cardSend"; anchors.right: parent.right; anchors.rightMargin: 2; anchors.verticalCenter: parent.verticalCenter; tall: 28; icon: "send"; label: "Send"; strong: reply.text.trim() !== ""; moving: c.moving; onTapped: field.send() }
                    function send() { if (c.model.reply(c.was.key, reply.text)) c.board.typing = "" }
                }
                Key { id: openKey; objectName: "cardOpen"; tall: 32; name: "Open"; moving: c.moving; onTapped: { c.board.typing = ""; c.model.openIt(c.was.key) } }
                Repeater { model: c.was ? c.was.acts : []
                    Key { required property string modelData; required property int index; objectName: "cardAct-" + index; tall: 32; name: modelData; most: (B.INNER - 24 - openKey.width - 16) / 2; moving: c.moving; onTapped: { c.board.typing = ""; c.model.act(c.was.key, index) } } }
            }
        }
    }
}
