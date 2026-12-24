// YEMI-Shell: D, the island's volume and brightness strip (owner's pick, 2026-12-24). When the level
// changes from the keys or a device, the island morphs into a slim strip: the speaker (or sun, or mic)
// on the left, 16 steps that light one per key press in the wallpaper's colour (the owner's pill
// colours), the percentage in cream on the right. Past 100% the steps darken and the percentage turns
// the boost colour, as the owner's pill did. Muted: dim steps and "Muted". Replaces rosa's water card
// (IslandBody's osdCard; patch rosaosdstrip in qi/tools/qi-yemi.py).
import QtQuick
import qs.qi.rosa.services
import "../../island-shelf"
import "../../../singletons" as QsSingletons
import "notchosd.js" as O

Item {
    id: strip
    objectName: "notchOsdStrip"
    property string glyph: ""        // rosa hands these in; the strip draws its own
    property color tint: "white"

    readonly property string channel: Feedback.channel
    readonly property real value: Feedback.value
    readonly property bool muted: Feedback.flat
    readonly property var st: O.steps(value)
    readonly property color lit: st.boost ? QsSingletons.Theme.verm : QsSingletons.Theme.vermLit
    readonly property color cream: QsSingletons.Theme.cream

    ShelfIcon {
        id: icon
        anchors.left: parent.left; anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        icon: O.icon(strip.channel, strip.value, strip.muted)
        color: strip.muted ? Qt.alpha(strip.cream, 0.45) : strip.cream
    }

    Text {
        id: amount
        objectName: "notchOsdValue"
        anchors.right: parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 40; horizontalAlignment: Text.AlignRight
        text: strip.muted ? "Muted" : O.pct(strip.value)
        color: strip.muted ? Qt.alpha(strip.cream, 0.5) : strip.st.boost ? QsSingletons.Theme.flameCore : strip.cream
        Behavior on color { ColorAnimation { duration: 150 } }
        font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
    }

    Row {
        id: steps
        objectName: "notchOsdSteps"
        anchors.left: icon.right; anchors.leftMargin: 12
        anchors.right: amount.left; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        readonly property real stepW: (width - (O.STEPS - 1) * spacing) / O.STEPS
        Repeater {
            model: O.STEPS
            Rectangle {
                required property int index
                readonly property bool on: index < strip.st.lit
                width: steps.stepW; height: 14; radius: 3
                color: on ? strip.lit : Qt.alpha(strip.cream, 0.13)
                opacity: strip.muted && on ? 0.35 : 1
                // the newest step pops a little as it lights
                scale: on && index === strip.st.lit - 1 && !strip.muted ? 1.12 : 1
                Behavior on color { ColorAnimation { duration: 110 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
            }
        }
    }
}
