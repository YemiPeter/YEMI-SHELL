// YEMI-Shell: the bouncy Wi-Fi icon (owner's pictures, 2026-12-28; docs/BAR.md): solid, in three parts. Connected, they spring up
// one after the other from the bottom; when the signal gets poor the outer ones bounce out and stay faint. `bars`: the lit ones
// (bar.js link); `crossed`: Wi-Fi is off.
import QtQuick
import QtQuick.Shapes
import "../bar/bar.js" as B

Item {
    id: w
    property real size: 18
    property color ink: "white"
    property int bars: 3
    property bool crossed: false
    property bool moving: true
    width: size; height: size

    component Band: Shape {
        id: b
        property int n: 0
        property bool faint: false            // no line round it: over itself it would be darker there
        property color color: "white"
        width: 24; height: 24; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: b.color; strokeWidth: b.faint ? -1 : 0.9; joinStyle: ShapePath.RoundJoin; fillColor: b.color; PathSvg { path: B.band(b.n, b.faint ? 0.4 : 0) } }
    }
    Item {
        width: 24; height: 24
        transform: [Translate { y: -1.5 }, Scale { xScale: w.size / 24; yScale: w.size / 24 }]      // the shape is flat: this puts its middle in the middle
        Item {
            width: 24; height: 24; opacity: 0.36
            Repeater { model: 3; Band { required property int index; n: index; faint: true; color: w.ink } }
        }
        Repeater {
            model: 3
            Band {
                id: part
                required property int index
                objectName: "wifiPart" + index
                n: index; color: w.ink
                readonly property alias spring: sp
                Spring { id: sp; on: w.bars > part.index; moving: w.moving; wait: on ? part.index * 110 : (2 - part.index) * 80 }
                visible: sp.value > 0.01
                transform: Scale { origin.x: 12; origin.y: B.FOOT; xScale: sp.value; yScale: sp.value }
            }
        }
    }
    Strike { objectName: "wifiStrike"; size: w.size; ink: w.ink; on: w.crossed; moving: w.moving }
}
