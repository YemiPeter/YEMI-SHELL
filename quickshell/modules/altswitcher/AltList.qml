import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../singletons" as QsSingletons

/**
 * Window list (preset: list) — one row per window, icon + name + title, card hugs the content height.
 * Part of AltSwitcher.qml: `switcher` is that Scope (state, geometry, actions).
 */
Flickable {
    id: listScroll
    required property var switcher
    contentWidth: listCol.width
    contentHeight: listCol.height
    clip: true

    Column {
        id: listCol
        width: listScroll.width
        spacing: 6 * listScroll.switcher.s

        Repeater {
            model: listScroll.switcher.items
            delegate: Rectangle {
                id: listRow
                required property var modelData
                required property int index
                width: listCol.width
                height: listScroll.switcher.listRowH
                radius: 10 * listScroll.switcher.s
                color: index === listScroll.switcher.currentIndex
                    ? Qt.alpha(listScroll.switcher.cPrimary, 0.18)
                    : (rowHover.hovered ? Qt.alpha(listScroll.switcher.cText, 0.07) : "transparent")
                border.width: 1
                border.color: index === listScroll.switcher.currentIndex ? listScroll.switcher.cPrimary : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * listScroll.switcher.s
                    anchors.rightMargin: 12 * listScroll.switcher.s
                    spacing: 12 * listScroll.switcher.s

                    Image {
                        Layout.preferredWidth: 22 * listScroll.switcher.s
                        Layout.preferredHeight: 22 * listScroll.switcher.s
                        sourceSize.width: Math.round(44 * listScroll.switcher.s)
                        sourceSize.height: Math.round(44 * listScroll.switcher.s)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                        source: listScroll.switcher.iconForApp(listRow.modelData.app)
                        // Monochrome mode: colorise the icon
                        // to the card foreground (see the
                        // monoIcons block above).
                        layer.enabled: listScroll.switcher.monoIcons
                        layer.effect: MultiEffect {
                            colorization: listScroll.switcher.monoIcons ? 1.0 : 0.0
                            colorizationColor: listScroll.switcher.iconTintColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1 * listScroll.switcher.s

                        Text {
                            Layout.fillWidth: true
                            text: listScroll.switcher.appLabel(listRow.modelData.app)
                            color: listScroll.switcher.cText
                            font.family: QsSingletons.Theme.font
                            font.pixelSize: 13 * listScroll.switcher.s
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: listRow.modelData.title || listScroll.switcher.wsLabel(listRow.modelData.wsId)
                            color: listScroll.switcher.cSubText
                            font.family: QsSingletons.Theme.font
                            font.pixelSize: 11 * listScroll.switcher.s
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: listScroll.switcher.wsLabel(listRow.modelData.wsId)
                        color: listScroll.switcher.cPrimary
                        font.family: QsSingletons.Theme.font
                        font.pixelSize: 10 * listScroll.switcher.s
                        font.weight: Font.Bold
                    }
                }

                // Hover selects, but only after real pointer movement (see AltHoverSelect.qml).
                AltHoverSelect {
                    id: rowHover
                    switcher: listScroll.switcher.switcher
                    slot: listRow.index
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: listScroll.switcher.selectAndFocus(listRow.index)
                }
            }
        }
    }
}
