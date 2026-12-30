// YEMI-Shell: something in progress, on the resting island (owner, 2026-12-26: "3, 4, 5, 6"; notchrest.js PROGRESSES): bits
// (default: bits falling into a tray that fills, beside the clock), ring (a ring round an arrow, the number in big),
// parcel (a box on its way to the flag) or file (the file, its name and a bar). When the percentage is not known the
// number is how much has come so far and the picture only moves. It moves in steps on a timer, never on every frame.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: pf
    property string look: "bits"
    property var job: ({ src: "download", name: "", part: -1, bytes: 0 })
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normProgress(look)
    readonly property bool known: job.part >= 0
    property real part: known ? job.part : 0
    Behavior on part { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    readonly property string value: R.progressValue(job)
    readonly property string title: R.progressName(job)
    readonly property var p: R.parts(now)
    property int step: 0
    Timer { interval: 140; repeat: true; running: pf.visible; onTriggered: pf.step = (pf.step + 1) % 5040 }
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * pf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
    component Glyph: Text { font.family: ST.ICON_FONT; color: "#74c0fc" }
    component Name: T { text: pf.title; elide: Text.ElideMiddle; width: Math.min(implicitWidth, 120 * pf.k) }

    Row {
        id: row
        objectName: "progressFace-" + pf.face
        anchors.centerIn: parent
        height: parent.height
        spacing: 9 * pf.k

        // bits: into the tray
        Item { visible: pf.face === "bits"; width: 34 * pf.k; height: 34 * pf.k; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: 4
                Rectangle { required property int index
                    readonly property real t: ((pf.step + index * 5) % 14) / 14
                    x: [8, 16, 23, 12][index] * pf.k; y: (-1 + t * 17) * pf.k; width: [5, 5, 4, 4][index] * pf.k; height: width; radius: 1.5 * pf.k; color: "#74c0fc"
                    opacity: t > 0.8 ? (1 - t) * 5 : Math.min(1, 0.4 + t * 3) } }
            ClippingRectangle { x: 3 * pf.k; y: 16 * pf.k; width: 28 * pf.k; height: 15 * pf.k; bottomLeftRadius: 6 * pf.k; bottomRightRadius: 6 * pf.k; color: "#2f3340"
                Rectangle { objectName: "progressTray"; anchors.bottom: parent.bottom; width: parent.width; height: parent.height * (pf.known ? pf.part : 0.34 + 0.08 * Math.sin(pf.step * 0.35))
                    gradient: Gradient { GradientStop { position: 0; color: "#4dabf7" } GradientStop { position: 1; color: "#1864ab" } } } }
            Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#e9ecef"; strokeWidth: 1.8 * pf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap; startX: 3 * pf.k; startY: 15 * pf.k
                    PathLine { x: 3 * pf.k; y: 25 * pf.k } PathArc { x: 9 * pf.k; y: 31 * pf.k; radiusX: 6 * pf.k; radiusY: 6 * pf.k; direction: PathArc.Counterclockwise }
                    PathLine { x: 25 * pf.k; y: 31 * pf.k } PathArc { x: 31 * pf.k; y: 25 * pf.k; radiusX: 6 * pf.k; radiusY: 6 * pf.k; direction: PathArc.Counterclockwise } PathLine { x: 31 * pf.k; y: 15 * pf.k } } } }
        Row { visible: pf.showTime && (pf.face === "bits"); spacing: 1; height: parent.height
            T { text: pf.p.h; font.pixelSize: 17 * pf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * pf.k; font.weight: Font.Bold; color: pf.accent }
            T { text: pf.p.m; font.pixelSize: 17 * pf.k; font.weight: Font.Medium; color: "#a8aaa8" } }

        // ring
        Item { id: ring; visible: pf.face === "ring"; width: 30 * pf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * pf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: 13 * pf.k; radiusY: 13 * pf.k; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: "#4dabf7"; strokeWidth: 3 * pf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.width / 2; centerY: ring.width / 2; radiusX: 13 * pf.k; radiusY: 13 * pf.k; startAngle: pf.known ? -90 : (pf.step * 15) % 360; sweepAngle: pf.known ? 360 * pf.part : 90 } } }
            Glyph { anchors.centerIn: parent; text: R.progressGlyph(pf.job); font.pixelSize: 15 * pf.k } }

        // parcel: along the road
        Item { id: road; visible: pf.face === "parcel"; width: 128 * pf.k; height: parent.height
            readonly property real at: pf.known ? pf.part : 0.5 - 0.5 * Math.cos(pf.step * 0.07)
            Repeater { model: 15
                Rectangle { required property int index; x: (6 + index * 7.4) * pf.k; y: 28 * pf.k; width: 4 * pf.k; height: 2 * pf.k; radius: 1; color: pf.known && index / 14 <= pf.part ? "#ffa94d" : "#40ffffff" } }
            Repeater { model: 3
                Rectangle { required property int index; visible: road.at > 0.12 || pf.known; x: box.x - (10 + index * 3 + pf.step % 2) * pf.k; y: (13 + index * 4) * pf.k; width: 5 * pf.k; height: 1.6 * pf.k; radius: 1; color: "#80ffffff"; opacity: box.x > 14 * pf.k ? 1 : 0 } }
            Rectangle { id: box; objectName: "progressBox"; x: (2 + road.at * 88) * pf.k; y: (pf.step % 4 < 2 ? 10.5 : 11.5) * pf.k; width: 17 * pf.k; height: 16 * pf.k; radius: 3 * pf.k; border.width: 1; border.color: "#7a4a1c"
                gradient: Gradient { GradientStop { position: 0; color: "#e8a55f" } GradientStop { position: 1; color: "#b8702c" } }
                Rectangle { x: 6.5 * pf.k; y: 1; width: 4 * pf.k; height: parent.height - 2; color: "#f3d3a4" } }
            Glyph { x: 110 * pf.k; y: 9 * pf.k; text: "\u{f023c}"; font.pixelSize: 18 * pf.k; color: pf.known ? "#69db7c" : "#80ffffff" } }

        // file
        Rectangle { visible: pf.face === "file"; width: Math.max(24 * pf.k, badge.implicitWidth + 7 * pf.k); height: 28 * pf.k; radius: 5 * pf.k; anchors.verticalCenter: parent.verticalCenter
            gradient: Gradient { GradientStop { position: 0; color: "#74c0fc" } GradientStop { position: 1; color: "#1c7ed6" } }
            Text { id: badge; objectName: "progressBadge"; anchors.centerIn: parent; readonly property string ext: R.progressBadge(pf.job); text: ext || R.progressGlyph(pf.job)
                font.family: ext ? "Inter Display" : ST.ICON_FONT; font.pixelSize: (ext ? 10 : 16) * pf.k; font.weight: ext ? Font.Black : Font.Normal; color: "white" } }
        Column { visible: pf.face === "file"; anchors.verticalCenter: parent.verticalCenter; spacing: 4 * pf.k; width: 118 * pf.k
            Text { objectName: "progressName"; width: parent.width; text: pf.title; elide: Text.ElideMiddle; color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 13 * pf.k; font.weight: Font.DemiBold }
            ClippingRectangle { width: parent.width; height: 4 * pf.k; radius: 2 * pf.k; color: "#30ffffff"
                Rectangle { objectName: "progressBar"; height: parent.height; radius: height / 2; color: "#4dabf7"
                    width: parent.width * (pf.known ? pf.part : 0.34); x: pf.known ? 0 : parent.width * (0.33 - 0.33 * Math.cos(pf.step * 0.12)) } } }

        T { objectName: "progressValue"; text: pf.value; font.weight: pf.face === "bits" ? Font.DemiBold : Font.Bold
            font.pixelSize: ({ bits: 13, ring: 18, parcel: 15, file: 14 })[pf.face] * pf.k
            color: ({ bits: "#74c0fc", ring: "#a5d8ff", parcel: "#ffd8a8", file: "#a5d8ff" })[pf.face] }
        Name { visible: pf.face === "ring"; font.pixelSize: 12 * pf.k; color: "#a9b2ae" }
    }
}
