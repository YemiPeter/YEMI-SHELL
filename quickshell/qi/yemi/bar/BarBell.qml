// YEMI-Shell: the bell beside the date (owner, 2026-12-28; docs/BAR.md, step 3). It pops up with the first notification nobody has seen,
// rings in the moment the island shows its preview, and its number goes 1, 2, 3; when all are read it is gone. ring() is called for
// one that may make itself heard; Do not disturb only changes the number (qi/services/Waiting.qml decides). Shape and swing: bell.js,
// so another picture can take its place there. Without movement it is there or not, and the number changes. Nothing runs while it is still.
import QtQuick
import QtQuick.Shapes
import qs.qi.services
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "../barpanel/motion.js" as M
import "../notchpower/notchpower.js" as P
import "../notchrest/notchrest.js" as R
import "bar.js" as B
import "bell.js" as Bell

Item {
    id: bell
    property int count: 0
    property color barInk: "white"            // the bar's text colour (Settings, Colours)
    property string mode: "auto"
    property bool backed: QsSingletons.Flags.barBackground
    property bool moving: true
    property int gap: Bell.GAP                // to what stands on its right
    readonly property var paint: B.paint(false, backed, mode, barInk, QsSingletons.Look)
    readonly property bool on: count > 0
    property int shown: 0                     // the number that is written: the last one stays while it leaves
    property int old: 0                       // the one that rolls away
    readonly property bool runs: ringing.running || roll.running || pop.runs || badgePop.runs || grow.running
    signal pressed()

    property real pill: B.HEIGHT + Math.max(0, badge.width - Bell.BADGE)      // wider for 10, and for 99+
    Behavior on pill { enabled: bell.moving && bell.open > 0; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    property real open: on ? 1 : 0
    Behavior on open { enabled: bell.moving; NumberAnimation { id: grow; duration: bell.on ? 520 : 340; easing.type: Easing.BezierSpline; easing.bezierCurve: bell.on ? M.GROW : [0.4, 0, 0.2, 1, 1, 1] } }
    readonly property real wide: open * (pill + gap)
    width: Math.max(0, wide); height: B.HEIGHT
    visible: width > 0

    onCountChanged: take()
    Component.onCompleted: shown = count
    function take() {
        if (count <= 0 || count === shown) return;
        const rolls = moving && pop.value > 0.5;
        roll.stop(); old = shown; shown = count; p = 1;
        if (rolls) roll.start();
    }
    onMovingChanged: if (!moving) { ringing.stop(); ms = 0; roll.stop(); p = 1 }
    onOnChanged: if (!on) { ringing.stop(); from = 0; ms = 0 }

    property real ms: 0                       // how long it has been ringing
    property real from: 0
    readonly property real angle: Bell.angle(ms, from)
    function ring() {
        if (!moving || !on || !Bell.again(ms, ringing.running)) return;
        from = ringing.running ? angle : 0;
        ringing.restart();
    }
    NumberAnimation { id: ringing; target: bell; property: "ms"; from: 0; to: Bell.RING; duration: Bell.RING; onFinished: { bell.from = 0; bell.ms = 0 } }
    property real p: 1                        // the number's change, 0..1
    NumberAnimation { id: roll; target: bell; property: "p"; from: 0; to: 1; duration: 460 }
    Panel.Spring { id: pop; on: bell.on; moving: bell.moving }
    Panel.Spring { id: badgePop; on: bell.on; moving: bell.moving; wait: on ? 170 : 0 }

    Item {
        width: bell.pill; height: parent.height
        scale: Math.min(1, bell.open); transformOrigin: Item.Left      // in the room there is, so it never lies over the date; never higher than the bar
        opacity: press.containsMouse ? 0.75 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(120) } }
        Rectangle { objectName: "bellPill"; anchors.fill: parent; radius: height / 2; color: bell.paint.back }
        Item {
            objectName: "bellPicture"
            readonly property real size: 20
            x: 6.5; y: 9; width: size; height: size
            scale: pop.value
            Item {
                width: 24; height: 24
                transform: Scale { xScale: 20 / 24; yScale: 20 / 24 }
                Item {
                    objectName: "bellSwing"
                    width: 24; height: 24
                    transform: Rotation { origin.x: 12; origin.y: Bell.TOP; angle: bell.angle }
                    Shape { width: 24; height: 24; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; fillColor: bell.paint.ink; PathSvg { path: Bell.BODY } } }
                    Shape { x: Bell.clap(bell.ms); width: 24; height: 24; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; fillColor: bell.paint.ink; PathSvg { path: Bell.CLAPPER } } }
                }
            }
        }
        Rectangle {
            id: badge
            objectName: "bellBadge"
            x: bell.pill - width - 2.5; y: 4; width: Math.max(Bell.BADGE, Math.ceil(now.implicitWidth) + 7); height: Bell.BADGE; radius: height / 2
            color: P.RED
            scale: badgePop.value * M.keys(bell.p, [[0, 1], [0.3, 1.3], [0.7, 0.95], [1, 1]])
            // a gap between the number and the bell, in the pill's own colour
            Rectangle { z: -1; visible: bell.backed; anchors.fill: parent; anchors.margins: -1.5; radius: height / 2; color: bell.paint.back }
            Item {
                anchors.fill: parent; clip: roll.running
                component Number: Text {
                    width: parent.width; height: Bell.BADGE; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    color: "white"; textFormat: Text.PlainText; font.family: QsSingletons.Look.font; font.pixelSize: 10; font.weight: Font.Bold; font.features: { "tnum": 1 }
                }
                readonly property real way: (bell.shown >= bell.old ? 1 : -1) * Bell.BADGE       // more: from below; fewer: from above
                Number { objectName: "bellOld"; visible: roll.running; text: R.waitingCount(bell.old); y: -parent.way * M.smooth(bell.p) }
                Number { id: now; objectName: "bellNumber"; text: R.waitingCount(bell.shown); y: roll.running ? parent.way * (1 - M.smooth(bell.p)) : 0 }
            }
        }
    }
    MouseArea { id: press; width: bell.pill; height: parent.height; enabled: bell.on; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bell.pressed() }
    Accessible.role: Accessible.Button
    Accessible.name: Bell.words(shown)
    Accessible.onPressAction: bell.pressed()
}
