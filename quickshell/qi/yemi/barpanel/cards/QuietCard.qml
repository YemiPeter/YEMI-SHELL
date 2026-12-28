// YEMI-Shell: the Do not disturb card of the bar's controls (docs/BAR.md): dusk, and at night the moon comes down among twinkling
// stars; how many notifications it holds back; its four levels (qi/yemi/dnd/dndlevels.js).
import QtQuick
import Quickshell.Widgets
import "../../../../singletons" as QsSingletons
import "../../dnd/dndlevels.js" as D
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P
import "../motion.js" as M

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var lk: QsSingletons.Look
    readonly property bool on: model.quietOn
    width: P.INNER; spacing: P.GAP

    Part {
        from: c.from; moving: c.moving
        ClippingRectangle {
            width: c.width; height: 150; radius: 20; color: "transparent"
            Fill { anchors.fill: parent; from: "#2d6480"; to: "#5f8fa3" }
            Fill { anchors.fill: parent; from: "#0a1330"; to: "#1d3a5c"; opacity: c.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600 } } }
            Pictures.Stars { anchors.fill: parent; stars: P.SKY; glow: true; t: c.t; opacity: c.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 600 } } }
            Pictures.Moon { x: parent.width - 76; y: c.on ? 26 : -64; size: 46; t: c.t; Behavior on y { enabled: c.moving; NumberAnimation { duration: 700; easing.type: Easing.BezierSpline; easing.bezierCurve: M.MOVE } } }
            Column { x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; width: parent.width - 36; spacing: 4
                Word { objectName: "quietName"; width: parent.width; size: 22; text: c.on ? D.level(c.model.level).name : "Off" }
                Word { objectName: "quietLine"; width: parent.width; size: 13; strong: false; text: P.quietLine(c.on, c.model.held) } }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Plate {
            width: c.width; height: levels.height + 10
            Column {
                id: levels
                x: 5; y: 5; width: parent.width - 10; spacing: 4
                Repeater {
                    model: D.LEVELS
                    Tap {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property color ink: checked ? c.lk.accentInk : c.lk.text
                        objectName: "quiet-" + modelData.key
                        width: levels.width; height: 52; corner: 16; moving: c.moving
                        checked: c.on && c.model.level === modelData.key
                        label: modelData.name + ". " + modelData.line
                        onTapped: c.model.setLevel(modelData.key)
                        Rectangle { anchors.fill: parent; radius: 16; color: row.checked ? c.lk.accent : row.hovered ? c.lk.well : "transparent"; Behavior on color { ColorAnimation { duration: 200 } } }
                        Repeater { model: 4; Rectangle { required property int index; x: 12 + index * 6; width: 4; height: 6 + index * 4; y: 35 - height; radius: 2; color: row.ink; opacity: index <= row.index ? 1 : 0.28 } }
                        Column { x: 46; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                            Word { width: parent.width; text: row.modelData.name; color: row.ink } Word { width: parent.width; size: 12; strong: false; text: row.modelData.line; color: row.checked ? row.ink : c.lk.textSoft } }
                    }
                }
            }
        }
    }
}
