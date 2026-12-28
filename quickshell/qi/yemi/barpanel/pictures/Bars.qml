// YEMI-Shell: the sound as standing bars (docs/BAR.md): lit up to the volume, the lit ones bouncing; muted, none does.
import QtQuick
import "../../../../singletons" as QsSingletons
import "../motion.js" as M

Item {
    id: s
    property var bars: []                     // barpanel.js bars()
    property real size: 1                     // of the card's
    property real level: 0
    property bool quiet: false
    property real t: 0
    readonly property var lk: QsSingletons.Look
    Repeater {
        model: s.bars
        Rectangle {
            id: b
            required property var modelData
            required property int index
            readonly property bool hot: !s.quiet && modelData.f <= s.level
            width: 4; radius: 2; height: Math.round((8 + 68 * modelData.h) * s.size)
            x: index * (s.width - 4) / Math.max(1, s.bars.length - 1); y: s.height - height
            color: hot ? s.lk.accent : Qt.rgba(s.lk.accent.r, s.lk.accent.g, s.lk.accent.b, 0.24)
            Behavior on color { ColorAnimation { duration: 160 } }
            transform: Scale { origin.y: b.height; yScale: b.hot ? M.dip(s.t, b.modelData.ms, b.modelData.start) : 1 }
        }
    }
}
