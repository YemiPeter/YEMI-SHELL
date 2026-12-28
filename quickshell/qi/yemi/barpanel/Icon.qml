// YEMI-Shell: one of the panel's line icons (barpanel.js ICONS, drawn in a 24 x 24 box), at any size and colour.
import QtQuick
import QtQuick.Shapes
import "barpanel.js" as P

Item {
    id: ic
    property string name: "wifi"
    property real size: 20
    property real line: 2
    property color color: "white"
    property color fill: "transparent"
    property bool solid: false                // its filled parts too (barpanel.js SOLID)
    readonly property bool whole: !!P.WHOLE[name]
    width: size; height: size
    Shape {
        width: 24; height: 24
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: ic.size / 24; yScale: ic.size / 24 }
        ShapePath {
            strokeColor: ic.color; strokeWidth: ic.whole ? -1 : ic.line; fillColor: ic.fill
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: P.ICONS[ic.name] || "" }
        }
        ShapePath { strokeWidth: -1; fillColor: ic.solid || ic.whole ? ic.color : "transparent"; PathSvg { path: (ic.solid || ic.whole) && P.SOLID[ic.name] || "" } }
    }
}
