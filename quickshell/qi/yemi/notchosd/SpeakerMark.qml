// YEMI-Shell: the speaker (or the microphone) in the bar at the screen's edge: what the sun does with its rays, it does with its waves (side.js).
// Quiet, they are dots; off or at nothing they are gone and a cross pops up in their place. Drawn round its middle, in side.js' pixels.
import QtQuick
import QtQuick.Shapes
import "side.js" as S

Item {
    id: mark
    property real level: 1
    property bool mic: false
    property bool muted: false
    property color hue: "white"
    property bool still: false
    readonly property bool off: muted || level < 0.005
    property real cross: off ? 1 : 0
    Behavior on cross { enabled: !mark.still; NumberAnimation { duration: mark.off ? 280 : 150; easing.type: mark.off ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.4 } }

    component Line: ShapePath { strokeWidth: S.RAY; strokeColor: mark.hue; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin }

    Shape {
        objectName: "sideSpeaker"
        visible: !mark.mic
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 12; strokeColor: mark.hue; fillColor: mark.hue; joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M-76,-17 L-54,-17 L-24,-42 L-24,42 L-54,17 L-76,17 Z" } }
    }
    Repeater {
        model: mark.mic ? 0 : 3
        Shape {
            required property int index
            objectName: "sideWave-" + index
            preferredRendererType: Shape.CurveRenderer
            opacity: 1 - Math.min(1, mark.cross * 2)
            Line { PathSvg { path: S.arc(index, mark.level) } }
        }
    }
    Shape {
        objectName: "sideMic"
        visible: mark.mic
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: mark.hue; PathSvg { path: "M-22,-52 A22,22 0 0 1 22,-52 L22,-12 A22,22 0 0 1 -22,-12 Z" } }
        Line { PathSvg { path: "M-42,-14 A42,42 0 0 0 42,-14 M0,28 L0,56 M-24,56 L24,56" } }
    }
    Shape {
        objectName: "sideCross"
        visible: mark.cross > 0.01
        preferredRendererType: Shape.CurveRenderer
        x: mark.mic ? 62 : 38; y: mark.mic ? 44 : 0
        scale: mark.cross * (mark.mic ? 0.8 : 1)
        Line { PathSvg { path: "M-20,-20 L20,20 M20,-20 L-20,20" } }
    }
}
