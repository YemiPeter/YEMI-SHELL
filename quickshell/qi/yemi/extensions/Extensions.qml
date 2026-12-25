// YEMI-Shell: the island's Extensions page (owner, 2026-12-25), in place of rosa's Command Center: a row of
// big 3D app icons that slides sideways (Droppy's row, docs/island-reference/phase2/video-droppy-sheet.jpg),
// on the grey island like every card. A tool opens on a lifted card under the row (tap its icon again to
// close it); Clipboard opens its page; Emoji and Settings open and the island steps aside. Sizes and the
// list in extensions.js (tests/js/extensions.test.js).
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../../../singletons" as QsSingletons
import "extensions.js" as X
import "../notchhome/notchhome.js" as NH

Item {
    id: root
    objectName: "extensions"
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }
    property real u: 1
    property string openKey: ""
    readonly property var order: X.normalize(QsSingletons.Flags.islandExtensions)
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property var wantSize: X.size(openKey, u)
    signal openPage(int page)
    signal closeIsland()
    signal action(string key)      // emoji, settings: done by the island (they need its services)

    function choose(key) {
        var it = X.item(key)
        if (!it) return
        if (it.kind === "tool") { openKey = openKey === key ? "" : key; return }
        openKey = ""
        if (it.kind === "page") root.openPage(it.page)
        else root.action(key)
    }

    ListView {
        id: row
        objectName: "extRow"
        x: 0; y: 0
        width: parent.width; height: X.CELL_H * root.u
        orientation: ListView.Horizontal
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        model: root.order
        delegate: ExtIcon {
            required property string modelData
            key: modelData
            u: root.u
            open: root.openKey === modelData
            onActivated: root.choose(modelData)
        }
        // a mouse wheel slides the row
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                var d = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y
                row.contentX = Math.max(0, Math.min(row.contentWidth - row.width, row.contentX - d))
            }
        }
    }
    // soft edges where more icons wait
    Rectangle {
        visible: row.contentX > 1
        x: 0; width: 28 * root.u; height: row.height
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: ST.C.island } GradientStop { position: 1; color: "#0017181b" } }
    }
    Rectangle {
        visible: row.contentX < row.contentWidth - row.width - 1
        x: parent.width - width; width: 28 * root.u; height: row.height
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#0017181b" } GradientStop { position: 1; color: ST.C.island } }
    }

    NW.LiftCard {
        id: card
        objectName: "extToolCard"
        u: root.u
        visible: X.isTool(root.openKey)
        x: 0; y: row.height + X.GAP * root.u
        width: parent.width; height: X.TOOL_H * root.u
        ExtTools {
            anchors.fill: parent
            anchors.margins: 16 * root.u
            key: root.openKey
            u: root.u
            accent: root.accent
            onCloseIsland: root.closeIsland()
        }
    }
}
