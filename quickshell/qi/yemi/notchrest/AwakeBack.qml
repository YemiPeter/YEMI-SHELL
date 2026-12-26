// YEMI-Shell: behind the resting island while Stay awake is on, look "coffee" (owner, 2026-12-26): the island is the cup,
// full when it stays on until turned off, draining as the chosen time runs out. Stay awake can be on for hours, so the
// surface and the bubbles move in small steps on a timer, never on every frame. It sits in rosa's island clip (patch
// rosawinawake), so it takes the island's shape.
import QtQuick
import QtQuick.Shapes
import "notchrest.js" as R

Item {
    id: ab
    property real level: 1
    property int step: 0
    readonly property real lv: Math.max(0.08, Math.min(0.92, level))
    Timer { interval: 125; repeat: true; running: ab.visible; onTriggered: ab.step = (ab.step + 1) % 7200 }
    function crest() {
        var o = [], y0 = ab.height * (1 - ab.lv) + 1, ph = ab.step * 0.11;
        for (var x = -4; x <= ab.width + 8; x += 5) o.push(Qt.point(x, y0 + 1.7 * Math.sin(x / 19 + ph) + 0.6 * Math.sin(x / 8 - ph * 1.6)));
        return o;
    }
    readonly property var line: visible ? crest() : []
    function body(l) { return l.length ? l.concat([Qt.point(ab.width + 8, ab.height + 2), Qt.point(-4, ab.height + 2), l[0]]) : l; }
    Shape { objectName: "awakeCoffee"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: ab.height; GradientStop { position: 0; color: "#a56a3c" } GradientStop { position: 1; color: "#3f2414" } }
            PathPolyline { path: ab.body(ab.line) } }
        ShapePath { strokeColor: "#b98352"; strokeWidth: 1.6; fillColor: "transparent"; PathPolyline { path: ab.line } } }
    // bubbles at the two sides, clear of the clock
    Repeater { model: 6
        Rectangle { required property int index
            readonly property real t: ((ab.step * (0.011 + index * 0.0013)) + index * 0.29) % 1
            width: [4, 3, 2.5, 3.5, 3, 2.5][index]; height: width; radius: width / 2
            color: "transparent"; border.width: 1; border.color: "#c0f1c791"
            x: [0.06, 0.12, 0.17, 0.84, 0.9, 0.95][index] * ab.width
            y: ab.height - 3 - t * Math.max(0, ab.height * ab.lv - 8)
            opacity: t > 0.85 ? (1 - t) / 0.15 : Math.min(1, t * 5) } }
}
