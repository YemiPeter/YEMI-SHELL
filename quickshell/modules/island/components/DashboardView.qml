import QtQuick
import Quickshell
import "../services"
import "../theme"
import "../lib/dashboard.js" as Dash

// The island dashboard (docs/ISLAND-DASHBOARD.md), step 1: the top row only.
//   Left:  the tab row on a slightly lighter capsule; the selected tab (Home) shows its name in a pill.
//   Right: the battery pill, the Settings button (opens the Settings window) and the reveal arrow
//          (step 2 makes it reveal more buttons).
// The body below the row is empty until steps 3 to 5 fill it.
Item {
    id: root

    // Asks the island to close (the Settings window took over).
    signal closeRequested()

    readonly property real u: Theme.u
    readonly property real rowH: Dash.px(Dash.HEADER, u)
    property string activeTab: "home"

    readonly property color capsule: "#141416"
    readonly property color selected: "#2a2a2e"
    readonly property color iconGrey: "#9b9ba1"

    // ---- Top row --------------------------------------------------------------------------
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.rowH

        // Tabs (left). Only Home for now; more come with later steps.
        Rectangle {
            id: tabs
            objectName: "dashboardTabs"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: root.rowH
            width: tabRow.implicitWidth + 2 * Dash.px(3, root.u)
            radius: height / 2
            color: root.capsule

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: Dash.px(4, root.u)

                // Home: the selected tab, icon and name in a lighter pill.
                Rectangle {
                    objectName: "dashboardTabHome"
                    height: root.rowH - 2 * Dash.px(3, root.u)
                    width: homeRow.implicitWidth + 2 * Dash.px(11, root.u)
                    radius: height / 2
                    color: root.activeTab === "home" ? root.selected : "transparent"

                    Row {
                        id: homeRow
                        anchors.centerIn: parent
                        spacing: Dash.px(6, root.u)
                        LineIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "home"
                            size: Dash.px(14, root.u)
                            color: "white"
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Home"
                            color: "white"
                            font.family: Theme.fontFamily
                            font.pixelSize: Dash.px(12.5, root.u)
                            font.weight: Font.DemiBold
                        }
                    }
                    TapHandler { onTapped: root.activeTab = "home" }
                }
            }
        }

        // Check buttons (right): battery pill, Settings, reveal arrow.
        Row {
            id: checks
            objectName: "dashboardChecks"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Dash.px(6, root.u)

            // Battery pill: a small battery glyph and the percentage.
            Rectangle {
                objectName: "dashboardBattery"
                visible: Battery.available
                height: root.rowH
                width: batteryRow.implicitWidth + 2 * Dash.px(11, root.u)
                radius: height / 2
                color: root.capsule

                Row {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: Dash.px(6, root.u)

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Dash.px(21, root.u)
                        height: Dash.px(11, root.u)
                        Rectangle {
                            id: shell
                            width: parent.width - Dash.px(2, root.u)
                            height: parent.height
                            radius: Dash.px(3, root.u)
                            color: "transparent"
                            border.width: Math.max(1, Dash.px(1.2, root.u))
                            border.color: root.iconGrey
                            Rectangle {
                                x: Dash.px(2, root.u)
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height - Dash.px(4, root.u)
                                width: Math.max(0, (parent.width - Dash.px(4, root.u)) * Battery.percent / 100)
                                radius: Dash.px(1.5, root.u)
                                color: Battery.charging ? "#4ade80" : (Battery.percent <= 15 ? "#f87171" : "white")
                            }
                        }
                        Rectangle {
                            anchors.left: shell.right
                            anchors.leftMargin: Dash.px(0.5, root.u)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Dash.px(1.5, root.u)
                            height: Dash.px(4, root.u)
                            radius: width / 2
                            color: root.iconGrey
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Dash.batteryLabel(Battery.available, Battery.percent)
                        color: "white"
                        font.family: Theme.fontFamily
                        font.pixelSize: Dash.px(12, root.u)
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Settings: opens the Settings window (the shell's settings overview), not a card.
            Rectangle {
                objectName: "dashboardSettings"
                height: root.rowH
                width: height
                radius: height / 2
                color: settingsHover.hovered ? root.selected : root.capsule
                Behavior on color { ColorAnimation { duration: 140 } }
                LineIcon {
                    anchors.centerIn: parent
                    name: "settings"
                    size: Dash.px(14, root.u)
                    color: settingsHover.hovered ? "white" : root.iconGrey
                }
                HoverHandler { id: settingsHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh"]);
                        root.closeRequested();
                    }
                }
            }

            // Reveal arrow: step 2 makes it (and the cursor coming near) slide out more buttons.
            Rectangle {
                objectName: "dashboardReveal"
                height: root.rowH
                width: height
                radius: height / 2
                color: revealHover.hovered ? root.selected : root.capsule
                Behavior on color { ColorAnimation { duration: 140 } }
                LineIcon {
                    anchors.centerIn: parent
                    name: "chevronLeft"
                    size: Dash.px(14, root.u)
                    color: revealHover.hovered ? "white" : root.iconGrey
                }
                HoverHandler { id: revealHover }
            }
        }
    }

    // ---- Body: empty in step 1 ------------------------------------------------------------
    Item {
        id: body
        objectName: "dashboardBody"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Dash.px(14, root.u)
        anchors.bottom: parent.bottom
    }
}
