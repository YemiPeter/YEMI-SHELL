// YEMI-Shell: the Bluetooth button's picture (docs/BAR.md): the connected device floating, and music notes rising while
// headphones or a speaker are connected.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../motion.js" as M
import "../barpanel.js" as P
import "../../notchnet/notchnet.js" as N

Item {
    id: s
    property var model
    property real t: 0
    readonly property var device: model ? model.device : null
    Device { x: 92; y: 16; around: 56; size: 48; iconSize: 25; iconLine: 1.9; t: s.t; icon: s.device ? P.deviceIcon(N.kindWord(s.device.icon)) : "bluetooth"
             beat: s.model && s.model.btBusy ? 1.1 : s.device ? 3.4 : 0 }
    Repeater {
        model: s.model && s.model.headphones ? [{ x: 70, y: 40, sec: 3, start: 0 }, { x: 146, y: 46, sec: 2.6, start: 0.42 }, { x: 80, y: 58, sec: 3.4, start: 0.59 }] : []
        Icon { required property var modelData; readonly property var w: M.note(M.phase(s.t, modelData.sec, modelData.start))
               name: "note"; size: 14; line: 2.4; color: QsSingletons.Look.accentPale
               x: modelData.x + w.x; y: modelData.y + w.y; scale: w.scale; rotation: w.turn; opacity: w.opacity }
    }
}
