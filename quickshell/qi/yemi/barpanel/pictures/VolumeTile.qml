// YEMI-Shell: the Volume button's picture (docs/BAR.md): bars up to the volume, and two soft waves running behind them, faster
// the louder it is.
import QtQuick
import QtQuick.Shapes
import "../../../../singletons" as QsSingletons
import "../barpanel.js" as P

Item {
    id: s
    property var model
    property real t: 0
    readonly property bool quiet: !model || model.muted
    readonly property real level: model ? model.volume : 0
    property real drift: 0                    // 0..1 of one wave; added up, so a new speed never makes it jump
    property real last: 0
    onTChanged: { if (!quiet) drift = (drift + Math.max(0, Math.min(0.1, t - last)) * 1000 / P.driftMs(level)) % 1; last = t }
    Shape {
        x: -62 + 60 * s.drift; y: 18; width: 290; height: 60; opacity: 0.35; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: QsSingletons.Look.accent; strokeWidth: 2; fillColor: "transparent"; PathSvg { path: "M0 30q15-26 30 0" + "t30 0".repeat(9) } }
        ShapePath { strokeColor: QsSingletons.Look.accent; strokeWidth: 2; fillColor: "transparent"; PathSvg { path: "M-15 34q15-14 30 0" + "t30 0".repeat(10) } }
    }
    Bars { x: 14; y: 14; width: s.width - 28; height: 54; size: 0.7; bars: P.bars(40).filter((b, i) => i % 2 === 0); level: s.level; quiet: s.quiet; t: s.t }
}
