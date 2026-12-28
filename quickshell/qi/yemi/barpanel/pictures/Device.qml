// YEMI-Shell: a Bluetooth device floating in the middle of two pulses (docs/BAR.md): slow ones while something is connected,
// quick ones while it connects, none otherwise.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../motion.js" as M

Item {
    id: d
    property real t: 0
    property real size: 88                    // the round device
    property real around: 104                 // the pulses
    property string icon: "bluetooth"
    property real iconSize: 44
    property real iconLine: 1.7
    property real beat: 0                     // seconds a pulse takes; 0: none
    readonly property var lk: QsSingletons.Look
    width: around; height: around
    Repeater {
        model: 2
        Ring { required property int index; readonly property var w: M.ring(M.phase(d.t, d.beat || 1, index / 2))
               visible: d.beat > 0; cx: d.around / 2; cy: d.around / 2; r: d.around / 2; line: 2; border.color: d.lk.accent; scale: w.scale; opacity: w.opacity }
    }
    Rectangle {
        width: d.size; height: d.size; radius: d.size / 2; color: d.lk.lit
        x: (d.around - d.size) / 2; y: x - 4 * M.swing(d.t, 3.4)
        Icon { anchors.centerIn: parent; name: d.icon; size: d.iconSize; line: d.iconLine; color: d.lk.text }
    }
}
