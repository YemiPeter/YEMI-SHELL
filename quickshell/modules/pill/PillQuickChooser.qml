pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "Singletons"
import "../common"

/**
 * Standalone quick-record source chooser. Driven by the SUPER+D keybind with
 * no recorder surface open: it grows the pill on the focused monitor only
 * (mode "quickChoose") and offers the same Screen and Window / Region picks as
 * the surface. Screen with one monitor resolves at once; several monitors flip
 * to the inline sub-choice. A pick fires ScreenRec.prepareScreen / prepareWindow
 * → targetReady → the central countdown, then closes.
 */
Item {
    id: quickChooser
    required property var pill
    anchors.fill: parent
    anchors.margins: 6 * quickChooser.pill.s
    enabled: quickChooser.pill.mode === "quickChoose"
    opacity: quickChooser.pill.mode === "quickChoose" ? Math.pow(quickChooser.pill.morphCloseness, 1.3) : 0
    visible: opacity > 0.01
    Behavior on opacity {
        NumberAnimation { duration: Motion.standard; easing.type: Motion.easeStandard }
    }

    Row {
        id: quickSources
        anchors.fill: parent
        visible: !ScreenRec.quickScreenChoosing
        spacing: 6 * quickChooser.pill.s

        Repeater {
            model: [
                { kind: "screen", label: "Screen", glyph: "monitor" },
                { kind: "window", label: "Window / Region", glyph: "video" }
            ]

            Rectangle {
                id: qSrcTile
                required property var modelData
                width: (quickSources.width - 6 * quickChooser.pill.s) / 2
                height: parent.height
                radius: 11 * quickChooser.pill.s
                color: qSrcArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.16) : Theme.tileBg
                border.width: 1
                border.color: qSrcArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.5) : Theme.border
                Behavior on color { ColorAnimation { duration: Motion.fast } }

                Row {
                    anchors.centerIn: parent
                    spacing: 8 * quickChooser.pill.s

                    GlyphIcon {
                        width: 16 * quickChooser.pill.s
                        height: 16 * quickChooser.pill.s
                        name: qSrcTile.modelData.glyph
                        color: qSrcArea.containsMouse ? Theme.vermLit : Theme.iconDim
                        stroke: 1.7
                    }
                    Text {
                        height: 16 * quickChooser.pill.s
                        verticalAlignment: Text.AlignVCenter
                        text: qSrcTile.modelData.label
                        color: qSrcArea.containsMouse ? Theme.cream : Theme.subtle
                        font.family: Theme.font
                        font.pixelSize: 11 * quickChooser.pill.s
                        font.weight: Font.Bold
                    }
                }

                MouseArea {
                    id: qSrcArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: quickChooser.pill.quickChooseSource(qSrcTile.modelData.kind)
                }
            }
        }
    }

    ListView {
        id: quickScreens
        anchors.fill: parent
        anchors.rightMargin: 22 * quickChooser.pill.s
        visible: ScreenRec.quickScreenChoosing
        orientation: ListView.Horizontal
        spacing: 6 * quickChooser.pill.s
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScreenRec.monitors

        delegate: Rectangle {
            id: qMonTile
            required property var modelData
            width: 152 * quickChooser.pill.s
            height: quickScreens.height
            radius: 11 * quickChooser.pill.s
            color: qMonArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.16) : Theme.tileBg
            border.width: 1
            border.color: qMonArea.containsMouse ? Qt.alpha(Theme.vermLit, 0.5) : Theme.border
            Behavior on color { ColorAnimation { duration: Motion.fast } }

            Column {
                anchors.centerIn: parent
                spacing: 2 * quickChooser.pill.s

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qMonTile.modelData.name
                    color: Theme.cream
                    font.family: Theme.font
                    font.pixelSize: 11.5 * quickChooser.pill.s
                    font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qMonTile.modelData.w + " × " + qMonTile.modelData.h
                    color: Theme.subtle
                    font.family: Theme.font
                    font.pixelSize: 9.5 * quickChooser.pill.s
                    font.features: { "tnum": 1 }
                }
            }

            MouseArea {
                id: qMonArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: quickChooser.pill.quickPickMonitor(qMonTile.modelData.name)
            }
        }
    }

    WheelScroller {
        flick: quickScreens
        s: quickChooser.pill.s
        anchors.fill: quickScreens
        visible: ScreenRec.quickScreenChoosing
    }

    GlyphIcon {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 5 * quickChooser.pill.s
        visible: ScreenRec.quickScreenChoosing
        width: 12 * quickChooser.pill.s
        height: 12 * quickChooser.pill.s
        name: "chevron-left"
        color: qBackArea.containsMouse ? Theme.cream : Theme.faint
        stroke: 2

        MouseArea {
            id: qBackArea
            anchors.fill: parent
            anchors.margins: -7 * quickChooser.pill.s
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ScreenRec.quickScreenChoosing = false
        }
    }
}
