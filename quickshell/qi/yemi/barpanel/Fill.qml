// YEMI-Shell: a colour that runs to another at an angle, over its whole area (docs/BAR.md). `deg` as in the drawing: 180 is down.
import QtQuick
import QtQuick.Shapes
import "motion.js" as M

Shape {
    id: f
    property color from: "black"
    property color to: "black"
    property real deg: 180
    readonly property var line: M.slope(width, height, deg)
    ShapePath {
        strokeWidth: -1
        fillGradient: LinearGradient { x1: f.line.x1; y1: f.line.y1; x2: f.line.x2; y2: f.line.y2
            GradientStop { position: 0; color: f.from } GradientStop { position: 1; color: f.to } }
        startX: 0; startY: 0
        PathLine { x: f.width; y: 0 } PathLine { x: f.width; y: f.height } PathLine { x: 0; y: f.height } PathLine { x: 0; y: 0 }
    }
}
