// YEMI-Shell: Stay awake on, on the resting island (owner, 2026-12-26: "1, 3, 5, 6"; notchrest.js AWAKES): cup (default: a
// steaming cup beside the clock, its coffee going down with the time), coffee (the clock on the coffee AwakeBack paints),
// button (the time left and Turn off) or ring (a ring round a cup, the minutes in big). With no end time the cup and the
// ring stay full. The window asks hitsOff() on a press, so Turn off never opens the island.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: af
    property string look: "cup"
    property real left_ms: 0         // 0 with total 0: until turned off
    property real total: 0
    property double end: 0
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normAwake(look)
    readonly property bool timed: total > 0
    readonly property real level: R.awakeLevel(left_ms, total)
    readonly property var p: R.parts(now)
    function hitsOff(pt) {
        if (!af.visible || af.face !== "button") return false;
        var q = offKey.mapFromItem(null, pt.x, pt.y);
        return q.x >= -4 && q.y >= -8 && q.x <= offKey.width + 4 && q.y <= offKey.height + 8;
    }
    implicitWidth: row.implicitWidth + (face === "coffee" ? 60 * k : 0)      // room for the bubbles
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * af.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter
        style: af.face === "coffee" ? Text.Outline : Text.Normal; styleColor: "#903f2414" }
    component Glyph: Text { text: "\u{f0176}"; font.family: ST.ICON_FONT; color: "#ffc078" }

    Row {
        id: row
        objectName: "awakeFace-" + af.face
        anchors.centerIn: parent
        height: parent.height
        spacing: 9 * af.k

        Item { id: cup; objectName: "awakeCup"; visible: af.face === "cup"; width: 30 * af.k; height: 32 * af.k; anchors.verticalCenter: parent.verticalCenter
            property int puff: 0
            Timer { interval: 450; repeat: true; running: cup.visible && af.visible; onTriggered: cup.puff++ }
            Rectangle { x: 20 * af.k; y: 14 * af.k; width: 9 * af.k; height: 10 * af.k; radius: 5 * af.k; color: "transparent"; border.width: 2 * af.k; border.color: "#e9ecef" }
            ClippingRectangle { x: 2 * af.k; y: 11 * af.k; width: 21 * af.k; height: 17 * af.k; color: "#3a3c44"
                topLeftRadius: 2 * af.k; topRightRadius: 2 * af.k; bottomLeftRadius: 8 * af.k; bottomRightRadius: 8 * af.k
                Rectangle { objectName: "awakeCupLevel"; anchors.bottom: parent.bottom; width: parent.width; height: parent.height * af.level
                    gradient: Gradient { GradientStop { position: 0; color: "#d9a066" } GradientStop { position: 0.25; color: "#8a5a35" } GradientStop { position: 1; color: "#4b2e1c" } } } }
            Rectangle { x: 2 * af.k; y: 11 * af.k; width: 21 * af.k; height: 17 * af.k; color: "transparent"; border.width: 1.6 * af.k; border.color: "#e9ecef"
                topLeftRadius: 2 * af.k; topRightRadius: 2 * af.k; bottomLeftRadius: 8 * af.k; bottomRightRadius: 8 * af.k }
            Repeater { model: 3
                Shape { required property int index
                    readonly property int at: (cup.puff + index) % 3
                    x: (6 + index * 5) * af.k; y: (2 - at) * af.k; width: 4 * af.k; height: 9 * af.k; opacity: [0.75, 0.55, 0.3][at]; preferredRendererType: Shape.CurveRenderer
                    Behavior on y { NumberAnimation { duration: 400 } }
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                    ShapePath { strokeColor: "white"; strokeWidth: 1.4 * af.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap; startX: 2 * af.k; startY: 8 * af.k
                        PathCubic { x: 2 * af.k; y: 1 * af.k; control1X: -1.5 * af.k; control1Y: 5.5 * af.k; control2X: 5.5 * af.k; control2Y: 3.5 * af.k } } } } }

        Row { objectName: "awakeClock"; visible: af.showTime && (af.face === "cup" || af.face === "coffee"); spacing: 1; height: parent.height
            T { text: af.p.h; font.pixelSize: 17 * af.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * af.k; font.weight: Font.Bold; color: af.face === "coffee" ? "#f0f0f2" : af.accent }
            T { text: af.p.m; font.pixelSize: 17 * af.k; font.weight: Font.Medium; color: af.face === "coffee" ? "#ffe8cc" : "#a8aaa8" } }
        T { objectName: "awakeLeft"; visible: af.timed && (af.face === "cup" || af.face === "coffee"); text: R.awakeLeft(af.left_ms); font.pixelSize: 12 * af.k; color: af.face === "coffee" ? "#ffe8cc" : "#a9b2ae" }

        Glyph { visible: af.face === "button"; font.pixelSize: 19 * af.k; anchors.verticalCenter: parent.verticalCenter }
        T { objectName: "awakeText"; visible: af.face === "button"; text: af.timed ? R.awakeLeft(af.left_ms) + " left" : "Staying awake" }
        Rectangle { id: offKey; objectName: "awakeOff"; visible: af.face === "button"; anchors.verticalCenter: parent.verticalCenter
            height: 26 * af.k; radius: height / 2; width: offText.implicitWidth + 24 * af.k
            gradient: Gradient { GradientStop { position: 0; color: oh.hovered ? "#dba06b" : "#c98a55" } GradientStop { position: 1; color: oh.hovered ? "#a06a40" : "#8a5a35" } }
            HoverHandler { id: oh; cursorShape: Qt.PointingHandCursor }
            T { id: offText; anchors.horizontalCenter: parent.horizontalCenter; text: "Turn off"; font.pixelSize: 13 * af.k; font.weight: Font.Bold; color: "white" } }

        Item { id: ring; objectName: "awakeRing"; visible: af.face === "ring"; width: 30 * af.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * af.k; fillColor: "transparent"; PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: 13 * af.k; radiusY: 13 * af.k; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: "#ffa94d"; strokeWidth: 3 * af.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: 13 * af.k; radiusY: 13 * af.k; startAngle: -90; sweepAngle: 360 * af.level } } }
            Glyph { anchors.centerIn: parent; font.pixelSize: 14 * af.k } }
        T { objectName: "awakeBig"; visible: af.face === "ring"; text: af.timed ? R.awakeMinutes(af.left_ms) : "Awake"; font.pixelSize: 18 * af.k; font.weight: Font.Bold; color: "#ffc078" }
        T { visible: af.face === "ring"; text: af.timed ? "min, till " + R.awakeTill(af.end) : "until you stop it"; font.pixelSize: 12 * af.k; color: "#a9b2ae" }
    }
}
