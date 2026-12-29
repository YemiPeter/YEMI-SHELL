// YEMI-Shell: the toss (level.js), the light one: a plain strip, and one drop for each press, a spark for the brightness, a note for the sound.
import QtQuick
import "level.js" as L

Item {
    id: ts
    property Item host
    property color hue
    property color pale
    property real level: 0
    property real grow: 1
    property real mouth: 0
    readonly property real front: width * level * grow
    readonly property bool lands: !host.still && host.dir > 0 && host.since > L.LAND && host.since < L.BUSY

    Rectangle {
        objectName: "levelFluid"
        width: Math.max(9, ts.front); height: 9; radius: 4.5; visible: ts.level > 0.004
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.darker(ts.hue, 1.5) } GradientStop { position: 1; color: ts.hue } }
    }
    Rectangle { visible: ts.lands; readonly property real p: (ts.host.since - L.LAND) / (L.BUSY - L.LAND); x: ts.front - 9; y: -4.5; width: 18; height: 18; radius: 9; color: ts.hue; opacity: 0.6 * (1 - p); scale: 0.6 + 0.5 * p }
    Repeater {
        model: ts.lands ? 6 : 0
        Rectangle { required property int index; readonly property var q: L.splash(index, ts.host.dir, ts.host.since); visible: !!q
            width: q ? q.size : 0; height: width; radius: width / 2; color: ts.pale; x: q ? ts.front + q.x - width / 2 : 0; y: q ? 4.5 + q.y - height / 2 : 0 }
    }
    Repeater {
        model: ts.host.drops.length
        Item { id: one
            required property int index
            objectName: "levelDrop"
            readonly property bool spark: ts.host.kind === "light"
            readonly property var q: L.drop(ts.host.drops[index], ts.host.t, ts.front, ts.mouth)
            readonly property color tone: index % 2 ? ts.hue : ts.pale
            visible: !!q; x: q ? q.x : 0; y: q ? 4.5 + q.y : 0; scale: q ? q.size : 1; rotation: q && spark ? q.turn : 0; width: 0; height: 0
            Rectangle { visible: one.spark; width: 12; height: 12; radius: 6; x: -6; y: -6; color: one.tone; opacity: 0.25 }
            Rectangle { visible: one.spark; width: 6; height: 6; radius: 3; x: -3; y: -3; color: one.tone }
            Rectangle { visible: !one.spark; x: -3.4; y: 0.6; width: 5; height: 3.8; radius: 1.9; rotation: -18; color: one.tone }
            Rectangle { visible: !one.spark; x: 0.4; y: -5; width: 1.3; height: 7; color: one.tone }
            Rectangle { visible: !one.spark; x: 0.4; y: -5; width: 4; height: 1.6; radius: 0.6; rotation: 22; transformOrigin: Item.Left; color: one.tone }
        }
    }
}
