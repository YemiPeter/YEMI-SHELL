// YEMI-Shell: the straw (level.js): a fluid in the strip with a front that leans and swings, bubbles in it, and a straw to the bot's mouth.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "level.js" as L

Item {
    id: st
    property Item host
    property color hue
    property real level: 0
    property real grow: 1
    property point mouth
    readonly property bool still: host.still
    readonly property real front: 4.5 + (width - 9) * level * grow
    readonly property real push: still ? 0 : L.lean(host.speed, host.dir, host.since, width - front - 4)
    readonly property bool working: !still && host.dir !== 0 && host.since < L.BUSY && host.leave < 0

    Item {
        anchors.fill: parent; clip: true
        Shape {
            objectName: "levelFluid"
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; visible: st.level > 0.004
            ShapePath {
                strokeColor: "transparent"; strokeWidth: -1
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: Math.max(8, st.front); y2: 0; GradientStop { position: 0; color: Qt.darker(st.hue, 1.5) } GradientStop { position: 1; color: st.hue } }
                startX: 4.5; startY: 0
                PathLine { x: st.front - st.push; y: 0 }
                PathCubic { control1X: st.front + 5 - st.push * 0.2; control1Y: 1; control2X: st.front + 5 + st.push * 0.5; control2Y: 8; x: st.front + st.push * 0.9; y: 9 }
                PathLine { x: 4.5; y: 9 }
                PathArc { x: 4.5; y: 0; radiusX: 4.5; radiusY: 4.5 }
            }
        }
        Rectangle { x: 5; y: 1.6; height: 1.5; radius: 0.75; width: Math.max(0, st.front - 12); color: "#59ffffff" }
        Repeater {
            model: st.still ? 0 : 7
            Rectangle { required property int index; readonly property var b: L.bubble(index, st.host.t, st.level)
                x: b.p * (st.front - 2); y: b.y; width: b.size; height: width; radius: width / 2; color: "#ffffff"; opacity: b.seen }
        }
        Repeater {
            model: st.working && st.host.dir < 0 && st.host.actor ? 6 : 0
            Rectangle { required property int index; readonly property var q: L.air(index, st.host.t, st.host.dir, st.host.since); visible: !!q
                x: q ? L.mix(st.width - 2, st.front + 4, q.p) : 0; y: q ? 4.5 - height / 2 + q.y : 0; width: q ? q.size : 0; height: width; radius: width / 2
                color: "transparent"; border.width: 0.8; border.color: "#cfe0ea"; opacity: q ? q.seen : 0 }
        }
    }
    Shape {                                    // the straw; what runs through it when it drinks
        objectName: "levelStraw"
        visible: st.host.actor; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; opacity: st.grow
        ShapePath { strokeColor: QsSingletons.Look.text; strokeWidth: 2.2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            startX: st.width - 2; startY: 4.5; PathQuad { controlX: st.width + 9; controlY: 4.5; x: st.mouth.x; y: st.mouth.y } }
        ShapePath { strokeColor: st.working && st.host.dir > 0 ? st.hue : "transparent"; strokeWidth: 1.1; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [4, 3]; dashOffset: st.working ? -st.host.t * 30 : 0
            startX: st.width - 2; startY: 4.5; PathQuad { controlX: st.width + 9; controlY: 4.5; x: st.mouth.x; y: st.mouth.y } }
    }
}
