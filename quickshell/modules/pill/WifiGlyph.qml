import QtQuick
import QtQuick.Shapes
import "Singletons"

/**
 * Hand-drawn wifi glyph: three concentric arcs over a base dot, the lit-arc
 * count standing in for signal strength (>0.66 lights all three, >0.33 two,
 * >0 one). Lit strokes use iconDim, unlit a dim icon tint, so a radio-on but
 * unconnected glyph reads as a dim fan. When the radio is off the glyph fades
 * further and a diagonal slash crosses it. Paths live in a 24x24 space; the
 * arcs-and-dot bounding box is centred within the item on both axes, and the
 * off-state slash rides the same transform so it stays registered with them.
 * Every stroke weight scales by `s`.
 */
Item {
    id: root

    property real s: 1
    property real level: 0
    property bool on: true

    implicitWidth: 17 * s
    implicitHeight: 17 * s

    readonly property real _lvl: level / 100.0
    readonly property int litCount: !on ? 0 : (_lvl > 0.66 ? 3 : (_lvl > 0.33 ? 2 : (_lvl > 0 ? 1 : 0)))
    readonly property color offColor: on ? Qt.alpha(Theme.iconDim, 0.4) : Qt.alpha(Theme.iconDim, 0.18)

    readonly property real u: Math.min(width, height) / 24

    readonly property real glyphX: arcs.boundingRect.width > 0
        ? root.width / 2 - (arcs.boundingRect.x + arcs.boundingRect.width / 2) * root.u
        : (root.width - 24 * root.u) / 2
    readonly property real glyphY: arcs.boundingRect.height > 0
        ? root.height / 2 - (arcs.boundingRect.y + arcs.boundingRect.height / 2) * root.u
        : (root.height - 24 * root.u) / 2

    Shape {
        id: arcs

        width: 24
        height: 24
        scale: root.u
        transformOrigin: Item.TopLeft
        x: root.glyphX
        y: root.glyphY
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.litCount >= 1 ? Theme.iconDim : root.offColor
            strokeColor: "transparent"
            PathSvg { path: "M 8.18 12.18 A 5.40 5.40 0 0 1 15.82 12.18 A 1.40 1.40 0 0 1 13.84 14.16 A 2.60 2.60 0 0 0 10.16 14.16 A 1.40 1.40 0 0 1 8.18 12.18 Z" }
        }
        ShapePath {
            fillColor: root.litCount >= 2 ? Theme.iconDim : root.offColor
            strokeColor: "transparent"
            PathSvg { path: "M 5.35 9.35 A 9.40 9.40 0 0 1 18.65 9.35 A 1.40 1.40 0 0 1 16.67 11.33 A 6.60 6.60 0 0 0 7.33 11.33 A 1.40 1.40 0 0 1 5.35 9.35 Z" }
        }
        ShapePath {
            fillColor: root.litCount >= 3 ? Theme.iconDim : root.offColor
            strokeColor: "transparent"
            PathSvg { path: "M 2.52 6.52 A 13.40 13.40 0 0 1 21.48 6.52 A 1.40 1.40 0 0 1 19.50 8.50 A 10.60 10.60 0 0 0 4.50 8.50 A 1.40 1.40 0 0 1 2.52 6.52 Z" }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: root.litCount >= 1 ? Theme.iconDim : root.offColor
            PathSvg { path: "M12 14.1 A1.5 1.5 0 0 1 12 17.1 A1.5 1.5 0 0 1 12 14.1z" }
        }
    }

    Shape {
        id: slash

        width: 24
        height: 24
        scale: root.u
        transformOrigin: Item.TopLeft
        x: root.glyphX
        y: root.glyphY
        visible: !root.on
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.faint
            strokeColor: "transparent"
            PathSvg { path: "M 3.15 3.85 L 19.15 19.85 A 1.20 1.20 0 0 1 20.85 18.15 L 4.85 2.15 A 1.20 1.20 0 0 1 3.15 3.85 Z" }
        }
    }
}
