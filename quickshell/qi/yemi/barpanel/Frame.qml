// YEMI-Shell: a tile (Plate.qml) with a picture in it (docs/BAR.md): what is in it is cut at its round corners, its edge keeps the
// tile's thin light above the picture, and its shadow stays outside.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../notchwidgets/notchwidgets.js" as W

Item {
    id: f
    property alias on: plate.on
    property alias radius: plate.radius
    default property alias inside: scene.data
    Plate { id: plate; anchors.fill: parent }
    ClippingRectangle { anchors.fill: parent; radius: f.radius * 0.92; color: "transparent"; Item { id: scene; anchors.fill: parent } }      // 0.92: a circle's corner where the tile's is
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeWidth: 1
            strokeGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: f.height
                GradientStop { position: 0; color: "#1effffff" } GradientStop { position: 0.5; color: "#0affffff" } GradientStop { position: 1; color: "#00ffffff" } }
            PathSvg { path: W.squircle(f.width, f.height, f.radius) }
        }
    }
}
