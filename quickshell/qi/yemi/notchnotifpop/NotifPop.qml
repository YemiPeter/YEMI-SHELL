// YEMI-Shell: a notification arriving on the island (owner, 2026-12-26), in place of rosa's notification card
// (patch rosanotifpop in qi/tools/qi-yemi.py; the corner banners are off while rosa's island runs). The look
// is Flags.islandNotifPop: "drop" (A, the default) the message straight on the island; "glance" (B) one line that grows into the
// card on hover or a tap; "stack" (C) the card with the others peeking behind it, arrows and Clear all.
// Rosa's island keeps the queue (Island.qml notifStack): `page` / `total`, `scroll(step)`, `clearAll()`.
// `wantW` / `wantH` tell the island its size (see notifpop.js).
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchnotif" as NN
import "../../../singletons" as QsSingletons
import "notifpop.js" as P

Item {
    id: pop
    objectName: "notifPop"
    property real u: 1
    property string lookOverride: ""     // tests
    readonly property string look: P.look(lookOverride !== "" ? lookOverride : QsSingletons.Flags.islandNotifPop)
    readonly property color accent: QsSingletons.Theme.vermLit

    // the same inputs as rosa's NotifCard
    property color tint: "white"
    property string notifApp: ""
    property string notifBody: ""
    property string notifSummary: ""
    property string notifImage: ""
    property string notifIcon: ""
    property int count: 1
    property var msgs: []
    property bool critical: false
    property var live: null
    property bool tools: false
    property bool replying: false
    property bool near: true
    property int page: 0
    property int total: 1
    signal reply(bool on)
    signal done()
    signal scroll(int step)
    signal clearAll()

    property bool tapped: false
    onNotifSummaryChanged: tapped = false
    readonly property bool open: P.grown(pop.look, pop.near, pop.tapped, pop.replying)
    readonly property real wantW: P.width(pop.look, pop.open)
    readonly property real wantH: P.height(pop.look, pop.open, front.implicitHeight, pop.total, pop.page)
    readonly property int peeks: P.peeks(pop.total, pop.page)
    readonly property real cardH: front.implicitHeight

    // C: the cards waiting behind, each a little lower and narrower
    Repeater {
        model: pop.look === "stack" && pop.open ? pop.peeks : 0
        PopCard {
            required property int index
            objectName: "popPeek"
            z: -1 - index
            u: pop.u; front: false; tile: true
            x: (index + 1) * 12 * pop.u; width: pop.width - 2 * x
            y: (index + 1) * P.PEEK_Y; height: pop.cardH
            opacity: 1 - 0.25 * (index + 1)
        }
    }

    PopCard {
        id: front
        objectName: "popFront"
        width: parent.width; height: implicitHeight
        opacity: pop.open ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 180 } }
        u: pop.u; accent: pop.accent; tile: pop.look === "stack"
        app: pop.notifApp; summary: pop.notifSummary; body: pop.notifBody; msgs: pop.msgs
        image: pop.notifImage; icon: pop.notifIcon; count: pop.count; critical: pop.critical; live: pop.live
        replying: pop.replying
        more: pop.look === "drop" ? pop.total - 1 - pop.page : 0
        onReply: (on) => pop.reply(on)
        onDone: pop.done()
        onNext: pop.scroll(1)
    }

    // B: the one line (face, words, app) before it grows
    Item {
        id: glance
        objectName: "popGlance"
        anchors.fill: parent
        opacity: pop.open ? 0 : 1
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Row {
            anchors.verticalCenter: parent.verticalCenter; x: 4 * pop.u; spacing: 9 * pop.u
            NN.NotifAppTile { anchors.verticalCenter: parent.verticalCenter; s: 26; u: pop.u; name: pop.notifApp; iconName: pop.notifIcon }
            Text {
                objectName: "popLine"
                anchors.verticalCenter: parent.verticalCenter
                width: glance.width - 26 * pop.u * 2 - 9 * pop.u * 2 - 8 * pop.u
                text: P.line(pop.notifSummary, pop.notifBody); color: ST.C.text; font.pixelSize: ST.T.lg * pop.u
                elide: Text.ElideRight; textFormat: Text.PlainText
            }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8 * pop.u; height: width; radius: width / 2; color: pop.accent }
        }
        TapHandler { onTapped: pop.tapped = true }
    }

    // C: the row under the stack: back, "2 of 3", on, and Clear all
    Item {
        objectName: "popPager"
        visible: pop.look === "stack" && pop.open && pop.total > 1
        y: front.height + pop.peeks * P.PEEK_Y + 8; width: parent.width; height: P.PAGER_H
        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: 8 * pop.u
            NW.RaisedKey { objectName: "popPrev"; size: 28 * pop.u; filled: false; glyph: "\u{f0141}"; active: pop.page > 0
                           Accessible.name: "Newer"; onPressed: pop.scroll(-1) }
            Text { objectName: "popPage"; anchors.verticalCenter: parent.verticalCenter; text: P.pageLabel(pop.page, pop.total)
                   color: ST.C.textDim; font.pixelSize: ST.T.md * pop.u; font.features: { "tnum": 1 } }
            NW.RaisedKey { objectName: "popNext"; size: 28 * pop.u; filled: false; glyph: "\u{f0142}"; active: pop.page < pop.total - 1
                           Accessible.name: "Older"; onPressed: pop.scroll(1) }
        }
        NN.NotifPill { objectName: "popClear"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       u: pop.u; accent: pop.accent; text: "Clear all"; onPressed: pop.clearAll() }
    }
}
