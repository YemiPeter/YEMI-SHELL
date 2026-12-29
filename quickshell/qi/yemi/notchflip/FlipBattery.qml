// YEMI-Shell: the battery of the owner's charging picture. framed: the large one, an outline with the level inside; else the small filled one.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons

Item {
    id: b
    property bool framed: false
    property real h: 36                       // the closed island's height: every size is a part of it
    property real level: 0.5
    property bool bolt: true
    property var tones: ({ tone: "#34d15a", back: "#46464a" })
    readonly property color frame: "#7c7c82"
    readonly property real pad: framed ? 0.105 * h : 0
    readonly property real round: (framed ? 0.19 : 0.13) * h
    Rectangle { id: body; anchors.fill: parent; radius: b.round; color: b.framed ? "transparent" : b.tones.back; border.width: b.framed ? 0.045 * b.h : 0; border.color: b.frame; antialiasing: true }
    Item {
        x: b.pad; y: b.pad; width: b.level * (b.width - 2 * b.pad); height: b.height - 2 * b.pad; clip: !b.framed
        Rectangle {
            width: b.framed ? parent.width : b.width; height: parent.height; radius: b.framed ? 0.10 * b.h : b.round; antialiasing: true
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(b.tones.tone, b.framed ? 1.22 : 1) } GradientStop { position: 1; color: b.tones.tone } }
        }
    }
    Rectangle { x: b.width + 0.045 * b.h; anchors.verticalCenter: parent.verticalCenter; width: (b.framed ? 0.11 : 0.05) * b.h; height: (b.framed ? 0.34 : 0.15) * b.h; radius: width / 2; color: b.framed ? b.frame : body.color; antialiasing: true }
    Shape {
        id: mark
        readonly property color ink: b.framed ? "#ffffff" : QsSingletons.Look.stage
        visible: b.bolt; anchors.centerIn: parent; width: 20; height: 20; scale: (b.framed ? 0.70 : 0.36) * b.h / 20; preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: mark.ink; strokeColor: mark.ink; strokeWidth: 1; joinStyle: ShapePath.RoundJoin; PathSvg { path: "M12.4 1.5L4.6 11.2H9.4L7.6 18.5L15.4 8.6H10.6Z" } }
    }
}
