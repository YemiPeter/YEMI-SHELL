// YEMI-Shell: rosa's island Home in the NotchBar design (docs/ISLAND-DASHBOARD.md), step 1: the top row.
//   Left:  the tab row on a slightly lighter capsule; the selected tab (Home) shows its name in a pill.
//   Right: the battery pill, the Settings button (opens the Settings window) and the reveal arrow
//          (step 2 makes it reveal more buttons).
// The body below the row is empty until steps 3 to 5 fill it. Rosa's dashboard (IslandDashboard.qml,
// patched by qi/tools/qi-yemi.py) loads this as its page 0 while Flags.islandDashboard is on.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import "notchhome.js" as NH

Item {
    id: root

    // The Settings window took over: rosa closes the dashboard.
    signal settingsRequested()

    property real u: 1
    readonly property real rowH: NH.px(NH.HEADER, u)
    property string activeTab: "home"

    readonly property color capsule: "#141416"
    readonly property color selected: "#2a2a2e"
    readonly property color iconGrey: "#9b9ba1"
    readonly property string font: "Inter"

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!battery && battery.isLaptopBattery

    component Glyph: Shape {
        id: glyph
        property string name
        property color tint: "white"
        property real size: 14
        width: size
        height: size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: glyph.tint
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            PathSvg { path: NH.ICONS[glyph.name] || "" }
        }
    }

    component RoundButton: Rectangle {
        id: button
        property string icon
        property string name
        signal activated()
        objectName: name
        height: root.rowH
        width: height
        radius: height / 2
        color: hover.hovered ? root.selected : root.capsule
        Behavior on color { ColorAnimation { duration: 140 } }
        Glyph {
            anchors.centerIn: parent
            name: button.icon
            size: NH.px(14, root.u)
            tint: hover.hovered ? "white" : root.iconGrey
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: button.activated() }
    }

    // ---- Top row --------------------------------------------------------------------------
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.rowH

        // Tabs (left). Only Home for now; more come with later steps.
        Rectangle {
            objectName: "notchTabs"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: root.rowH
            width: tabRow.implicitWidth + 2 * NH.px(3, root.u)
            radius: height / 2
            color: root.capsule

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: NH.px(4, root.u)

                Rectangle {
                    objectName: "notchTabHome"
                    height: root.rowH - 2 * NH.px(3, root.u)
                    width: homeRow.implicitWidth + 2 * NH.px(11, root.u)
                    radius: height / 2
                    color: root.activeTab === "home" ? root.selected : "transparent"
                    Row {
                        id: homeRow
                        anchors.centerIn: parent
                        spacing: NH.px(6, root.u)
                        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "home"; size: NH.px(14, root.u) }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Home"
                            color: "white"
                            font.family: root.font
                            font.pixelSize: NH.px(12.5, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                    TapHandler { onTapped: root.activeTab = "home" }
                }
            }
        }

        // Check buttons (right): battery pill, Settings, reveal arrow.
        Row {
            objectName: "notchChecks"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: NH.px(6, root.u)

            Rectangle {
                objectName: "notchBattery"
                visible: root.hasBattery
                height: root.rowH
                width: batteryRow.implicitWidth + 2 * NH.px(11, root.u)
                radius: height / 2
                color: root.capsule
                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: NH.px(6, root.u)
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: NH.px(21, root.u)
                        height: NH.px(11, root.u)
                        Rectangle {
                            id: cell
                            width: parent.width - NH.px(2, root.u)
                            height: parent.height
                            radius: NH.px(3, root.u)
                            color: "transparent"
                            border.width: Math.max(1, NH.px(1.2, root.u))
                            border.color: root.iconGrey
                            Rectangle {
                                readonly property real level: root.hasBattery ? Math.max(0, Math.min(1, root.battery.percentage > 1 ? root.battery.percentage / 100 : root.battery.percentage)) : 0
                                x: NH.px(2, root.u)
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height - NH.px(4, root.u)
                                width: Math.max(0, (parent.width - NH.px(4, root.u)) * level)
                                radius: NH.px(1.5, root.u)
                                color: root.hasBattery && root.battery.state === UPowerDeviceState.Charging ? "#4ade80" : (level <= 0.15 ? "#f87171" : "white")
                            }
                        }
                        Rectangle {
                            anchors.left: cell.right
                            anchors.leftMargin: NH.px(0.5, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            width: NH.px(1.5, root.u)
                            height: NH.px(4, root.u)
                            radius: width / 2
                            color: root.iconGrey
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: NH.batteryLabel(root.hasBattery, root.hasBattery ? root.battery.percentage : 0)
                        color: "white"
                        font.family: root.font
                        font.pixelSize: NH.px(12, root.u)
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Settings: opens the Settings window (the shell's settings overview), not a card.
            RoundButton {
                name: "notchSettings"
                icon: "settings"
                onActivated: {
                    Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh"]);
                    root.settingsRequested();
                }
            }

            // Reveal arrow: step 2 makes it (and the cursor coming near) slide out more buttons.
            RoundButton { name: "notchReveal"; icon: "chevronLeft" }
        }
    }

    // ---- Body: empty in step 1 ------------------------------------------------------------
    Item {
        objectName: "notchBody"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: NH.px(14, root.u)
        anchors.bottom: parent.bottom
    }
}
