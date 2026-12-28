// YEMI-Shell: the Quiet button's picture (docs/BAR.md): on, a night sky: twinkling stars, a dimming moon, now and then a
// shooting star; off, only a grey moon.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../motion.js" as M
import "../barpanel.js" as P

Item {
    id: s
    property var model
    property real t: 0
    readonly property bool on: !!(model && model.quietOn)
    Fill { anchors.fill: parent; from: "#0a1330"; to: "#1d3a5c"; opacity: s.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 400 } } }
    Stars { anchors.fill: parent; stars: P.TILE_SKY; t: s.t; opacity: s.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600 } } }
    Item {
        readonly property var w: M.shoot(M.phase(s.t, 4.2, 0.76))
        x: 6; y: 14; width: 34; height: 2; rotation: 24; transformOrigin: Item.Center; visible: s.on
        Rectangle { x: parent.w.x; width: 34; height: 2; radius: 1; opacity: parent.w.opacity
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#00f3f9fc" } GradientStop { position: 1; color: "#f3f9fc" } } }
    }
    Moon { x: s.width - 54; y: 16 - (s.on ? 4 * M.swing(s.t, 3.4) : 0); size: 36; t: s.t; on: s.on; color: s.on ? "#fff3c4" : QsSingletons.Look.textDim }
}
