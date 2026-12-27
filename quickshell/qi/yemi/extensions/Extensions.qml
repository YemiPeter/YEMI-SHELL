// YEMI-Shell: the island's Extensions page (owner, 2026-12-25), in place of rosa's Command Center: a row of
// big 3D app icons that slides sideways (the Extensions row; Droppy's, docs/island-reference/phase2/
// video-droppy-sheet.jpg), on the grey island like every card. A tool opens on its own: the row steps away
// for a header (back key, the tool's icon and name) over the tool's lifted card; back returns to the row.
// Clipboard opens its page; Emoji and Settings open and the island steps aside. Sizes and the
// list in extensions.js (tests/js/extensions.test.js).
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../../island-shelf"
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
    readonly property var order: X.shown(X.normalize(QsSingletons.Flags.islandExtensions), { islandDisplayCard: QsSingletons.Flags.islandDisplayCard, islandVolumeCard: QsSingletons.Flags.islandVolumeCard, islandPowerCard: QsSingletons.Flags.islandPowerCard, islandWifiCard: QsSingletons.Flags.islandWifiCard, islandBluetoothCard: QsSingletons.Flags.islandBluetoothCard })
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property var wantSize: X.size(openKey, u)
    property string toolRequest: ""    // a tool to open right away (the island, just after it finished)
    signal toolTaken()
    function takeTool() { if (X.isTool(toolRequest)) { openKey = toolRequest; toolTaken() } }
    onToolRequestChanged: Qt.callLater(takeTool)
    signal openPage(int page)
    signal openView(int page, string view)   // Stats: Home's stats view
    signal closeIsland()
    signal action(string key)      // emoji, settings: done by the island (they need its services)

    function back() { openKey = "" }
    readonly property bool toolOpen: X.isTool(openKey)

    function choose(key) {
        var it = X.item(key)
        if (!it) return
        if (it.kind === "tool") { openKey = key; return }
        openKey = ""
        if (it.kind === "page") root.openPage(it.page)
        else if (it.kind === "view") root.openView(it.page, it.view)
        else root.action(key)
    }

    // the Extensions row
    Item {
        id: rowView
        objectName: "extRowView"
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: root.toolOpen ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 160 } }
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
                GradientStop { position: 0; color: QsSingletons.IslandTint.ground } GradientStop { position: 1; color: Qt.alpha(QsSingletons.IslandTint.ground, 0) } }
        }
        Rectangle {
            visible: row.contentX < row.contentWidth - row.width - 1
            x: parent.width - width; width: 28 * root.u; height: row.height
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(QsSingletons.IslandTint.ground, 0) } GradientStop { position: 1; color: QsSingletons.IslandTint.ground } }
        }
    }

    // an open tool: back key, its icon and name
    Item {
        id: head
        objectName: "extHead"
        visible: opacity > 0.01
        opacity: root.toolOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        width: parent.width; height: X.HEAD_H * root.u
        readonly property var meta: X.item(root.openKey) || { title: "", icon: "circle", tint: ["#888", "#444"] }
        NW.RaisedKey {
            id: backKey
            objectName: "extBack"
            anchors.verticalCenter: parent.verticalCenter
            size: 32 * root.u; filled: false; glyph: "\u{f0141}"
            Accessible.name: "Back to Extensions"
            onPressed: root.back()
        }
        Item {
            id: mini
            anchors.left: backKey.right; anchors.leftMargin: 12 * root.u
            anchors.verticalCenter: parent.verticalCenter
            width: 32 * root.u; height: width
            RectangularShadow { anchors.fill: parent; radius: 9 * root.u; offset.y: 2 * root.u; blur: 8 * root.u; color: ST.C.shadowSoft }
            Rectangle { anchors.fill: parent; radius: 9 * root.u; border.width: 1; border.color: "#33ffffff"
                gradient: Gradient { GradientStop { position: 0; color: head.meta.tint[0] } GradientStop { position: 1; color: head.meta.tint[1] } } }
            ShelfIcon { anchors.centerIn: parent; size: 16 * root.u; icon: "notch/" + head.meta.icon + ".svg"; color: "white" }
        }
        Text {
            objectName: "extHeadTitle"
            anchors.left: mini.right; anchors.leftMargin: 10 * root.u
            anchors.verticalCenter: parent.verticalCenter
            text: head.meta.title
            color: ST.C.text
            font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold
        }
    }

    NW.LiftCard {
        id: card
        objectName: "extToolCard"
        u: root.u
        visible: opacity > 0.01
        opacity: root.toolOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        x: 0; y: head.height + X.GAP * root.u
        width: parent.width; height: X.toolHeight(root.openKey) * root.u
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
