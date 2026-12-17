import QtQuick
import Quickshell.Widgets
import "../theme"
import "../../../singletons" as QsSingletons
import "lib/dock.js" as Dock

// The island style's dock (docs/ISLAND.md item 6): a frosted glass shelf at
// the bottom centre with pinned apps, then open apps after a divider, a dot
// under each open app, and macOS-style magnification: the icon under the
// pointer swells and its neighbours less, in a wave (Flags.islandDockMagnify).
Item {
    id: root

    // [{ appId, pinned, running, windows, focused, icon }] (see lib/dock.js)
    property var items: []
    // Pointer x in this item, -1 when the pointer is not on the dock.
    property real pointerX: -1
    // Space under the shelf, inside this item, so the pointer resting on
    // the screen edge still counts as being on the dock.
    property int bottomGap: 0
    readonly property bool hovered: pointerX >= 0

    signal activated(var item)
    signal pinToggled(var item)

    readonly property real u: Theme.u
    readonly property int iconSize: Math.round(48 * u)
    readonly property int spacing: Math.round(8 * u)
    readonly property int pad: Math.round(9 * u)
    readonly property int dividerGap: Math.round(14 * u)
    readonly property real maxScale: 1.75
    readonly property real range: iconSize * 2.6
    readonly property int shelfHeight: iconSize + 2 * pad
    // Room above the shelf for magnified icons.
    readonly property int reach: Math.ceil(iconSize * (maxScale - 1)) + Math.round(6 * u)

    function dividerBefore(i) {
        return i > 0 && !!items[i] && !items[i].pinned && !!items[i - 1] && items[i - 1].pinned;
    }
    function dividersUpTo(i) {
        let n = 0;
        for (let k = 1; k <= i && k < items.length; k++)
            if (dividerBefore(k))
                n++;
        return n;
    }
    // Unmagnified layout (the wave measures against it, so icons do not
    // chase the pointer as they grow).
    readonly property real baseWidth: items.length * iconSize + Math.max(0, items.length - 1) * spacing
        + dividersUpTo(items.length - 1) * dividerGap + 2 * pad
    function centerOf(i) {
        const x0 = (width - baseWidth) / 2;
        return x0 + pad + i * (iconSize + spacing) + dividersUpTo(i) * dividerGap + iconSize / 2;
    }
    function scaleAt(i) {
        if (!QsSingletons.Flags.islandDockMagnify)
            return 1;
        return Dock.magnify(centerOf(i), pointerX, maxScale, range);
    }

    Rectangle {
        id: shelf
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomGap
        anchors.horizontalCenter: parent.horizontalCenter
        width: row.width + 2 * root.pad
        height: root.shelfHeight
        radius: Math.round(18 * root.u)
        color: Theme.island
        border.color: Theme.border
        border.width: 1
        visible: root.items.length > 0
    }

    Row {
        id: row
        anchors.bottom: shelf.bottom
        anchors.bottomMargin: root.pad
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: root.spacing

        Repeater {
            model: root.items

            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property real s: root.scaleAt(index)
                width: root.iconSize * s + (root.dividerBefore(index) ? root.dividerGap : 0)
                height: root.iconSize * s

                Behavior on width { enabled: !root.hovered; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Rectangle {
                    // divider between pinned and other open apps
                    visible: root.dividerBefore(cell.index)
                    anchors.left: parent.left
                    anchors.leftMargin: (root.dividerGap - width) / 2 - root.spacing / 2
                    anchors.bottom: parent.bottom
                    width: 1
                    height: root.iconSize
                    color: Theme.border
                }

                IconImage {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: root.iconSize * cell.s
                    height: width
                    source: cell.modelData.icon || ""
                    asynchronous: true
                }

                Rectangle {
                    // open app
                    visible: cell.modelData.running
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: (root.dividerBefore(cell.index) ? root.dividerGap : 0) / 2
                    anchors.top: parent.bottom
                    anchors.topMargin: Math.round(2 * root.u)
                    width: Math.round(4 * root.u)
                    height: width
                    radius: width / 2
                    color: cell.modelData.focused ? Theme.accent : Theme.textSecondary
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => mouse.button === Qt.RightButton
                        ? root.pinToggled(cell.modelData) : root.activated(cell.modelData)
                }
            }
        }
    }

    // Hover over the shelf and the room above it drives the wave.
    HoverHandler {
        id: hover
        target: null
        onPointChanged: {
            const p = point.position;
            const top = root.height - root.bottomGap - root.shelfHeight - root.reach;
            const left = (root.width - root.baseWidth) / 2 - root.iconSize;
            const right = (root.width + root.baseWidth) / 2 + root.iconSize;
            root.pointerX = hover.hovered && p.y >= top && p.x >= left && p.x <= right ? p.x : -1;
        }
        onHoveredChanged: if (!hovered) root.pointerX = -1
    }
}
