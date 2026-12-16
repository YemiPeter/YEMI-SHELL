import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../singletons" as QsSingletons

/**
 * Window grid (preset: grid)
 * Part of AltSwitcher.qml: `switcher` is that Scope (state, geometry, actions).
 */
Flickable {
    id: scroll
    required property var switcher
    contentWidth: flow.width
    contentHeight: flow.height
    clip: true

    Flow {
        id: flow
        width: scroll.width
        spacing: scroll.switcher.tileGap * scroll.switcher.s

        Repeater {
            model: scroll.switcher.items
            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index
                width: scroll.switcher.tileWidth * scroll.switcher.s
                height: scroll.switcher.tileHeight * scroll.switcher.s
                radius: 12 * scroll.switcher.s
                color: index === scroll.switcher.currentIndex
                    ? Qt.alpha(scroll.switcher.cPrimary, 0.18)
                    : Qt.alpha(scroll.switcher.cText, 0.05)
                border.width: 1
                border.color: index === scroll.switcher.currentIndex
                    ? scroll.switcher.cPrimary
                    : scroll.switcher.cBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12 * scroll.switcher.s
                    spacing: 10 * scroll.switcher.s

                    // Accent rail for the selected tile
                    Rectangle {
                        Layout.preferredWidth: 3 * scroll.switcher.s
                        Layout.fillHeight: true
                        radius: 2 * scroll.switcher.s
                        color: index === scroll.switcher.currentIndex ? scroll.switcher.cPrimary : "transparent"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 4 * scroll.switcher.s

                        Text {
                            Layout.fillWidth: true
                            text: scroll.switcher.appLabel(modelData.app)
                            color: scroll.switcher.cText
                            font.family: QsSingletons.Theme.font
                            font.pixelSize: 13 * scroll.switcher.s
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.title || scroll.switcher.wsLabel(modelData.wsId)
                            color: scroll.switcher.cSubText
                            font.family: QsSingletons.Theme.font
                            font.pixelSize: 11 * scroll.switcher.s
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.Wrap
                        }
                        Item { Layout.fillHeight: true }
                        Text {
                            text: scroll.switcher.wsLabel(modelData.wsId)
                            color: scroll.switcher.cPrimary
                            font.family: QsSingletons.Theme.font
                            font.pixelSize: 10 * scroll.switcher.s
                            font.weight: Font.Bold
                        }
                    }
                }

                // Hover selects, but only after real pointer movement (see AltHoverSelect.qml).
                AltHoverSelect {
                    switcher: scroll.switcher.switcher
                    slot: index
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: scroll.switcher.selectAndFocus(index)
                }
            }
        }
    }

    // Keyboard Up/Down step by a row: publish how many tiles fit in one.
    Binding {
        target: scroll.switcher
        property: "gridCols"
        value: Math.max(1, Math.floor((flow.width + scroll.switcher.tileGap * scroll.switcher.s) / (scroll.switcher.tileWidth * scroll.switcher.s + scroll.switcher.tileGap * scroll.switcher.s)))
    }
}
