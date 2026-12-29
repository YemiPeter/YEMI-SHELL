// YEMI-Shell: the small bot's face, drawn (bot.js). Between two expressions the eyes shut, change and open. It is drawn again
// only when something has moved enough to be seen; hidden or still, never.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "bot.js" as B

Item {
    id: view
    property string mood: "calm"
    property bool moving: true
    property real unit: 36 / B.TALL           // pixels in one unit of the drawing
    property string drawn: mood
    property var parts: B.face(drawn)
    property real lids: 1
    property real t: moving ? 0 : -1
    readonly property var now: B.pose(parts, t)
    readonly property color ink: QsSingletons.Look.text
    implicitWidth: 48 * unit; implicitHeight: 34 * unit

    property bool ready: false
    Component.onCompleted: { drawn = mood; ready = true }
    onMoodChanged: { if (ready && moving && visible) change.restart(); else { change.stop(); lids = 1; drawn = mood } }
    onDrawnChanged: { parts = B.face(drawn); if (moving) t = 0 }
    onMovingChanged: t = moving ? 0 : -1
    SequentialAnimation {
        id: change
        NumberAnimation { target: view; property: "lids"; to: 0; duration: 110; easing.type: Easing.InOutQuad }
        ScriptAction { script: view.drawn = view.mood }
        NumberAnimation { target: view; property: "lids"; to: 1; duration: 110; easing.type: Easing.InOutQuad }
    }
    Timer {
        running: view.moving && view.visible
        property real last: 0
        interval: 32; repeat: true
        onRunningChanged: last = Date.now()
        onTriggered: { var n = Date.now(); view.t += Math.min(1.2, (n - last) / 1000); last = n; interval = B.wait(view.parts, view.t, view.unit) }
    }
    component Ink: Shape {
        property var l
        property bool thin: false
        readonly property color tone: l.tone === "pink" ? "#ff7d95" : view.ink
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: l.full ? "transparent" : tone; strokeWidth: l.full ? -1 : thin ? B.THIN : B.LINE
            fillColor: l.full ? tone : "transparent"
            capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: l.d }
        }
    }
    Item {
        x: view.width / 2; y: view.height / 2
        transform: [
            Rotation { angle: view.now.turn },
            Translate { x: view.now.x; y: view.now.y },
            Scale { xScale: view.unit; yScale: view.unit }
        ]
        Repeater {                             // the cheeks, behind
            model: view.parts.blush ? 2 : 0
            Shape {
                required property int index
                x: (index ? 1 : -1) * view.parts.cheeks.x; y: view.parts.cheeks.y
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"; strokeWidth: -1
                    fillGradient: RadialGradient { centerX: 0; centerY: 0; focalX: 0; focalY: 0; centerRadius: 7
                        GradientStop { position: 0; color: "#b0ff5c93" } GradientStop { position: 0.5; color: "#80ff5c93" } GradientStop { position: 1; color: "#00ff5c93" } }
                    PathSvg { path: "M-7 0a7 7 0 1 0 14 0a7 7 0 1 0-14 0Z" }
                }
            }
        }
        Repeater {
            model: 2
            Item {
                id: eye
                required property int index
                readonly property var e: view.parts.eyes[index]
                x: e.x; y: e.y
                transform: Scale { xScale: eye.e.flip ? -1 : 1; yScale: (eye.e.blinks ? view.now.lid : 1) * (0.08 + 0.92 * view.lids) }
                Ink { l: eye.e }
            }
        }
        Item {
            y: view.parts.mouth.y
            transform: Scale { xScale: 0.5 + 0.5 * view.lids; yScale: 0.3 + 0.7 * view.lids }
            Ink { l: view.parts.mouth; thin: l.thin }
        }
        Shape {
            visible: view.parts.tear
            x: 20; y: 4
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; strokeWidth: -1; fillColor: "#74d3fc"; PathSvg { path: "M0 -5Q4.5 1.5 4.5 4A4.5 4.5 0 0 1-4.5 4Q-4.5 1.5 0 -5Z" } }
        }
    }
}
