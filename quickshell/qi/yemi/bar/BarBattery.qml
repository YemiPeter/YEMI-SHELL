// YEMI-Shell: the battery on the bar's controls button (owner's pictures, 2026-12-28; docs/BAR.md), in two looks (Settings, Menu
// Bar, Battery percentage). With the number: a filled battery, the empty part lighter, the number cut out of it. Without: a grey
// outline with the level inside. Plugged in it is green at once, in its place; while it charges a shine crosses the level and the
// bolt beats, as on the owner's own (modules/bar/components/Battery.qml); full, it stays green and still. Red when nearly empty.
// Twenty pictures a second are enough at this size, and nothing is drawn while nothing moves.
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchpower/notchpower.js" as P
import "bar.js" as B

Item {
    id: b
    property int pct: 0
    property bool plugged: false
    property bool charging: false
    property bool moving: true
    property bool number: true
    property color ink: "white"              // the button's ink now
    property color tone: ink                 // the level's own colour: green, red or the ink (bar.js tone)
    property color hole: "black"             // what is behind the button: the number is cut out in it
    property real lit: 0                     // 1 while the button is lit (the controls are open): then all of it is in the button's ink
    readonly property color level: Qt.tint(tone, Qt.alpha(ink, lit))
    readonly property color faint: Qt.alpha(ink, number ? 0.6 : 0.5)
    readonly property var lk: QsSingletons.Look
    readonly property int inset: number ? 0 : 3
    readonly property real wide: body.width - 2 * inset          // the room for the level
    readonly property real filled: B.charge(pct, wide)
    property real t: 0
    implicitWidth: body.width + 4; implicitHeight: 16

    Timer {
        id: clock
        interval: 50; repeat: true; running: b.charging && b.moving && b.visible
        onTriggered: b.t = (b.t + 0.05) % P.ROUND
        onRunningChanged: if (!running) b.t = 0
    }
    // the bolt, or one half of it
    component Bolt: Text {
        text: "\u{f140b}"; font.family: b.lk.iconFont; scale: P.beat(b.t)
    }

    Rectangle {
        id: body
        objectName: "bar-battery-body"
        anchors.verticalCenter: parent.verticalCenter
        width: b.number ? 31 : 26; height: b.number ? 16 : 14; radius: 5
        color: "transparent"; border.width: b.number ? 0 : 1.5; border.color: b.faint; border.pixelAligned: false

        // the level and, behind the number, the empty part: one battery seen through two windows, so its corners stay round
        Item {
            objectName: "bar-battery-rest"
            visible: b.number; clip: true
            x: b.filled; width: parent.width - x; height: parent.height
            Rectangle { x: -parent.x; width: body.width; height: body.height; radius: body.radius; color: b.faint }
        }
        Item {
            x: b.inset; y: b.inset; clip: b.number
            width: b.filled; height: parent.height - 2 * b.inset
            Rectangle {
                id: fill
                objectName: "bar-battery-level"
                width: b.number ? body.width : parent.width; height: parent.height
                radius: b.number ? body.radius : Math.min(2.5, width / 2); color: b.level
            }
            Rectangle {                       // the shine, over the level
                id: shine
                objectName: "bar-shine"
                readonly property real at: P.shine(b.t)
                readonly property real part: b.filled / width                       // the level's share of what is drawn
                visible: clock.running
                width: fill.width; height: fill.height; radius: fill.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: (shine.at - 0.3) * shine.part; color: "transparent" }
                    GradientStop { position: shine.at * shine.part; color: Qt.rgba(1, 1, 1, 0.5) }
                    GradientStop { position: (shine.at + 0.3) * shine.part; color: "transparent" }
                }
            }
        }
        Row {
            visible: b.number
            anchors.centerIn: parent; spacing: 0
            Bolt { objectName: "bar-bolt-number"; visible: b.plugged; font.pixelSize: 9; color: b.hole; anchors.verticalCenter: parent.verticalCenter }
            Text {
                objectName: "bar-percent"
                anchors.verticalCenter: parent.verticalCenter
                text: b.pct; color: b.hole; font.family: b.lk.font; font.pixelSize: b.plugged && b.pct > 99 ? 10 : 11.5; font.weight: Font.ExtraBold
            }
        }
        Repeater {                            // no number: the bolt is whole at every level, dark where it lies on it, in the ink beside it
            model: 2
            Item {
                id: half
                required property int index
                readonly property real edge: b.inset + b.filled
                x: index ? edge : 0; width: index ? body.width - edge : edge; height: body.height; clip: true
                visible: b.plugged && !b.number
                Bolt {
                    objectName: half.index ? "bar-bolt-beside" : "bar-bolt"
                    x: (body.width - width) / 2 - half.x; anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 9; color: half.index ? b.ink : B.onIt(b.level)
                }
            }
        }
    }
    Rectangle {                               // its small end
        x: body.width + 1.5; width: 2.5; height: 6; anchors.verticalCenter: parent.verticalCenter
        topRightRadius: 2.5; bottomRightRadius: 2.5; color: b.faint
    }
}
