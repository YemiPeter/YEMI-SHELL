// YEMI-Shell: the beam that turns round a radar (docs/BAR.md). `turn`: where its bright edge is, degrees from the top,
// clockwise; it fades out behind over `part` of the circle.
import QtQuick
import QtQuick.Shapes

Shape {
    id: w
    property real r: 56
    property real turn: 0
    property real part: 0.3
    property color color: "white"             // its alpha is the bright edge's
    width: 2 * r; height: 2 * r
    rotation: turn - 90
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: 0; strokeColor: "transparent"
        fillGradient: ConicalGradient { centerX: w.r; centerY: w.r; angle: 0
            GradientStop { position: 0; color: w.color }
            GradientStop { position: w.part; color: Qt.rgba(w.color.r, w.color.g, w.color.b, 0) }
            GradientStop { position: 1; color: Qt.rgba(w.color.r, w.color.g, w.color.b, 0) } }
        startX: w.r; startY: w.r
        PathAngleArc { centerX: w.r; centerY: w.r; radiusX: w.r; radiusY: w.r; startAngle: -360 * w.part; sweepAngle: 360 * w.part }
        PathLine { x: w.r; y: w.r }
    }
}
