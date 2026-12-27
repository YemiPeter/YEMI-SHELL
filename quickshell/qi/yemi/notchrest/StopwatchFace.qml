// YEMI-Shell: a stopwatch running on the resting island (owner, 2026-12-26; notchrest.js STOPWATCHES): the ring
// (fills once a minute), the chip (the clock stays) or flip tiles, all in teal; the time dims while paused.
// rosa's IslandPill shows it in place of its own stopwatch line.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: sw
    property string look: "ring"
    property real secs: 0              // seconds run so far
    property bool running: true
    property color accent: "#bcaee0"
    property color well: "#141915"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property color teal: "#38d9a9"
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * sw.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component G: Text { font.family: ST.ICON_FONT; text: "\u{f13ab}" }
    component Tile: Rectangle { property string d; width: 15 * sw.k; height: 24 * sw.k; radius: 5 * sw.k; color: sw.well
        border.width: 1; border.color: "#0affffff"
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: "#30000000" }
        T { anchors.centerIn: parent; text: parent.d; font.pixelSize: 15 * sw.k; font.weight: Font.Bold; color: sw.teal } }

    Row {
        id: row
        objectName: "stopwatchFace-" + sw.look
        anchors.verticalCenter: parent.verticalCenter
        spacing: 11 * sw.k
        opacity: sw.running ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // 1 ring: fills once a minute round the icon
        Item { visible: sw.look === "ring"; width: 28 * sw.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; objectName: "stopwatchRing"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * sw.k
                readonly property real fill: R.minuteFill(sw.secs)
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * sw.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: sw.teal; strokeWidth: 3 * sw.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * ring.fill } } }
            G { anchors.centerIn: parent; font.pixelSize: 13 * sw.k; color: sw.teal } }
        T { objectName: "stopwatchTime"; visible: sw.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: R.countdown(sw.secs); font.pixelSize: 19 * sw.k; font.weight: Font.Bold; color: sw.teal }

        // 2 chip: the clock stays, the stopwatch on a teal chip
        Row { visible: sw.showTime && (sw.look === "chip"); anchors.verticalCenter: parent.verticalCenter; spacing: 1
            T { text: sw.p.h; font.pixelSize: 17 * sw.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * sw.k; font.weight: Font.Bold; color: sw.accent }
            T { text: sw.p.m; font.pixelSize: 17 * sw.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        Rectangle { visible: sw.look === "chip"; anchors.verticalCenter: parent.verticalCenter; height: 26 * sw.k; radius: height / 2
            width: chipRow.implicitWidth + 18 * sw.k; color: sw.teal
            Row { id: chipRow; anchors.centerIn: parent; spacing: 4 * sw.k
                G { font.pixelSize: 13 * sw.k; color: ST.C.ink; anchors.verticalCenter: parent.verticalCenter }
                T { objectName: "stopwatchChip"; text: R.countdown(sw.secs); color: ST.C.ink; font.pixelSize: 13 * sw.k; font.weight: Font.Bold } } }

        // 4 tiles: the icon, then the time on teal tiles
        G { visible: sw.look === "tiles"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16 * sw.k; color: sw.teal }
        Row { visible: sw.look === "tiles"; anchors.verticalCenter: parent.verticalCenter; spacing: 2 * sw.k
            Repeater { model: R.tileDigits(sw.secs).slice(0, 2); Tile { required property var modelData; d: modelData } }
            T { text: ":"; color: sw.teal; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            Repeater { model: R.tileDigits(sw.secs).slice(2); Tile { required property var modelData; d: modelData } } }
    }
}
