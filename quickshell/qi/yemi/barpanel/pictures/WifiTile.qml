// YEMI-Shell: the Wi-Fi button's picture (docs/BAR.md): a small radar; its beam turns and lights two dots, rings run out of
// the middle. Wi-Fi off: the rings and the middle only.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../motion.js" as M
import "../barpanel.js" as P

Item {
    id: s
    property var model
    property real t: 0
    property bool moving: true
    readonly property bool on: !!(model && model.wifiOn)
    readonly property var lk: QsSingletons.Look
    readonly property color pale: lk.accentPale
    readonly property real turn: M.phase(t, 3.6) * 360
    Sweep { x: 62; y: -14; r: 56; turn: s.turn; part: 0.3; color: Qt.rgba(s.lk.accent.r, s.lk.accent.g, s.lk.accent.b, 0.6); visible: s.on }
    Repeater { model: [22, 39, 56]; Ring { required property real modelData; cx: 118; cy: 42; r: modelData; border.color: Qt.rgba(s.pale.r, s.pale.g, s.pale.b, 0.3) } }
    Repeater {
        model: 2
        Ring { required property int index; readonly property var w: M.wave(M.phase(s.t, 2.8, index / 2))
               visible: s.on; cx: 118; cy: 42; r: 56; line: 2; border.color: s.lk.accent; scale: w.scale; opacity: w.opacity }
    }
    Repeater {
        model: [{ x: 146, y: 24, deg: -32.7 }, { x: 88, y: 64, deg: 143.7 }]
        Rectangle { required property var modelData; x: modelData.x - 8; y: modelData.y - 8; width: 16; height: 16; radius: 8
                    color: Qt.rgba(s.lk.accent.r, s.lk.accent.g, s.lk.accent.b, 0.25); scale: s.on ? P.ping(s.turn, modelData.deg) : 1
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: s.pale } }
    }
    Rectangle { x: 102; y: 26; width: 32; height: 32; radius: 16; color: s.lk.accent; WifiMark { objectName: "tileWifi"; anchors.centerIn: parent; size: 18; ink: s.lk.accentInk; bars: s.model ? s.model.wifiBars : 3; crossed: !s.on; moving: s.moving } }
}
