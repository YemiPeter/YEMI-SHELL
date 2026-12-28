// YEMI-Shell: the battery on the bar's controls button (owner, 2026-12-28; docs/BAR.md). On battery: as drawn, in the button's
// ink. Plugged in: the owner's own charging battery (modules/bar/components/Battery.qml) without the part where it grows into a
// pill. It is green at once, in its place, and for as long as it charges a shine crosses the level and the bolt beats; full, it
// stays green and still. Twenty pictures a second are enough at this size, and nothing is drawn while nothing moves.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "../notchpower/notchpower.js" as P
import "bar.js" as B

Row {
    id: b
    property int pct: 0
    property bool plugged: false
    property bool charging: false
    property bool moving: true
    property color ink: "white"              // the button's ink now
    property color green: P.TEAL
    property real lit: 0                     // 1 while the button is lit (the controls are open): then all of it is in the button's ink
    readonly property color line: plugged ? Qt.tint(green, Qt.alpha(ink, lit)) : ink
    readonly property var lk: QsSingletons.Look
    property real t: 0
    spacing: 6

    Timer {
        id: clock
        interval: 50; repeat: true; running: b.charging && b.moving && b.visible
        onTriggered: b.t = (b.t + 0.05) % P.ROUND
        onRunningChanged: if (!running) b.t = 0
    }
    Item {
        width: 22; height: 14; anchors.verticalCenter: parent.verticalCenter
        Item {                                // drawn in a 26 x 14 box
            width: 26; height: 14
            transform: [Scale { xScale: 22 / 26; yScale: 22 / 26 }, Translate { y: 14 * (1 - 22 / 26) / 2 }]
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: b.line; strokeWidth: 1.8; fillColor: "transparent"; PathRectangle { x: 1; y: 1; width: 21; height: 12; radius: 4 } }
                ShapePath { strokeWidth: -1; fillColor: b.line; PathRectangle { x: level.x; y: level.y; width: level.width; height: level.height; radius: level.radius } }
                ShapePath { strokeColor: b.line; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: "M24.5 5v4" } }
            }
            Rectangle {                       // the shine, over the level
                id: level
                objectName: "bar-shine"
                readonly property real at: P.shine(b.t)
                x: 3.5; y: 3.5; width: B.charge(b.pct); height: 7; radius: Math.min(2, width / 2)
                visible: clock.running
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: level.at - 0.3; color: "transparent" }
                    GradientStop { position: level.at; color: Qt.rgba(1, 1, 1, 0.5) }
                    GradientStop { position: level.at + 0.3; color: "transparent" }
                }
            }
        }
        Repeater {                            // the bolt, whole at every level: dark where it lies on the level, in the ink beside it
            model: 2
            Item {
                id: half
                required property int index
                readonly property real edge: (level.x + level.width) * 22 / 26
                x: index ? edge : 0; width: index ? 22 - edge : edge; height: 14; clip: true
                visible: b.plugged
                Text {
                    objectName: half.index ? "bar-bolt-beside" : "bar-bolt"
                    x: 11.5 * 22 / 26 - width / 2 - half.x; anchors.verticalCenter: parent.verticalCenter
                    text: "\u{f140b}"; font.family: b.lk.iconFont; font.pixelSize: 8; opacity: 0.9
                    color: half.index ? b.ink : B.onIt(b.line)
                    scale: P.beat(b.t)
                }
            }
        }
    }
    Text { objectName: "bar-percent"; text: b.pct + "%"; color: b.line; font.family: b.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
}
