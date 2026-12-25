// YEMI-Shell: rain falling straight down across the Weather page's sky card (owner, 2026-12-25: "if it's raining, it shows
// a raining kind of animation"). Rosa's rain sky refracts a backdrop picture that is missing here
// (docs/NOT-DONE.md), so its drops are faint; these thin streaks fall over it, clipped to the
// card's rounded corners. `count` streaks, each with its own speed, length and place, so it never repeats
// in step. Stops when hidden.
import QtQuick
import Quickshell.Widgets
import "../islandstyle.js" as ST

ClippingRectangle {
    id: rain
    property int count: 26
    property real u: 1
    radius: ST.R.card * u
    color: "transparent"
    readonly property bool running: visible && width > 0

    Repeater {
        model: rain.count
        Rectangle {
            id: drop
            required property int index
            // a fixed spread per streak (no random: the same rain each time it opens)
            readonly property real r1: ((index * 73) % 100) / 100
            readonly property real r2: ((index * 37 + 11) % 100) / 100
            width: 1.4 * rain.u
            height: (14 + 16 * r2) * rain.u
            radius: width / 2
            opacity: 0.35 + 0.4 * r2
            gradient: Gradient {
                GradientStop { position: 0; color: "#00cfe8ff" }
                GradientStop { position: 1; color: "#e6cfe8ff" }
            }
            x: rain.width * (r1 * 1.2 - 0.1)
            NumberAnimation on y {
                running: rain.running
                loops: Animation.Infinite
                from: -drop.height - rain.height * drop.r2
                to: rain.height + drop.height
                duration: 520 + 380 * (1 - drop.r2) + 120 * drop.r1
            }
        }
    }
}
