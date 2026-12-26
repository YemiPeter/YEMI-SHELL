// YEMI-Shell: the resting island's battery (owner, 2026-12-26): bold, with the level inside it like the iPhone,
// no separate %. While charging the fill is liquid: green with a wobbling front, a shine sweeping across, and a
// small bolt that pulses beside the number. Red at 15 % or less. The low battery face gives its own hue (fill and
// outline) and can leave the number out.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "../notchcontrols/notchcontrols.js" as NC
import "notchrest.js" as R

Item {
    id: bb
    property int pct: 0
    property bool charging: false
    property real k: 1
    property bool number: true
    property var hue: null             // a colour for the fill and the outline, or null for the usual ones
    readonly property color fillColor: hue ? hue : R.batteryTint(pct, charging, "#f2f2f4")
    readonly property color line: hue ? hue : Qt.alpha("#ffffff", 0.75)
    readonly property bool dark: pct >= 70            // the number sits wholly on the fill: write it dark
    width: 36 * k + nub.width + 1; height: 17 * k

    ClippingRectangle {
        id: body
        width: 36 * bb.k; height: parent.height; radius: 5.5 * bb.k
        color: Qt.alpha("#ffffff", 0.22)
        border.width: 0
        // the level: a solid fill on battery; liquid with a wobbling front while charging
        Rectangle {
            visible: !bb.charging
            width: Math.max(bb.hue ? 5 * bb.k : 0, body.width * R.fill(bb.pct)); height: parent.height
            color: bb.fillColor
            Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        }
        Item {
            id: liquid
            visible: bb.charging
            anchors.fill: parent
            property real phase: 0
            NumberAnimation on phase { running: liquid.visible; from: 0; to: 2 * Math.PI; duration: 1200; loops: Animation.Infinite }
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: LinearGradient { x1: 0; y1: 0; x2: body.width; y2: 0
                        GradientStop { position: 0; color: "#2f9e44" } GradientStop { position: 1; color: "#8ce99a" } }
                    PathPolyline {
                        path: {
                            var p = NC.pour(body.width, body.height, Math.max(0.06, R.fill(bb.pct)), liquid.phase, 3 * bb.k, 1.2 * bb.k);
                            var o = p.map(q => Qt.point(q.x, q.y)); o.push(o[0]); return o;
                        }
                    }
                }
            }
            // a shine sweeping across the liquid
            Rectangle {
                id: shine
                width: 10 * bb.k; height: parent.height * 2; y: -parent.height / 2; rotation: 20
                property real t: 0
                x: -width + t * (body.width * R.fill(bb.pct) + width)
                opacity: 0.55 * Math.sin(Math.PI * t)
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00ffffff" } GradientStop { position: 0.5; color: "#ccffffff" } GradientStop { position: 1; color: "#00ffffff" } }
                SequentialAnimation on t { running: liquid.visible; loops: Animation.Infinite
                    NumberAnimation { from: 0; to: 1; duration: 1100; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 900 } }
            }
        }
        // the level, inside: bold; a bolt beside it while charging
        Row {
            anchors.centerIn: parent
            spacing: 1
            Text {
                objectName: "restBolt"
                visible: bb.charging
                anchors.verticalCenter: parent.verticalCenter
                text: "\u{f140b}"; font.family: ST.ICON_FONT; font.pixelSize: 10 * bb.k
                color: bb.dark ? "#10301a" : "white"
                SequentialAnimation on scale { running: bb.charging; loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 1.25; duration: 500; easing.type: Easing.OutQuad }
                    NumberAnimation { from: 1.25; to: 1; duration: 700; easing.type: Easing.InQuad } }
            }
            Text {
                objectName: "restPct"
                visible: bb.number
                anchors.verticalCenter: parent.verticalCenter
                text: R.inside(bb.pct)
                font.family: "Inter Display"; font.pixelSize: 11 * bb.k; font.weight: Font.Black; font.features: { "tnum": 1 }
                color: bb.dark ? (bb.charging ? "#10301a" : "#16161a") : "white"
            }
        }
    }
    // a bold outline over the body
    Rectangle { width: body.width; height: body.height; radius: body.radius; color: "transparent"; border.width: 1.6 * bb.k; border.color: bb.line }
    Rectangle { id: nub; anchors.left: body.right; anchors.leftMargin: 1.2 * bb.k; anchors.verticalCenter: body.verticalCenter
                width: 2.6 * bb.k; height: 6.5 * bb.k; radius: width / 2; color: bb.line }
}
