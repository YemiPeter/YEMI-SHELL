// YEMI-Shell: the island's Bluetooth strip (owner's design, 2026-12-24: design 1's look with design 2's
// detail). A device connecting or leaving: its icon, its name and "Connected" / "Disconnected" on the
// left; on the right the owner's bar battery (NotchBattery) and the %, or Left, Right and Case side by side
// for earbuds that report each part (a low one turns red). No battery reading: just the name. Leaving:
// the same strip in quiet grey. As it appears the icon slides in. Reads services/BtEvents.qml; rosa's pill
// shows it for "bt" flashes (patch rosabtstrip in qi/tools/qi-yemi.py).
import QtQuick
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../notchpower" as NotchPower
import "notchbt.js" as B

Item {
    id: strip
    objectName: "notchBtStrip"
    property bool active: false
    readonly property var dev: QsServices.BtEvents.last
    readonly property bool on: QsServices.BtEvents.lastOn
    readonly property color cream: QsSingletons.Theme.cream
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property bool hasParts: !!dev && dev.parts.length > 0

    function toneColor(v) { const t = B.tone(v); return t === "red" ? "#ef4444" : t === "amber" ? "#f59e0b" : strip.cream }

    // the icon slides in as the strip appears
    property real slide: 0
    onActiveChanged: if (active) { slide = 1; slideIn.restart() }
    NumberAnimation { id: slideIn; target: strip; property: "slide"; from: 1; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 }

    Row {
        id: left
        anchors.left: parent.left; anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9
        Text {
            objectName: "notchBtIcon"
            anchors.verticalCenter: parent.verticalCenter
            text: B.iconFor(strip.dev ? strip.dev.kind : "")
            font.family: "Material Design Icons"
            font.pixelSize: 17
            color: strip.on ? strip.accent : Qt.alpha(strip.cream, 0.35)
            transform: Translate { x: -14 * strip.slide }
            opacity: 1 - strip.slide
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text {
                objectName: "notchBtName"
                width: Math.min(implicitWidth, strip.width - (right.visible ? right.width : 0) - 60)
                elide: Text.ElideRight
                text: strip.dev ? strip.dev.name : ""
                color: strip.on ? strip.cream : "#8e8e93"
                font.family: QsSingletons.Theme.font
                font.pixelSize: 12; font.weight: Font.DemiBold
            }
            Text {
                objectName: "notchBtStatus"
                text: strip.on ? "Connected" : "Disconnected"
                color: strip.on ? "#8e8e93" : "#6b6b70"
                font.family: QsSingletons.Theme.font
                font.pixelSize: 10
            }
        }
    }

    Row {
        id: right
        objectName: "notchBtBattery"
        visible: strip.on && !!strip.dev && (strip.hasParts || strip.dev.battery >= 0)
        anchors.right: parent.right; anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Repeater {
            // earbud parts, or the one battery
            model: !strip.dev ? [] : strip.hasParts ? strip.dev.parts : [{ tag: "", level: strip.dev.battery }]
            Row {
                required property var modelData
                spacing: 4
                Text {
                    visible: modelData.tag !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.tag
                    color: "#8e8e93"
                    font.family: QsSingletons.Theme.font; font.pixelSize: 11
                }
                NotchPower.NotchBattery {
                    anchors.verticalCenter: parent.verticalCenter
                    level: modelData.level
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: B.pct(modelData.level)
                    color: strip.toneColor(modelData.level)
                    font.family: QsSingletons.Theme.font
                    font.pixelSize: 11; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                }
            }
        }
    }
}
