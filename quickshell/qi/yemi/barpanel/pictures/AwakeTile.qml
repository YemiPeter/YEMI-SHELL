// YEMI-Shell: the Stay awake button's picture (docs/BAR.md): on, the cup rocks and steams; off, it stands still and sleeps.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../motion.js" as M
import "../barpanel.js" as P

Item {
    id: s
    property var model
    property real t: 0
    readonly property bool on: !!(model && model.awakeOn)
    readonly property real rock: on ? M.swing(t, 2.6) : 0.5
    Cup { x: s.width - width - 12; y: 8 - (s.on ? 2 * s.rock : 0); size: 0.47; line: 6; steamLine: 6; saucer: false; t: s.t; on: s.on; waves: s.on
          transformOrigin: Item.Bottom; rotation: -3 + 6 * s.rock; fill: s.model ? P.cupFill(s.model.endless, s.model.minutes) : 0.5 }
    Repeater {
        model: s.on ? [] : [{ x: 98, y: 10, size: 15, start: 0 }, { x: 110, y: 2, size: 20, start: 0.35 }, { x: 90, y: 20, size: 12, start: 0.68 }]
        Word { required property var modelData; readonly property var w: M.note(M.phase(s.t, 3.4, modelData.start)); text: "z"; size: modelData.size; font.weight: Font.Bold; strong: false
               x: modelData.x + w.x; y: modelData.y + w.y; scale: w.scale; rotation: w.turn; opacity: 0.8 * w.opacity }
    }
}
