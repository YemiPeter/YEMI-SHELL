// YEMI-Shell: the Display and Volume cards' dial (owner, 2026-12-26): a 270° glowing arc with a white knob, a
// glyph and the percentage in the middle, and − / + keys under the ends. Drag round it, scroll on it, or tap the
// keys (5 % steps).
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchcontrols.js" as N
import "../../../singletons" as QsSingletons

Item {
    id: dial
    property real u: 1
    property real value: 0
    property color c0: "#fff1c2"       // the arc's light end
    property color c1: "#ffc857"
    property color c2: "#ff9f43"       // its deep end, and the glow
    property string glyph: ""
    property real glyphGrow: 0         // the glyph grows with the value (the sun)
    property string family: ""
    signal moved(real v)
    readonly property real r: 80 * u
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    width: 190 * u; height: 190 * u

    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: QsSingletons.IslandTint.track; strokeWidth: 16 * dial.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: dial.cx; centerY: dial.cy; radiusX: dial.r; radiusY: dial.r; startAngle: N.ARC_START; sweepAngle: N.ARC_SWEEP } }
    }
    Shape {
        objectName: "dialArc"
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        visible: dial.value > 0.004
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: dial.c2; shadowBlur: 0.7; shadowOpacity: 0.55; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        ShapePath { strokeWidth: 16 * dial.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeGradient: ConicalGradient { centerX: dial.cx; centerY: dial.cy; angle: 225
                GradientStop { position: 0; color: dial.c0 } GradientStop { position: 0.45; color: dial.c1 }
                GradientStop { position: 0.75; color: dial.c2 } GradientStop { position: 1; color: dial.c0 } }
            PathAngleArc { centerX: dial.cx; centerY: dial.cy; radiusX: dial.r; radiusY: dial.r; startAngle: N.ARC_START; sweepAngle: N.ARC_SWEEP * N.clamp01(dial.value) } }
    }
    Rectangle {
        objectName: "dialKnob"
        readonly property real a: N.dialAngle(dial.value)
        x: dial.cx + dial.r * Math.cos(a) - width / 2; y: dial.cy + dial.r * Math.sin(a) - height / 2
        width: 26 * dial.u; height: width; radius: width / 2; color: "white"
        scale: drag.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 3; blur: 9; color: ST.C.shadowSoft }
    }
    Column {
        anchors.centerIn: parent
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: dial.glyph; font.family: ST.ICON_FONT
               font.pixelSize: (dial.glyphGrow > 0 ? 22 + dial.glyphGrow * N.clamp01(dial.value) : 30) * dial.u; color: dial.c1 }
        Text { objectName: "dialPct"; anchors.horizontalCenter: parent.horizontalCenter; text: N.percent(dial.value) + "%"; color: ST.C.text
               font.pixelSize: ST.T.d2 * dial.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    }
    // drag round the ring (not in the middle, where the number is)
    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function at(m) { dial.moved(N.dialValue(m.x - dial.cx, m.y - dial.cy)) }
        onPressed: m => { var d = Math.hypot(m.x - dial.cx, m.y - dial.cy); if (d < dial.r * 0.55) { m.accepted = false; return } at(m) }
        onPositionChanged: m => { if (pressed) at(m) }
        onWheel: w => dial.moved(N.stepped(dial.value, w.angleDelta.y > 0 ? 1 : -1))
    }
    NW.RaisedKey { objectName: "dialDown"; x: 24 * dial.u; y: 168 * dial.u; size: 30 * dial.u; filled: false; glyph: "\u{f0374}"; onPressed: dial.moved(N.stepped(dial.value, -1)) }
    NW.RaisedKey { objectName: "dialUp"; x: 136 * dial.u; y: 168 * dial.u; size: 30 * dial.u; filled: false; glyph: "\u{f0415}"; onPressed: dial.moved(N.stepped(dial.value, 1)) }
}
