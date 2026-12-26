// YEMI-Shell: the Live activities page's layout B, "list" (owner, 2026-12-25, the default): one slim lifted row
// per activity, the most urgent on top, each with its icon, name, detail, progress, value and keys. Tap a row
// and it opens into a full card (LiveHero) that grows from the row to fill the page; Back (or Esc) folds it
// back into the list.
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchlive.js" as L
import "../../../singletons" as QsSingletons

Item {
    id: look
    objectName: "liveListLook"
    property var page: null            // NotchLive: list, ids, act(), accent
    readonly property real u: page ? page.u : 1
    property string openId: ""
    readonly property var openItem: page ? L.find(page.list, openId) : null
    // the opened activity ended: back to the list
    onOpenItemChanged: if (openId !== "" && !openItem) back()
    property real grow: 0               // 0 the row .. 1 the full card
    property real fromY: 0
    property bool animate: true         // recordings step it by hand
    Behavior on grow { enabled: look.animate; NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }
    function open(id, rowY) { fromY = rowY; openId = id; grow = 1 }
    function back() { grow = 0; foldDone.restart() }
    Timer { id: foldDone; interval: 310; onTriggered: if (look.grow === 0) look.openId = "" }
    Keys.onEscapePressed: ev => { if (look.openId !== "") { look.back(); ev.accepted = true } else ev.accepted = false }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * look.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    // ── the list ──────────────────────────────────────────────────
    ListView {
        id: rows
        objectName: "liveRows"
        y: -6 * look.u; width: parent.width; height: parent.height + 6 * look.u
        topMargin: 6 * look.u; bottomMargin: 6 * look.u
        spacing: 8 * look.u; clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: 1 - look.grow
        visible: opacity > 0.01
        model: look.page ? look.page.ids : []
        delegate: NW.LiftCard {
            id: row
            required property string modelData
            readonly property var a: look.page ? L.find(look.page.list, modelData) : null
            objectName: "liveRow-" + modelData
            u: look.u
            width: rows.width; height: L.ROW_H * look.u
            visible: !!a
            LiveBadge { x: 7 * look.u; anchors.verticalCenter: parent.verticalCenter; glyph: row.a ? row.a.glyph : ""; tint: row.a ? row.a.tint : "white"; s: 26; u: look.u }
            T { x: 42 * look.u; width: 150 * look.u; anchors.verticalCenter: parent.verticalCenter; text: row.a ? row.a.title : ""; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * look.u }
            T { x: 200 * look.u; width: 170 * look.u; anchors.verticalCenter: parent.verticalCenter; text: row.a ? row.a.line : ""; color: ST.C.textDim }
            Item {
                visible: !!row.a && row.a.progress >= 0
                x: 380 * look.u; width: row.width - x - 220 * look.u; height: 4 * look.u; anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: height / 2; color: QsSingletons.IslandTint.track }
                Rectangle { width: parent.width * (row.a ? Math.max(0, row.a.progress) : 0); height: parent.height; radius: height / 2; color: row.a ? row.a.tint : "white" }
            }
            T { anchors.right: keys.left; anchors.rightMargin: 12 * look.u; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 130 * look.u)
                text: row.a ? row.a.big : ""; font.pixelSize: ST.T.xl * look.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                color: row.a && row.a.kind === "rec" ? ST.C.bad : ST.C.text }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: look.open(row.modelData, row.y - rows.contentY) }
            Row {
                id: keys
                anchors.right: parent.right; anchors.rightMargin: 8 * look.u; anchors.verticalCenter: parent.verticalCenter
                spacing: 6 * look.u
                Repeater {
                    model: row.a ? row.a.keys : []
                    NW.RaisedKey {
                        required property string modelData; required property int index
                        size: 26 * look.u; filled: index === 0
                        accent: row.a && row.a.kind === "rec" ? ST.C.bad : (look.page ? look.page.accent : "white")
                        glyph: L.KEYS[modelData].glyph; Accessible.name: L.KEYS[modelData].name
                        onPressed: look.page.act(row.a, modelData)
                    }
                }
            }
        }
    }

    // ── an opened activity ────────────────────────────────────────
    LiveHero {
        id: hero
        objectName: "liveOpen"
        visible: look.openId !== "" && look.grow > 0.01
        u: look.u
        accent: look.page ? look.page.accent : "white"
        item: look.openItem
        // grows from its row to the whole page
        x: 0; width: parent.width
        y: look.fromY * (1 - look.grow)
        height: L.ROW_H * look.u + (parent.height - L.ROW_H * look.u) * look.grow
        opacity: Math.min(1, look.grow * 2)
        onAction: key => look.page.act(look.openItem, key)
        NW.RaisedKey {
            objectName: "liveBack"
            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 14 * look.u
            size: 30 * look.u; filled: false; glyph: "\u{f0141}"
            Accessible.name: "Back to Live activities"
            onPressed: look.back()
        }
    }
}
