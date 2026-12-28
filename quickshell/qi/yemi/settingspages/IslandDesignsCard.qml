// YEMI-Shell: Settings → Dynamic Island, "Island designs" (the owner picked this template, 2026-12-27: "a list that opens").
// One line per situation (islanddesigns.js) with a picture of the design in use; a tap opens it to every design as a
// picture, and a tap on one uses it at once. "Off" leaves the usual island. Only the open line's pictures move, and only
// while the window is in front. `config` is rosa's island settings (for the island's shape).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "islanddesigns.js" as D

Look.Section {
    id: card
    objectName: "yemiIslandDesigns"
    property var config: null
    property bool front: Window.active         // the window is in front (tests set it)
    property string openKind: ""
    readonly property var lk: QsSingletons.Look
    readonly property bool notch: config ? config.s("surfaceMode") === "notch" : false
    title: "Island designs"
    component Word: Text { color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.lg; font.weight: Font.DemiBold; elide: Text.ElideRight }

    Column {
        id: list
        Layout.fillWidth: true
        Repeater {
            model: D.ROWS
            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool open: card.openKind === modelData.kind
                readonly property string design: D.current(modelData, QsSingletons.Flags[modelData.flag])
                function pick(key) { QsSingletons.Flags[modelData.flag] = key }
                readonly property real strip: Math.min(230, list.width * 0.4)
                objectName: "line-" + modelData.kind
                width: list.width
                height: open ? 58 + tiles.implicitHeight + 12 : 58
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                radius: 16; clip: true
                color: open ? card.lk.well : hov.hovered ? "#0affffff" : "transparent"
                Rectangle { visible: row.index > 0 && !row.open; x: 12; width: parent.width - 24; height: 1; color: card.lk.line }

                Item {
                    objectName: "head"
                    width: parent.width; height: 58
                    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: card.openKind = row.open ? "" : row.modelData.kind }
                    Accessible.role: Accessible.Button
                    Accessible.name: row.modelData.name + ": " + D.label(row.modelData, row.design)
                    Column { x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 2; width: parent.width - row.strip - 68
                        Word { width: parent.width; text: row.modelData.name }
                        Word { width: parent.width; text: QsSingletons.Flags.barStyle === "mac" && row.modelData.mac || row.modelData.when; color: card.lk.textDim; font.pixelSize: card.lk.size.sm; font.weight: Font.Normal } }
                    Text { id: arrow; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0140}"; rotation: row.open ? 180 : 0
                        color: card.lk.textDim; font.family: card.lk.iconFont; font.pixelSize: 20; Behavior on rotation { NumberAnimation { duration: 200 } } }
                    DesignPreview {
                        objectName: "inUse"
                        visible: !row.open && row.design !== "off"
                        anchors.right: arrow.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        width: row.strip; height: 44; cropped: row.modelData.kind === "notif"
                        kind: row.modelData.kind; look: row.design === "off" ? row.modelData.designs[0][0] : row.design; notch: card.notch
                    }
                    Word { visible: !row.open && row.design === "off"; anchors.right: arrow.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "Off"; color: card.lk.textDim }
                }
                Rectangle {
                    objectName: "off"
                    readonly property bool on: row.design === "off"
                    visible: row.open && row.modelData.off
                    x: parent.width - 44 - width; y: 15; width: offWord.implicitWidth + 24; height: 28; radius: 14
                    color: on ? card.lk.accent : offHov.hovered ? card.lk.pillHover : card.lk.pill
                    Word { id: offWord; anchors.centerIn: parent; text: "Off"; font.pixelSize: card.lk.size.sm; color: parent.on ? card.lk.accentInk : card.lk.text }
                    HoverHandler { id: offHov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: row.pick("off") }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: row.modelData.name + ": Off"
                    Accessible.checked: on
                }
                Grid {
                    id: tiles
                    x: 12; y: 58; columns: row.modelData.kind === "notif" && list.width < 600 ? 1 : D.columns(row.modelData.designs.length, list.width - 24); spacing: 8
                    readonly property real w: (list.width - 24 - spacing * (columns - 1)) / columns
                    readonly property int strip: row.modelData.kind === "notif" ? 84 : 46
                    Repeater {
                        model: row.open ? row.modelData.designs : []
                        Rectangle {
                            id: tile
                            required property var modelData
                            readonly property bool on: modelData[0] === row.design
                            objectName: "tile-" + modelData[0]
                            width: tiles.w; height: tiles.strip + 42; radius: 14
                            color: on ? card.lk.accentSoft : tHov.hovered ? card.lk.pillHover : card.lk.pill
                            border.width: on ? 2 : 0; border.color: card.lk.accent
                            DesignPreview { objectName: "preview"; x: 8; y: 8; width: parent.width - 16; height: tiles.strip
                                kind: row.modelData.kind; look: tile.modelData[0]; notch: card.notch; moving: card.front }
                            Word { anchors.horizontalCenter: parent.horizontalCenter; y: tiles.strip + 17; text: tile.modelData[1]; font.pixelSize: card.lk.size.md; color: tile.on ? card.lk.accent : card.lk.text }
                            HoverHandler { id: tHov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: row.pick(tile.modelData[0]) }
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: row.modelData.name + ": " + tile.modelData[1]
                            Accessible.checked: on
                        }
                    }
                }
            }
        }
    }
}
