import QtQuick 6.10
import QtQuick.Effects
import Quickshell
import "../../../config" as QsConfig
import "../../../singletons" as QsSingletons
import "../../../compositor" as QsCompositor
import "../../../services" as QsServices

// Bare running-apps strip for the bar's left cluster — NOT a pill. No
// background, no border: open apps just stick their icon next to the
// workspace pill, dock-style. Click focuses the app (cycles through its
// windows if it has several); the focused app gets a small accent dot
// underneath. Hides entirely when nothing is running.
Item {
    id: root

    property var screen

    readonly property real s: screen ? (screen.height / 1080) * QsSingletons.Flags.uiScale : 1
    readonly property var compositor: QsCompositor.Compositor
    readonly property var theme: QsSingletons.Theme

    readonly property int iconSize: 26 * root.s
    readonly property int cellSize: 28 * root.s

    implicitWidth: leftPad + iconRow.implicitWidth
    implicitHeight: cellSize

    // Breathing room between this strip and the workspace pill to its left.
    readonly property int leftPad: 12 * root.s
    visible: root.appItems.length > 0

    // What runs, in what order, and a press on an icon: services/RunningApps.qml, shared with the Mac style's bar.
    readonly property var appItems: QsServices.RunningApps.apps
    readonly property string brandIconsRoot: Qt.resolvedUrl("../../../assets/icons/").toString()

    // ── UI: bare icon row, no pill chrome ─────────────────────────────
    Row {
        id: iconRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: root.leftPad
        spacing: 4 * root.s

        Repeater {
            model: root.appItems

            delegate: Item {
                id: cell
                required property var modelData
                readonly property var app: modelData

                width: root.cellSize
                height: root.cellSize

                // Hover highlight — a soft disc, since there is no pill chrome.
                Rectangle {
                    anchors.centerIn: parent
                    width: root.cellSize
                    height: root.cellSize
                    radius: width / 2
                    color: cellArea.containsMouse
                        ? Qt.rgba(root.theme.cream.r, root.theme.cream.g, root.theme.cream.b, 0.10)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    sourceSize.width: Math.round(root.iconSize * 2)
                    sourceSize.height: Math.round(root.iconSize * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: cell.app ? (cell.app.icon || "") : ""
                    visible: status === Image.Ready && source !== ""
                    // Subtle shadow so each bare icon reads as floating over the
                    // wallpaper (the strip-level shadow can't show around a
                    // transparent glyph).
                    // Shadow suppressed under a compositor layer blur
                    // (Hyprland): the shadow spills past the icon onto
                    // transparent strip pixels and the layerrule blur reads
                    // as a frosted halo around each glyph. Tint keeps its
                    // layer either way.
                    layer.enabled: QsSingletons.Flags.barShadow || QsSingletons.Flags.barAppIconTint
                    layer.effect: MultiEffect {
                        shadowEnabled: QsSingletons.Flags.barShadow && root.compositor.qmlShadows
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowBlur: 0.5
                        shadowVerticalOffset: 1
                        colorization: QsSingletons.Flags.barAppIconTint ? 1.0 : 0.0
                        colorizationColor: root.theme.onGlow
                    }
                }

                // Fluent app-generic icon (from iNiR's pack) when nothing else
                // resolved — replaces the old blank neutral disc.
                Image {
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    sourceSize.width: Math.round(root.iconSize * 2)
                    sourceSize.height: Math.round(root.iconSize * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: root.brandIconsRoot + "fluent/app-generic.svg"
                    visible: !icon.visible
                    layer.enabled: QsSingletons.Flags.barShadow || QsSingletons.Flags.barAppIconTint
                    layer.effect: MultiEffect {
                        shadowEnabled: QsSingletons.Flags.barShadow && root.compositor.qmlShadows
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowBlur: 0.5
                        shadowVerticalOffset: 1
                        colorization: QsSingletons.Flags.barAppIconTint ? 1.0 : 0.0
                        colorizationColor: root.theme.onGlow
                    }
                }

                // Focused-app indicator: small accent dot under the icon.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1
                    width: cell.app && cell.app.focused ? 8 * root.s : 0
                    height: 2 * root.s
                    radius: 1
                    color: QsSingletons.Flags.barAppIconTint ? root.theme.cream : root.theme.onGlow
                    visible: width > 0
                    Behavior on width { NumberAnimation { duration: 140 } }
                }

                MouseArea {
                    id: cellArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: QsServices.RunningApps.focus(cell.app.appId)
                }
            }
        }
    }
}

