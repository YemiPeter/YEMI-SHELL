// YEMI-Shell: the list of tiles (Tile.qml) in a card: it grows to three rows and a half, then it scrolls.
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P

Item {
    id: l
    property int count: 0
    property real most: P.listHeight(99)
    default property alias tiles: grid.data
    readonly property bool more: view.contentHeight > height + 1
    width: P.INNER; height: Math.min(most, P.listHeight(count))
    Item {                                    // cut outside the tiles' shadows
    x: -P.PAD; width: parent.width + 2 * P.PAD; height: parent.height + (l.more ? 0 : P.PAD); clip: true
    Flickable {
        id: view
        objectName: "tiles"
        x: P.PAD; width: l.width; height: l.height; contentHeight: grid.height; boundsBehavior: Flickable.StopAtBounds; interactive: l.more
        Grid { id: grid; columns: 2; spacing: P.LIST.gap }
    }
    }
    Rectangle { visible: l.more; anchors.right: parent.right; y: view.visibleArea.yPosition * l.height; width: 3; height: Math.max(20, view.visibleArea.heightRatio * l.height); radius: 1.5; color: QsSingletons.Look.textDim; opacity: 0.6 }
}
