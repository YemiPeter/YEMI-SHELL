// YEMI-Shell: the Log out bar's liquid (owner, 2026-12-26: "do more on the logout"): pink liquid pushing along
// the bar with a rounded, wobbling front (a soft lighter layer racing just ahead of it), a glossy shine along its
// top, bubbles riding along inside, a few droplets dancing at the front, and a flash when it fills. Put it inside
// a clipping, rounded parent. `front` is where the liquid's tip is (the arrow rides on it).
import QtQuick
import QtQuick.Shapes
import "notchcontrols.js" as N

Item {
    id: po
    property real level: 0
    property color c0: "#ffb3cf"
    property color c1: "#d6336c"
    property real bulge: 16
    property real wobble: 3
    property real phase: 0
    readonly property bool moving: level > 0.001 && level < 0.999 && visible
    readonly property real front: Math.max(0, Math.min(width, N.clamp01(level) * (width + bulge) - bulge + bulge))
    NumberAnimation on phase { running: po.moving; from: 0; to: 2 * Math.PI; duration: 900; loops: Animation.Infinite }
    function flash() { shine.restart() }

    component Body: Shape {
        id: bd
        property real lead: 0          // how far ahead of the main body this layer runs
        property real strength: 1
        property real shift: 0
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: po.level > 0.001
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: po.width; y2: 0
                GradientStop { position: 0; color: Qt.alpha(po.c1, bd.strength) }
                GradientStop { position: 1; color: Qt.alpha(po.c0, bd.strength) } }
            PathPolyline {
                path: {
                    var l = Math.min(1, po.level + (po.level < 1 ? bd.lead / Math.max(1, po.width) : 0));
                    var p = N.pour(po.width, po.height, l, po.phase + bd.shift, po.bulge, po.wobble);
                    var out = p.map(q => Qt.point(q.x, q.y)); out.push(out[0]); return out;
                }
            }
        }
    }
    Body { lead: 9; strength: 0.35; shift: 1.9 }   // the soft edge racing ahead
    Body { lead: 0; strength: 0.95 }

    // the shine along the top of the liquid
    Rectangle {
        visible: po.level > 0.02
        x: 6; y: po.height * 0.14; height: po.height * 0.2; radius: height / 2
        width: Math.max(0, po.front - po.bulge * 0.9 - 10)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha("white", 0.0) }
            GradientStop { position: 0.35; color: Qt.alpha("white", 0.28) }
            GradientStop { position: 1; color: Qt.alpha("white", 0.05) } }
    }
    // bubbles riding along inside
    Repeater {
        model: 5
        Rectangle {
            required property int index
            property real t: 0
            readonly property real lane: [0.32, 0.62, 0.45, 0.75, 0.25][index]
            width: [4, 3, 5, 3.5, 2.5][index]; height: width; radius: width / 2
            color: Qt.alpha("white", 0.55)
            visible: po.level > 0.12
            x: t * Math.max(0, po.front - po.bulge - 8)
            y: lane * po.height - width / 2 + 2 * Math.sin(t * 9 + index)
            opacity: Math.sin(Math.PI * t)
            NumberAnimation on t { running: po.moving; from: 0; to: 1; duration: 700 + 180 * index; loops: Animation.Infinite }
        }
    }
    // droplets dancing just ahead of the front
    Repeater {
        model: 3
        Rectangle {
            required property int index
            width: [4, 3, 2.5][index]; height: width; radius: width / 2
            color: po.c0
            visible: po.moving && po.level > 0.05
            x: po.front + 3 + 4 * index + 2 * Math.sin(po.phase * 2 + index * 2)
            y: po.height * [0.36, 0.58, 0.47][index] + 3 * Math.cos(po.phase * 3 + index)
            opacity: 0.8 - 0.22 * index
        }
    }
    // the flash when it fills
    Rectangle { id: flashRect; anchors.fill: parent; color: "white"; opacity: 0 }
    SequentialAnimation { id: shine
        NumberAnimation { target: flashRect; property: "opacity"; to: 0.45; duration: 90 }
        NumberAnimation { target: flashRect; property: "opacity"; to: 0; duration: 380; easing.type: Easing.OutCubic } }
}
