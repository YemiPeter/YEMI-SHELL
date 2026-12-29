// YEMI-Shell: the side pill's face (E; owner, 2026-12-24): a tall black pill that fills from the bottom
// in the wallpaper's colour, the percentage at the top, the icon at the bottom. SidePill.qml puts it at
// the screen's edge; kept apart so tests can draw it.
import QtQuick
import "../../island-shelf"
import "../../../singletons" as QsSingletons
import "notchosd.js" as O

Item {
    id: pill
    objectName: "notchSidePillFace"
    property string channel: "sink"
    property real value: 0
    property bool muted: false
    width: 46; height: 196
    readonly property real level: Math.max(0, Math.min(1, pill.value))
    readonly property bool boost: pill.value > 1.004
    readonly property color cream: QsSingletons.Theme.cream


    Rectangle {   // the body
        anchors.fill: parent
        radius: width / 2
        color: QsSingletons.IslandTint.island
        border.width: 1; border.color: "#1fffffff"
        clip: true
        Rectangle {   // the fill, from the bottom
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 4
            height: Math.max(width, (parent.height - 8) * pill.level)
            radius: width / 2
            color: pill.boost ? QsSingletons.Theme.flameCore : QsSingletons.Theme.vermLit
            opacity: pill.muted ? 0.3 : (pill.level <= 0.001 ? 0 : 1)
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        Text {
            objectName: "notchSidePillValue"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 14
            text: pill.muted ? "Off" : O.pct(pill.value)
            color: pill.level > 0.88 && !pill.muted ? "#1a0d08" : pill.cream
            font.pixelSize: 11; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
        }
        SunGlyph {   // brightness: the sun shines brighter the higher it goes
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 12
            width: 20; height: 20
            visible: O.kindOf(pill.channel) === "light"
            level: pill.value
            tint: pill.level > 0.12 ? "#1a0d08" : pill.cream
            glow: "#fff3c4"
        }
        ShelfIcon {
            visible: O.kindOf(pill.channel) !== "light"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 14
            size: 17
            icon: O.icon(pill.channel, pill.value, pill.muted)
            color: pill.level > 0.12 && !pill.muted ? "#1a0d08" : pill.cream
        }
    }
}
