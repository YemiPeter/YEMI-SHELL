// YEMI-Shell: behind the resting island while the laptop runs hot, look "embers" (owner, 2026-12-26): heat glowing up
// from the bottom edge and sparks rising at the two sides, clear of the clock; higher and more of them when very hot.
// It sits in rosa's island clip (patch rosawinheat), so it takes the island's shape. Stepped 20 times a second.
import QtQuick
import "notchrest.js" as R

Item {
    id: hb
    property real temp: 0
    readonly property bool very: R.veryHot(temp)
    property real time: 0
    Timer { interval: 50; repeat: true; running: hb.visible; onTriggered: hb.time += 0.05 }
    Rectangle {
        objectName: "heatGlow"
        anchors.bottom: parent.bottom
        width: parent.width
        height: hb.height * (hb.very ? 0.95 : 0.65)
        Behavior on height { NumberAnimation { duration: 800; easing.type: Easing.InOutSine } }
        opacity: 0.86 + 0.14 * Math.sin(hb.time * 2.4)
        gradient: Gradient { GradientStop { position: 0; color: "#00f76707" } GradientStop { position: 1; color: hb.very ? "#c8f03e3e" : "#c0f76707" } }
    }
    Repeater { model: hb.very ? 14 : 8
        Rectangle { required property int index
            readonly property real t: (index * 0.137 + hb.time / (1.6 + (index % 5) * 0.35)) % 1
            readonly property real lane: (index % 2 ? 0.78 : 0.02) + 0.2 * ((index * 0.37) % 1)
            objectName: "heatSpark"
            width: 1.6 + (index % 3) * 0.7; height: width; radius: width / 2
            color: index % 3 ? "#ffd8a8" : "#ffc078"
            x: lane * hb.width + 2 * Math.sin(t * 7 + index)
            y: hb.height - 2 - t * hb.height * (hb.very ? 0.95 : 0.7)
            opacity: Math.min(1, t * 6) * (1 - t) } }
}
