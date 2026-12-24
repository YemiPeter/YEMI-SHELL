// YEMI-Shell: the owner's bar battery (modules/bar/components/Battery.qml, "Samsung-style") for the
// island, driven by values instead of the live battery (owner, 2026-12-24: "take it from my main pill
// design"). The same drawing and motion:
//   - a 20 x 12 outline battery with a nub, its fill in cream (amber at 25 %, red at 15 %);
//   - plugged in: all teal, a shine sweeping through the fill and a bolt that pulses while charging,
//     still when full;
//   - `expanded` (the moment of plugging in): a 52 x 20 teal pill a liquid pours into, a shine sweeping
//     across, the percentage in the middle; it springs open with a little bounce.
import QtQuick
import "../../../singletons" as QsSingletons
import "notchpower.js" as P

Item {
    id: root
    property real level: 0.5          // 0..1
    property bool plugged: false
    property bool charging: false
    property bool full: false
    property bool expanded: false

    readonly property int pct: Math.round(level * 100)
    readonly property string tone: P.batteryTone(pct, plugged)
    readonly property color cream: QsSingletons.Theme.cream
    readonly property color normalColor: tone === "red" ? P.RED : tone === "amber" ? P.AMBER
                                       : Qt.rgba(cream.r, cream.g, cream.b, pct >= 60 ? 0.7 : 0.6)
    readonly property color ink: plugged ? P.TEAL : normalColor

    implicitWidth: box.width
    implicitHeight: 24
    onExpandedChanged: if (expanded) pour.restart()

    Item {
        id: box
        anchors.centerIn: parent
        width: root.expanded ? pill.width : compact.width
        height: 24
        Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

        // the small battery
        Item {
            id: compact
            objectName: "notchBatteryCompact"
            anchors.centerIn: parent
            width: 22; height: 14
            opacity: root.expanded ? 0 : 1
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Rectangle {
                id: body
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 12; radius: 3
                color: "transparent"
                border.width: 1.5; border.color: root.ink
                Behavior on border.color { ColorAnimation { duration: 300 } }
                Rectangle {
                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                    anchors.margins: 2.5
                    width: Math.max(0, (parent.width - 5) * Math.min(1, root.level))
                    radius: 1.5
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.darker(root.ink, 1.1) }
                        GradientStop { position: 1.0; color: root.ink }
                    }
                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    Rectangle {   // the charging shine
                        id: shine
                        visible: root.charging && !root.expanded
                        anchors.fill: parent; radius: parent.radius
                        property real at: 0
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: shine.at - 0.3; color: "transparent" }
                            GradientStop { position: shine.at; color: Qt.rgba(1, 1, 1, 0.5) }
                            GradientStop { position: shine.at + 0.3; color: "transparent" }
                        }
                        SequentialAnimation on at {
                            running: shine.visible
                            loops: Animation.Infinite
                            NumberAnimation { from: -0.3; to: 1.3; duration: 1200; easing.type: Easing.InOutSine }
                            PauseAnimation { duration: 400 }
                        }
                    }
                }
            }
            Rectangle {   // the nub
                anchors.left: body.right; anchors.leftMargin: -1; anchors.verticalCenter: parent.verticalCenter
                width: 3; height: 5; radius: 1.5
                color: root.ink
                Behavior on color { ColorAnimation { duration: 300 } }
            }
            Text {   // the bolt
                visible: root.plugged
                anchors.centerIn: body
                text: "󱐋"
                font.family: "Material Design Icons, sans-serif"
                font.pixelSize: 9
                color: root.pct > 50 ? "#000000" : "#ffffff"
                opacity: 0.9
                SequentialAnimation on scale {
                    running: root.charging && !root.expanded
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.2; duration: 400; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 400; easing.type: Easing.InCubic }
                }
            }
        }

        // the moment of plugging in: the liquid pill
        Rectangle {
            id: pill
            objectName: "notchBatteryPill"
            anchors.centerIn: parent
            width: 52; height: 20; radius: 10
            opacity: root.expanded ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 250 } }
            color: Qt.rgba(0.1, 0.1, 0.12, 1)
            border.width: 1.5; border.color: P.TEAL
            Rectangle {
                id: liquid
                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                anchors.margins: 2
                width: 0
                radius: parent.radius - 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.darker(P.TEAL, 1.1) }
                    GradientStop { position: 1.0; color: P.TEAL }
                }
                NumberAnimation {
                    id: pour
                    target: liquid; property: "width"
                    from: 0; to: (pill.width - 4) * Math.min(1, root.level)
                    duration: 400; easing.type: Easing.OutCubic
                }
                Rectangle {
                    id: liquidShine
                    anchors.fill: parent; radius: parent.radius
                    property real at: 0
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: liquidShine.at - 0.2; color: "transparent" }
                        GradientStop { position: liquidShine.at; color: Qt.rgba(1, 1, 1, 0.4) }
                        GradientStop { position: liquidShine.at + 0.2; color: "transparent" }
                    }
                    SequentialAnimation on at {
                        running: root.expanded
                        loops: Animation.Infinite
                        NumberAnimation { from: -0.2; to: 1.2; duration: 1000 }
                        PauseAnimation { duration: 500 }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                text: root.pct + "%"
                font.family: QsSingletons.Theme.font
                font.pixelSize: 11; font.weight: Font.Bold
                color: "#ffffff"
            }
        }
    }
}
