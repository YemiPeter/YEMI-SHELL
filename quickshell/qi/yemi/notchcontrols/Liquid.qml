// YEMI-Shell: a liquid fill for the Power card's hold buttons (owner, 2026-12-26): two wave layers that slosh as
// they rise from the bottom ("up") or pour in from the left ("right"), with bubbles drifting up inside. The waves
// calm as it fills and stop when empty or full. Put it inside a clipping, rounded parent.
import QtQuick
import QtQuick.Shapes
import "notchcontrols.js" as N

Item {
    id: lq
    property real level: 0
    property string dir: "up"
    property color c0: "#ff8787"      // the light end of the liquid
    property color c1: "#e03131"      // its deep end
    property real amp: 5
    property real phase: 0
    readonly property bool moving: level > 0.001 && level < 0.999 && visible
    NumberAnimation on phase { running: lq.moving; from: 0; to: 2 * Math.PI; duration: 1100; loops: Animation.Infinite }

    component Wave: Shape {
        id: wv
        property real shift: 0
        property real scaleAmp: 1
        property real strength: 1
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: lq.level > 0.001
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: lq.dir === "right" ? 0 : lq.height; x2: lq.dir === "right" ? lq.width : 0; y2: 0
                GradientStop { position: 0; color: Qt.alpha(lq.c1, wv.strength) }
                GradientStop { position: 1; color: Qt.alpha(lq.c0, wv.strength) } }
            PathPolyline {
                path: {
                    var p = N.liquid(lq.width, lq.height, lq.level, lq.phase + wv.shift, lq.amp * wv.scaleAmp, lq.dir, 1.5);
                    var out = p.map(q => Qt.point(q.x, q.y));
                    out.push(out[0]);
                    return out;
                }
            }
        }
    }
    Wave { shift: 1.7; scaleAmp: 0.8; strength: 0.45 }     // the back wave, lighter, out of step
    Wave { shift: 0; scaleAmp: 1; strength: 0.9 }

    // bubbles drifting up through the liquid (only when it rises)
    Repeater {
        model: lq.dir === "up" ? 4 : 0
        Rectangle {
            required property int index
            readonly property real lane: [0.22, 0.47, 0.68, 0.84][index]
            readonly property real topY: lq.height * (1 - lq.level) + 8
            property real t: 0
            width: [5, 3.5, 4.5, 3][index]; height: width; radius: width / 2
            color: Qt.alpha("white", 0.45)
            visible: lq.level > 0.18
            x: lane * lq.width + 3 * Math.sin(t * 6 + index)
            y: lq.height - 6 - t * Math.max(0, lq.height - 6 - topY)
            opacity: 1 - t
            NumberAnimation on t { running: lq.moving; from: 0; to: 1; duration: 900 + 260 * index; loops: Animation.Infinite }
        }
    }
}
