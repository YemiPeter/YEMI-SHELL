// YEMI-Shell: running hot on the resting island (owner, 2026-12-26; notchrest.js HOTS): the clock and a flame with the
// degrees, a gauge, the clock over rising embers (HeatBack fills the island), or a fan turning with the real one.
// Amber, red from 95 degrees. rosa's IslandPill shows it in place of the resting clock while services/Heat says hot.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: hf
    property string look: "chip"
    property real temp: 0
    property int rpm: 0
    property int fanMax: 5000
    property bool hasFan: true
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normHot(look)
    readonly property color tint: R.heatTint(temp)
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * hf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
        style: hf.face === "embers" ? Text.Raised : Text.Normal; styleColor: "#80000000" }
    component G: Text { font.family: ST.ICON_FONT }

    Row {
        id: row
        objectName: "heatFace-" + hf.face
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9 * hf.k

        // chip and embers keep the clock
        Row { visible: hf.showTime && (hf.face === "chip" || hf.face === "embers"); spacing: 1; anchors.verticalCenter: parent.verticalCenter
            T { text: hf.p.h; font.pixelSize: 17 * hf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * hf.k; font.weight: Font.Bold; color: hf.accent }
            T { text: hf.p.m; font.pixelSize: 17 * hf.k; font.weight: Font.Medium; color: hf.face === "embers" ? "#f0f0f2" : "#a8aaa8" } }
        Rectangle { objectName: "heatChip"; visible: hf.face === "chip"; anchors.verticalCenter: parent.verticalCenter
            height: 24 * hf.k; radius: height / 2; width: chipRow.implicitWidth + 16 * hf.k; color: hf.tint
            Row { id: chipRow; anchors.centerIn: parent; spacing: 3 * hf.k
                G { text: "\u{f0238}"; font.pixelSize: 14 * hf.k; color: "#1b1c20"; anchors.verticalCenter: parent.verticalCenter }
                T { objectName: "heatChipText"; text: R.degrees(hf.temp); color: "#1b1c20"; font.pixelSize: 13 * hf.k; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter } } }

        Item { visible: hf.face === "gauge"; width: 28 * hf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: dial; objectName: "heatGauge"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * hf.k
                property real fill: R.heatFill(hf.temp)
                Behavior on fill { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * hf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: dial.c; centerY: dial.c; radiusX: dial.r; radiusY: dial.r; startAngle: 135; sweepAngle: 270 } }
                ShapePath { strokeColor: hf.tint; strokeWidth: 3 * hf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: dial.c; centerY: dial.c; radiusX: dial.r; radiusY: dial.r; startAngle: 135; sweepAngle: 270 * dial.fill } } }
            G { anchors.centerIn: parent; text: "\u{f050f}"; font.pixelSize: 14 * hf.k; color: hf.tint } }

        G { id: fan; objectName: "heatFan"; visible: hf.face === "fan"; anchors.verticalCenter: parent.verticalCenter
            text: "\u{f0210}"; font.pixelSize: 21 * hf.k; color: hf.tint
            // stepped 25 times a second, not every frame: the island must not add to the heat
            Timer { interval: 40; repeat: true; running: hf.visible && hf.face === "fan" && hf.rpm > 0
                onTriggered: fan.rotation = (fan.rotation + R.fanTurn(hf.rpm, hf.fanMax)) % 360 } }

        T { objectName: "heatDegrees"; visible: hf.face === "gauge" || hf.face === "fan"; anchors.verticalCenter: parent.verticalCenter
            text: R.degrees(hf.temp); font.pixelSize: 18 * hf.k; font.weight: Font.Bold; color: hf.tint }
        T { objectName: "heatWord"; visible: hf.face === "gauge" || hf.face === "fan"; anchors.verticalCenter: parent.verticalCenter
            text: hf.face === "fan" && hf.hasFan ? R.fanText(hf.rpm, true) : R.heatWord(hf.temp); color: "#a9b2ae"; font.pixelSize: 12 * hf.k }
        T { objectName: "heatSmall"; visible: hf.face === "embers"; anchors.verticalCenter: parent.verticalCenter
            text: R.degrees(hf.temp); font.pixelSize: 12 * hf.k }
    }
}
