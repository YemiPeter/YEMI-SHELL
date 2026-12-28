// YEMI-Shell: the island's face, drawn (docs/BAR.md; faces.js has the drawings): two eyes and a mouth in white lines, 88 x 30 on
// the island. Between two expressions the eyes shut, change and open. It is drawn again only when something has moved enough
// to be seen: a calm face about six times a second, a hidden or still one never.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "faces.js" as F

Item {
    id: view
    property string mood: "calm"              // an expression's id, or "left" / "right"
    property bool moving: true                // off: a still picture
    property real start: 0                    // seconds: faces side by side do not blink together
    readonly property var colours: ({ ink: QsSingletons.Look.text, blue: "#74d3fc", pink: "#ff7d95", red: "#ff6b5e" })
    readonly property real unit: Math.min(width / F.WIDE, height / F.TALL)
    property string drawn: mood               // what is on screen: the old one until the eyes are shut
    property var parts: F.parts(drawn)
    property real lids: 1
    property real t: moving ? start : -1
    implicitWidth: 88; implicitHeight: 30

    Component.onCompleted: { drawn = mood; ready = true }
    property bool ready: false
    onMoodChanged: { if (ready && moving && visible) change.restart(); else { change.stop(); lids = 1; drawn = mood } }
    onDrawnChanged: parts = F.parts(drawn)
    SequentialAnimation {
        id: change
        NumberAnimation { target: view; property: "lids"; to: 0; duration: 110; easing.type: Easing.InOutQuad }
        ScriptAction { script: view.drawn = view.mood }
        NumberAnimation { target: view; property: "lids"; to: 1; duration: 110; easing.type: Easing.InOutQuad }
    }
    onMovingChanged: t = moving ? start : -1
    Timer {
        id: clock
        running: view.moving && view.visible
        property real last: 0
        interval: 16; repeat: true
        onRunningChanged: last = Date.now()
        onTriggered: { var now = Date.now(); view.t += Math.min(1.2, (now - last) / 1000); last = now; interval = F.wait(view.parts, view.t, view.unit) }
    }

    component Line: ShapePath {
        property var l: null
        readonly property color tone: l ? view.colours[l.tone] : "transparent"
        strokeColor: tone; strokeWidth: l ? F.STROKE : -1
        fillColor: l && l.full ? tone : "transparent"
        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
        PathSvg { path: l ? l.d : "" }
    }
    Item {
        x: view.width / 2; y: view.height / 2; scale: view.unit; transformOrigin: Item.TopLeft
        Repeater {
            model: 5                                  // two eyes, a mouth, up to two more
            Item {
                id: slot
                required property int index
                readonly property var part: view.parts[index] || null
                readonly property var p: part ? F.pose(part, view.t, view.lids) : null
                visible: !!part
                x: part ? part.x : 0; y: part ? part.y : 0
                opacity: p ? p.show : 0
                transform: [
                    Scale { origin.x: slot.part ? slot.part.cx : 0; origin.y: slot.part ? slot.part.cy : 0; xScale: slot.p ? slot.p.w : 1; yScale: slot.p ? slot.p.h : 1 },
                    Rotation { origin.x: slot.part ? slot.part.cx : 0; origin.y: slot.part ? slot.part.cy : 0; angle: slot.p ? slot.p.turn : 0 },
                    Translate { x: slot.p ? slot.p.x : 0; y: slot.p ? slot.p.y : 0 },
                    Scale { xScale: slot.part && slot.part.flip ? -1 : 1 }
                ]
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    Line { l: slot.part ? slot.part.lines[0] || null : null }
                    Line { l: slot.part ? slot.part.lines[1] || null : null }
                    Line { l: slot.part ? slot.part.lines[2] || null : null }
                }
            }
        }
    }
}
