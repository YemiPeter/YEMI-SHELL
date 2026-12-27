// YEMI-Shell: the Clipboard page's layout A, "row" (owner, 2026-12-25): a sliding row of lifted cards, pinned
// clips first. Each card: the kind, where it came from and when, pin and favourite marks; the clip itself;
// Copy (it turns into a lit "Copied"), pin and remove at the bottom.
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchnotif" as NN
import "notchclip.js" as X
import "../../../singletons" as QsSingletons

Item {
    id: rowLook
    objectName: "clipRowLook"
    property var page: null
    readonly property real u: page ? page.u : 1

    ListView {
        id: list
        objectName: "clipRow"
        y: -6 * rowLook.u; width: parent.width; height: parent.height + 6 * rowLook.u
        topMargin: 6 * rowLook.u
        orientation: ListView.Horizontal; spacing: 12 * rowLook.u; clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: rowLook.page ? rowLook.page.shown : []
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                var d = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y
                list.contentX = Math.max(0, Math.min(list.contentWidth - list.width, list.contentX - d))
            }
        }
        delegate: NW.LiftCard {
            id: card
            required property var modelData
            readonly property bool copied: rowLook.page && rowLook.page.copiedPath === modelData.path
            objectName: "clipCard-" + modelData.path
            u: rowLook.u
            width: X.CARD_W * rowLook.u; height: list.height - 18 * rowLook.u
            Item {
                anchors.fill: parent; anchors.margins: 12 * rowLook.u
                Row {
                    spacing: 5 * rowLook.u; width: parent.width - 40 * rowLook.u
                    Text { text: X.GLYPH[X.kind(card.modelData)]; font.family: ST.ICON_FONT; font.pixelSize: 14 * rowLook.u; color: rowLook.page ? rowLook.page.accent : "white" }
                    Text { width: parent.width - 20 * rowLook.u; text: X.from(card.modelData, rowLook.page ? rowLook.page.now : Date.now()); color: ST.C.textDim
                           font.pixelSize: ST.T.sm * rowLook.u; elide: Text.ElideRight; textFormat: Text.PlainText }
                }
                Row {
                    anchors.right: parent.right; spacing: 4 * rowLook.u
                    Text { visible: !!card.modelData.pinned; text: "\u{f0403}"; font.family: ST.ICON_FONT; font.pixelSize: 13 * rowLook.u; color: "#adb5bd" }
                    Text { visible: !!card.modelData.favorite; text: "\u{f02d1}"; font.family: ST.ICON_FONT; font.pixelSize: 13 * rowLook.u; color: "#ff8787" }
                }
                ClipFace { y: 24 * rowLook.u; width: parent.width; height: parent.height - y - 36 * rowLook.u; item: card.modelData; big: true; u: rowLook.u }
                TapHandler { onTapped: rowLook.page.copy(card.modelData) }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                Row {
                    anchors.bottom: parent.bottom; spacing: 6 * rowLook.u
                    NN.NotifPill { u: rowLook.u; accent: rowLook.page ? rowLook.page.accent : "white"; text: card.copied ? "✓ Copied" : "Copy"; lit: card.copied
                                   onPressed: rowLook.page.copy(card.modelData) }
                    NW.RaisedKey { size: 26 * rowLook.u; filled: false; glyph: "\u{f0403}"; Accessible.name: card.modelData.pinned ? "Unpin" : "Pin"; onPressed: rowLook.page.pin(card.modelData) }
                    NW.RaisedKey { size: 26 * rowLook.u; filled: false; glyph: card.modelData.favorite ? "\u{f02d1}" : "\u{f02d5}"; Accessible.name: "Favourite"; onPressed: rowLook.page.favourite(card.modelData) }
                    NW.RaisedKey { size: 26 * rowLook.u; filled: false; glyph: "\u{f0a7a}"; Accessible.name: "Remove"; onPressed: rowLook.page.remove(card.modelData) }
                }
            }
            Rectangle { visible: card.copied; anchors.fill: parent; radius: ST.R.card * rowLook.u; color: "transparent"; border.width: 2; border.color: rowLook.page ? rowLook.page.accent : "white" }
        }
    }
    Rectangle {
        visible: list.contentX < list.contentWidth - list.width - 1
        x: parent.width - width; width: 28 * rowLook.u; height: parent.height
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(QsSingletons.IslandTint.ground, 0) } GradientStop { position: 1; color: QsSingletons.IslandTint.ground } }
    }
}
