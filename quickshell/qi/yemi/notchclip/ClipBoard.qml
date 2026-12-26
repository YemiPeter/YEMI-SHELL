// YEMI-Shell: the Clipboard page's layout C, "board" (owner, 2026-12-25, the default): your pinned clips on a
// wide lifted card on top (slide it when there are more), the rest as a board of small lifted tiles, six to a
// row, scrolling down. Tap a clip to copy it; hover a tile for its pin, favourite and remove keys.
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchclip.js" as X
import "../../../singletons" as QsSingletons

Item {
    id: board
    objectName: "clipBoardLook"
    property var page: null            // NotchClip: clips, actions, accent, copiedPath
    readonly property real u: page ? page.u : 1
    readonly property var pins: X.pinned(page ? page.shown : [])
    readonly property var tiles: X.unpinned(page ? page.shown : [])

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * board.u; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Copied: Rectangle {      // the "Copied" mark over a clip
        property bool on: false
        anchors.fill: parent; radius: ST.R.card * board.u; color: "#f0151518"; visible: on
        border.width: 2; border.color: board.page ? board.page.accent : "white"
        Row { anchors.centerIn: parent; spacing: 4 * board.u
            Text { text: "\u{f012c}"; font.family: ST.ICON_FONT; font.pixelSize: 16 * board.u; color: board.page ? board.page.accent : "white"; anchors.verticalCenter: parent.verticalCenter }
            T { text: "Copied"; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
    }

    // ── pinned ────────────────────────────────────────────────────
    NW.LiftCard {
        id: pinCard
        objectName: "clipPinned"
        visible: board.page && board.page.shown.length > 0
        u: board.u
        width: parent.width; height: X.PIN_H * board.u
        Text { id: pinGlyph; x: 14 * board.u; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0403}"; font.family: ST.ICON_FONT
               font.pixelSize: 16 * board.u; color: board.page ? board.page.accent : "white" }
        T { visible: board.pins.length === 0; x: 40 * board.u; anchors.verticalCenter: parent.verticalCenter; color: ST.C.textDim
            text: "Pin a clip to keep it here" }
        ListView {
            id: pinList
            objectName: "clipPinList"
            x: 38 * board.u; width: parent.width - x - 10 * board.u; height: parent.height
            orientation: ListView.Horizontal; spacing: 8 * board.u; clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: board.pins
            delegate: Rectangle {
                id: pinItem
                required property var modelData
                objectName: "clipPin-" + modelData.path
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                width: Math.min(pinList.width, Math.max(120 * board.u, row.implicitWidth + 24 * board.u)); height: 36 * board.u
                radius: ST.R.well * board.u; color: ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.well
                Row {
                    id: row
                    x: 10 * board.u; anchors.verticalCenter: parent.verticalCenter; spacing: 8 * board.u
                    Rectangle { visible: X.kind(pinItem.modelData) === "color"; width: 18 * board.u; height: width; radius: 5 * board.u
                                color: visible ? String(pinItem.modelData.text).trim() : "transparent"; anchors.verticalCenter: parent.verticalCenter }
                    Text { visible: X.kind(pinItem.modelData) !== "color"; text: X.GLYPH[X.kind(pinItem.modelData)]; font.family: ST.ICON_FONT
                           font.pixelSize: 14 * board.u; color: "#adb5bd"; anchors.verticalCenter: parent.verticalCenter }
                    T { width: Math.min(implicitWidth, 420 * board.u); text: X.line(pinItem.modelData); font.pixelSize: ST.T.lg * board.u; anchors.verticalCenter: parent.verticalCenter }
                    T { text: board.page && board.page.copiedPath === pinItem.modelData.path ? "Copied" : ""; color: board.page ? board.page.accent : "white"
                        font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                }
                HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                TapHandler { acceptedButtons: Qt.LeftButton; onTapped: board.page.copy(pinItem.modelData) }
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: board.page.pin(pinItem.modelData) }   // right-click unpins
                Accessible.role: Accessible.Button; Accessible.name: "Copy " + X.line(modelData)
            }
        }
    }

    // ── the board ─────────────────────────────────────────────────
    GridView {
        id: grid
        objectName: "clipGrid"
        y: (X.PIN_H + X.GAP) * board.u - 6 * board.u
        width: parent.width + X.GAP * board.u; height: parent.height - y
        topMargin: 6 * board.u; bottomMargin: 6 * board.u    // room for the lifted tiles' shadows
        // six to a row whatever the page's exact width (rounding once left room for only five)
        cellWidth: Math.floor(width / X.COLS); cellHeight: (X.TILE_H + X.GAP) * board.u
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: board.tiles
        delegate: Item {
            id: cell
            required property var modelData
            width: grid.cellWidth; height: grid.cellHeight
            objectName: "clipTile-" + modelData.path
            NW.LiftCard {
                id: tile
                u: board.u
                width: grid.cellWidth - X.GAP * board.u; height: X.TILE_H * board.u
                lifted: th.hovered
                ClipFace { anchors.fill: parent; anchors.margins: 6 * board.u; item: cell.modelData; u: board.u
                           // text tiles keep the bottom line for where it came from
                           anchors.bottomMargin: X.kind(cell.modelData) === "text" ? 18 * board.u : 6 * board.u }
                // the text tiles say where they came from (a swatch or picture fills its tile)
                Text { visible: X.kind(cell.modelData) === "text"; x: 6 * board.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 4 * board.u
                       text: X.from(cell.modelData, board.page ? board.page.now : Date.now()); color: ST.C.textFaint; font.pixelSize: ST.T.xs * board.u }
                Text { visible: !!cell.modelData.favorite; anchors.right: parent.right; anchors.rightMargin: 6 * board.u; y: 4 * board.u
                       text: "\u{f02d1}"; font.family: ST.ICON_FONT; font.pixelSize: 12 * board.u; color: "#ff8787" }
                HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: board.page.copy(cell.modelData) }
                // hover: pin, favourite, remove
                Row {
                    visible: th.hovered
                    anchors.right: parent.right; anchors.rightMargin: 4 * board.u; y: 4 * board.u; spacing: 3 * board.u
                    NW.RaisedKey { size: 20 * board.u; filled: false; glyph: "\u{f0403}"; Accessible.name: "Pin"; onPressed: board.page.pin(cell.modelData) }
                    NW.RaisedKey { size: 20 * board.u; filled: false; glyph: cell.modelData.favorite ? "\u{f02d1}" : "\u{f02d5}"; Accessible.name: "Favourite"; onPressed: board.page.favourite(cell.modelData) }
                    NW.RaisedKey { size: 20 * board.u; filled: false; glyph: "\u{f0a7a}"; Accessible.name: "Remove"; onPressed: board.page.remove(cell.modelData) }
                }
                Copied { on: board.page && board.page.copiedPath === cell.modelData.path }
                Accessible.role: Accessible.Button; Accessible.name: "Copy " + X.line(cell.modelData)
            }
        }
    }
}
