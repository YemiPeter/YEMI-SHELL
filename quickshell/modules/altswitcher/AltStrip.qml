import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../singletons" as QsSingletons

/**
 * Icon-only strip (preset: compact) — a horizontal run of app icons, centred; the card hugs the strip width.
 * Part of AltSwitcher.qml: `switcher` is that Scope (state, geometry, actions).
 */
Flickable {
    id: stripScroll
    required property var switcher
    contentWidth: Math.max(stripRow.width, width)
    contentHeight: height
    clip: true

    Row {
        id: stripRow
        x: Math.max(0, (stripScroll.width - width) / 2)
        y: Math.max(0, (stripScroll.height - height) / 2)
        spacing: 10 * stripScroll.switcher.s

        Repeater {
            model: stripScroll.switcher.items
            delegate: Rectangle {
                id: chip
                required property var modelData
                required property int index
                width: 48 * stripScroll.switcher.s
                height: 48 * stripScroll.switcher.s
                radius: 12 * stripScroll.switcher.s
                color: index === stripScroll.switcher.currentIndex
                    ? Qt.alpha(stripScroll.switcher.cPrimary, 0.20)
                    : Qt.alpha(stripScroll.switcher.cText, 0.06)
                border.width: 1
                border.color: index === stripScroll.switcher.currentIndex ? stripScroll.switcher.cPrimary : stripScroll.switcher.cBorder

                Image {
                    anchors.centerIn: parent
                    width: 26 * stripScroll.switcher.s
                    height: 26 * stripScroll.switcher.s
                    sourceSize.width: Math.round(52 * stripScroll.switcher.s)
                    sourceSize.height: Math.round(52 * stripScroll.switcher.s)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: stripScroll.switcher.iconForApp(chip.modelData.app)
                    // Monochrome mode: see the monoIcons block.
                    layer.enabled: stripScroll.switcher.monoIcons
                    layer.effect: MultiEffect {
                        colorization: stripScroll.switcher.monoIcons ? 1.0 : 0.0
                        colorizationColor: stripScroll.switcher.iconTintColor
                    }
                }

                // Hover selects, but only after real pointer movement (see AltHoverSelect.qml).
                AltHoverSelect {
                    switcher: stripScroll.switcher.switcher
                    slot: chip.index
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: stripScroll.switcher.selectAndFocus(chip.index)
                }
            }
        }
    }
}
