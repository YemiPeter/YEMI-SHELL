// YEMI-Shell: twinkling stars (docs/BAR.md): each fades to almost nothing and flares up again, in its own time.
import QtQuick
import QtQuick.Effects
import "../../../../singletons" as QsSingletons
import "../motion.js" as M

Item {
    id: s
    property var stars: []                    // barpanel.js SKY, TILE_SKY
    property real t: 0
    property bool glow: false
    Repeater {
        model: s.stars
        Rectangle {
            id: q
            required property var modelData
            readonly property var w: M.twinkle(M.phase(s.t, modelData.ms / 1000, modelData.start))
            x: modelData.x; y: modelData.y; width: modelData.s; height: modelData.s; radius: width / 2
            color: modelData.warm ? "#ffd27a" : QsSingletons.Look.text
            scale: w.scale; opacity: w.opacity
            RectangularShadow { visible: s.glow; anchors.fill: parent; z: -1; radius: parent.radius; blur: 10; color: q.color }
        }
    }
}
