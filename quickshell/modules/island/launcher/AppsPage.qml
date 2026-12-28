import QtQuick
import Quickshell
import "services"
import "lib/match.js" as Match
import "../../../singletons" as QsSingletons

// The apps, as in the owner's two pictures (2026-12-28; docs/LAUNCHER.md): eight across and five down, each icon on a dark tile with
// its name under it, a row of dots for the pages. Pages lie side by side and slide; the wheel, a drag, a dot or the arrow keys turn
// them. Sizes: launchGrid() in lib/match.js.
Item {
    id: root
    property real motion: 1                   // 0: nothing moves
    property bool live: LauncherState.shown   // tiles exist only while the launcher can be seen
    readonly property var g: Match.launchGrid(width, height)
    readonly property var lk: QsSingletons.Look
    anchors.fill: parent

    // a press beside the apps closes; it has to be in here: the drag below keeps presses from what lies under the page
    MouseArea { anchors.fill: parent; onClicked: LauncherState.close() }
    DragHandler {
        id: drag
        target: null; yAxis.enabled: false
        enabled: LauncherState.appPages > 1
        property real last: 0
        onActiveTranslationChanged: if (active) last = activeTranslation.x
        onActiveChanged: { if (active) last = 0; else if (Math.abs(last) > 80) LauncherState.turnPage(last < 0 ? 1 : -1) }
    }

    Item {
        id: strip
        objectName: "launcher-strip"
        height: parent.height
        x: -LauncherState.appPage * root.width + (drag.active ? drag.activeTranslation.x : 0)
        Behavior on x { enabled: !drag.active && root.live; NumberAnimation { duration: 340 * root.motion; easing.type: Easing.OutCubic } }

        Repeater {
            model: LauncherState.appPages
            Loader {
                id: page
                required property int index
                x: index * root.width; width: root.width; height: root.height
                active: root.live && Math.abs(index - LauncherState.appPage) <= 1
                sourceComponent: Item {
                    Repeater {
                        model: ScriptModel { values: LauncherState.matches.slice(page.index * LauncherState.appPageSize, (page.index + 1) * LauncherState.appPageSize) }
                        Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property int at: page.index * LauncherState.appPageSize + index
                            readonly property bool chosen: LauncherState.pointed && LauncherState.selected === at
                            objectName: "launcher-app-" + modelData.id
                            x: root.g.left + (index % Settings.appsCols) * root.g.cellW
                            y: root.g.top + Math.floor(index / Settings.appsCols) * root.g.cellH
                            width: root.g.cellW; height: root.g.cellH

                            Rectangle {            // the app the keys are on
                                objectName: "launcher-chosen"
                                visible: cell.chosen
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                                width: root.g.tile + 44; height: root.g.tile + 52; radius: 20
                                color: "#2effffff"
                            }
                            Rectangle {
                                id: tile
                                objectName: "launcher-tile"
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 12; width: root.g.tile; height: width; radius: width * 0.225
                                color: Qt.alpha(root.lk.stage, 0.86)
                                border { width: 1; color: root.lk.rim }
                                scale: press.pressed ? 0.93 : 1
                                Behavior on scale { NumberAnimation { duration: 120 * root.motion; easing.type: Easing.OutCubic } }
                                Image {
                                    id: icon
                                    objectName: "launcher-icon"
                                    anchors.centerIn: parent
                                    width: Math.round(parent.width * 0.66); height: width
                                    sourceSize: Qt.size(Icons.drawn, Icons.drawn)
                                    asynchronous: Icons.background(Icons.url(cell.modelData.icon)); fillMode: Image.PreserveAspectFit
                                    source: Icons.url(cell.modelData.icon)
                                }
                                Text {             // no icon of its own: its first two letters
                                    objectName: "launcher-letters"
                                    anchors.centerIn: parent
                                    visible: icon.source == "" || icon.status === Image.Error
                                    text: cell.modelData.name.slice(0, 2).toUpperCase()
                                    color: root.lk.text
                                    font { family: root.lk.font; pixelSize: Math.round(tile.width * 0.3); weight: Font.Bold }
                                }
                            }
                            Text {
                                anchors { horizontalCenter: parent.horizontalCenter; top: tile.bottom; topMargin: 10 }
                                width: Math.min(implicitWidth, cell.width - 16)
                                text: cell.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                                color: root.lk.text; style: Text.Raised; styleColor: "#66000000"
                                font { family: root.lk.font; pixelSize: 13; weight: Font.Medium }
                            }
                            MouseArea {
                                id: press
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                                width: root.g.tile + 24; height: root.g.tile + 46
                                cursorShape: Qt.PointingHandCursor
                                onClicked: LauncherState.launchRequested(cell.modelData)
                            }
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.name
                            Accessible.onPressAction: LauncherState.launchRequested(modelData)
                        }
                    }
                }
            }
        }
    }

    Row {
        id: dots
        objectName: "launcher-dots"
        visible: LauncherState.appPages > 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.g.dots - height / 2
        Repeater {
            model: LauncherState.appPages
            Item {
                id: dot
                required property int index
                objectName: "launcher-dot-" + index
                width: 20; height: 24
                Rectangle {
                    anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: root.lk.text
                    opacity: dot.index === LauncherState.appPage ? 1 : 0.35
                    Behavior on opacity { NumberAnimation { duration: 180 * root.motion } }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: LauncherState.turnPage(dot.index - LauncherState.appPage) }
                Accessible.role: Accessible.Button
                Accessible.name: "Page " + (index + 1)
            }
        }
    }

    Text {
        objectName: "launcher-empty"
        visible: LauncherState.matches.length === 0
        anchors.centerIn: parent
        text: Apps.all.length === 0 ? "No apps found" : "No app has that name"
        color: root.lk.textDim
        font { family: root.lk.font; pixelSize: 16 }
    }
}
