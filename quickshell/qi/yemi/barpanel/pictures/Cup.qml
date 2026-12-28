// YEMI-Shell: the cup of Stay awake (docs/BAR.md), 140 x 150 at `size` 1: as full of coffee as there is time left, a wave on
// it, steaming while it is on.
import QtQuick
import QtQuick.Shapes
import "../../../../singletons" as QsSingletons
import "../motion.js" as M
import "../barpanel.js" as P

Item {
    id: c
    property real size: 1
    property real t: 0
    property real fill: 0.5                   // 0..1
    property bool on: false                   // it steams
    property bool waves: true
    property bool saucer: true
    property bool moving: true
    property real line: 5
    property real steamLine: 4
    readonly property var lk: QsSingletons.Look
    property real level: fill
    Behavior on level { enabled: c.moving; NumberAnimation { duration: 800; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 1.2, 0.5, 1, 1, 1] } }
    width: 140 * size; height: 150 * size
    Item {
        width: 140; height: 150; scale: c.size; transformOrigin: Item.TopLeft
        Item {
            opacity: c.on ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 400 } }
            Repeater {
                model: P.CUP.steam
                Shape { id: puff; required property int modelData; required property int index; readonly property var w: M.steam(M.phase(c.t, 2.6, index * 0.81)); y: w.y; opacity: w.opacity
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: c.lk.textSoft; strokeWidth: c.steamLine; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: "M" + puff.modelData + " 36c-7-9 7-14 0-24" } } }
            }
        }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: c.lk.text; strokeWidth: c.line + 2; fillColor: "transparent"; PathSvg { path: P.CUP.handle } }
            ShapePath { strokeWidth: -1; fillColor: c.lk.groove; PathSvg { path: P.CUP.body } }
        }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: -1; fillColor: P.COFFEE; PathSvg { path: P.coffee(c.level, c.waves ? 60 * M.phase(c.t, 2.4) : 0) } }
        }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: c.lk.text; strokeWidth: c.line; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathSvg { path: P.CUP.body } }
            ShapePath { strokeColor: c.saucer ? c.lk.text : "transparent"; strokeWidth: c.line; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: P.CUP.saucer } }
        }
    }
}
