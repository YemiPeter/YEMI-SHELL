// YEMI-Shell: a timer running on the resting island (owner, 2026-12-26; notchrest.js TIMERS): the ring, the chip
// (the clock stays), the liquid's words, or flip tiles; red and big in the last 10 seconds. The liquid itself and the
// red pulse fill the island behind it (TimerBack). rosa's IslandPill shows it in place of its own timer.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: tf
    property string look: "ring"
    property real secsLeft: 0          // seconds left
    property real level: 0             // 0..1 of the time left
    property string name: "Timer"
    property bool running: true
    property bool urgentOn: true
    property color accent: "#bcaee0"
    property color well: "#141915"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property bool urgent: urgentOn && R.urgent(secsLeft, running)
    readonly property color tint: urgent ? "#ffd8d8" : "#ffa94d"
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * tf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component G: Text { font.family: ST.ICON_FONT; text: "\u{f051b}" }
    component Tile: Rectangle { property string d; width: 15 * tf.k; height: 24 * tf.k; radius: 5 * tf.k; color: tf.well
        border.width: 1; border.color: "#0affffff"
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: "#30000000" }
        T { anchors.centerIn: parent; text: parent.d; font.pixelSize: 15 * tf.k; font.weight: Font.Bold; color: tf.tint } }

    Row {
        id: row
        objectName: "timerFace-" + tf.look
        anchors.verticalCenter: parent.verticalCenter
        spacing: 11 * tf.k

        // 1 ring
        Item { visible: tf.look === "ring"; width: 28 * tf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * tf.k
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * tf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: tf.urgent ? "#ff6b6b" : "#ffa94d"; strokeWidth: 3 * tf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, tf.level)) } } }
            G { anchors.centerIn: parent; font.pixelSize: 13 * tf.k; color: tf.tint } }
        // 2 chip: the clock stays
        Row { visible: tf.showTime && (tf.look === "chip"); anchors.verticalCenter: parent.verticalCenter; spacing: 1
            T { text: tf.p.h; font.pixelSize: 17 * tf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * tf.k; font.weight: Font.Bold; color: tf.accent }
            T { text: tf.p.m; font.pixelSize: 17 * tf.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        // 3 liquid / 4 tiles: the icon first
        G { visible: tf.look === "liquid" || tf.look === "tiles"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16 * tf.k
            color: tf.look === "liquid" ? "white" : tf.tint }

        // the countdown
        T { objectName: "timerLeft"; visible: tf.look === "ring" || tf.look === "liquid"; anchors.verticalCenter: parent.verticalCenter
            text: R.countdown(tf.secsLeft); font.pixelSize: (tf.urgent ? 21 : 19) * tf.k; font.weight: Font.Bold
            color: tf.look === "liquid" ? "white" : tf.tint
            Behavior on font.pixelSize { NumberAnimation { duration: 200 } } }
        Rectangle { visible: tf.look === "chip"; anchors.verticalCenter: parent.verticalCenter; height: 26 * tf.k; radius: height / 2
            width: chipRow.implicitWidth + 18 * tf.k; color: tf.urgent ? "#ff6b6b" : "#ffa94d"
            Row { id: chipRow; anchors.centerIn: parent; spacing: 4 * tf.k
                G { font.pixelSize: 13 * tf.k; color: ST.C.ink; anchors.verticalCenter: parent.verticalCenter }
                T { objectName: "timerChip"; text: R.countdown(tf.secsLeft); color: ST.C.ink; font.pixelSize: 13 * tf.k; font.weight: Font.Bold } } }
        Row { visible: tf.look === "tiles"; anchors.verticalCenter: parent.verticalCenter; spacing: 2 * tf.k
            Repeater { model: R.tileDigits(tf.secsLeft).slice(0, 2); Tile { required property var modelData; d: modelData } }
            T { text: ":"; color: tf.tint; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            Repeater { model: R.tileDigits(tf.secsLeft).slice(2); Tile { required property var modelData; d: modelData } } }

        // the timer's name (ring and liquid)
        Text { objectName: "timerName"; visible: (tf.look === "ring" || tf.look === "liquid") && !tf.urgent; anchors.verticalCenter: parent.verticalCenter
               text: R.title(tf.name, 14); color: tf.look === "liquid" ? "#e6ece9" : "#a9b2ae"
               font.family: "Inter Display"; font.pixelSize: 12 * tf.k; font.weight: Font.DemiBold }
    }
}
