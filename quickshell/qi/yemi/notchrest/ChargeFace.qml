// YEMI-Shell: plugged in on the resting island (owner, 2026-12-26; notchrest.js CHARGES): the clock and a bolt, the
// clock and the bold battery, a ring to the level, the clock over green liquid (ChargeBack fills the island), or
// the time to full. Green; a tick when full. Low battery (mode "low") uses the same faces in amber, red at 10 %,
// with a lying battery (owner: "make it horizontal") and the time left. rosa's IslandPill shows it in place of the resting clock.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: cf
    property string look: "bolt"
    property string mode: "charge"     // charge | low
    property real secsToEmpty: 0
    property int pct: 0
    property bool full: false
    property real secsToFull: 0
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property bool low: mode === "low"
    readonly property bool crit: low && pct <= R.CRIT_PCT
    readonly property color tint: low ? R.lowTint(pct) : "#51cf66"
    readonly property string glyph: full ? "\u{f012c}" : "\u{f140b}"
    readonly property var p: R.parts(now)
    // at 10 % the battery blinks slowly, in steps: the island is not redrawn every frame on an empty battery
    property bool lit: true
    Timer { interval: 900; repeat: true; running: cf.visible && cf.crit; onTriggered: cf.lit = !cf.lit; onRunningChanged: if (!running) cf.lit = true }
    component LowBattery: BoldBattery { visible: cf.low; pct: cf.pct; hue: cf.tint; k: cf.k; anchors.verticalCenter: parent.verticalCenter
        opacity: cf.lit ? 1 : 0.6; Behavior on opacity { NumberAnimation { duration: 260 } } }
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * cf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
        style: cf.look === "liquid" ? Text.Raised : Text.Normal; styleColor: "#80000000" }     // a soft shadow over the liquid
    component G: Text { font.family: ST.ICON_FONT; text: cf.glyph }
    component Clock: Row { spacing: 1
        T { text: cf.p.h; font.pixelSize: 17 * cf.k; font.weight: Font.Bold }
        T { text: ":"; font.pixelSize: 17 * cf.k; font.weight: Font.Bold; color: cf.look === "liquid" ? "#f0f0f2" : cf.accent }
        T { text: cf.p.m; font.pixelSize: 17 * cf.k; font.weight: Font.Medium; color: cf.look === "liquid" ? "#f0f0f2" : "#a8aaa8" } }

    Row {
        id: row
        objectName: "chargeFace-" + cf.look
        anchors.verticalCenter: parent.verticalCenter
        spacing: (cf.look === "battery" ? 12 : cf.look === "liquid" ? 8 : 9) * cf.k

        // 1 bolt / 2 battery / 4 liquid: the clock first
        Clock { visible: cf.showTime && (cf.look === "bolt" || cf.look === "battery" || cf.look === "liquid"); anchors.verticalCenter: parent.verticalCenter }
        G { objectName: "chargeBolt"; visible: cf.look === "bolt" && !cf.low; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17 * cf.k; color: cf.tint
            SequentialAnimation on opacity { running: cf.visible && cf.look === "bolt" && !cf.low && !cf.full; loops: Animation.Infinite
                NumberAnimation { to: 0.45; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine } } }
        LowBattery { objectName: "lowBattery"; visible: cf.low && cf.look === "bolt" }
        BoldBattery { objectName: "chargeBattery"; visible: cf.look === "battery"; anchors.verticalCenter: parent.verticalCenter
            pct: cf.pct; charging: !cf.low && !cf.full; k: cf.k }
        T { objectName: "chargeLiquidPct"; visible: cf.look === "liquid"; anchors.verticalCenter: parent.verticalCenter
            text: R.inside(cf.pct) + "%"; font.pixelSize: 12 * cf.k; color: cf.low ? cf.tint : "#f0f0f2" }

        // 3 ring: to the level round the bolt
        Item { visible: cf.look === "ring"; width: 28 * cf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; objectName: "chargeRing"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * cf.k
                readonly property real fill: cf.full && !cf.low ? 1 : R.fill(cf.pct)
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * cf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: cf.tint; strokeWidth: 3 * cf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * ring.fill } } }
            G { visible: !cf.low; anchors.centerIn: parent; font.pixelSize: 13 * cf.k; color: cf.tint }
            LowBattery { objectName: "lowRingBattery"; anchors.verticalCenter: undefined; anchors.centerIn: parent; number: false; k: cf.k * 0.42 } }
        T { objectName: "chargeRingText"; visible: cf.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: cf.full && !cf.low ? "Full" : R.inside(cf.pct) + "%"; font.pixelSize: 18 * cf.k; font.weight: Font.Bold; color: cf.tint }
        T { visible: cf.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: cf.low ? (cf.crit ? "plug in now" : "plug in soon") : cf.full ? "you can unplug" : "charging"; color: "#a9b2ae"; font.pixelSize: 12 * cf.k }

        // 5 time: a bolt, the level, the time to full
        LowBattery { objectName: "lowTimeBattery"; visible: cf.low && cf.look === "time"; number: false; k: cf.k * 0.8 }
        G { visible: cf.look === "time" && !cf.low; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16 * cf.k; color: cf.tint }
        T { objectName: "chargeTimeLevel"; visible: cf.look === "time"; anchors.verticalCenter: parent.verticalCenter
            text: cf.full && !cf.low ? "Charged" : R.inside(cf.pct) + "%"; font.pixelSize: 16 * cf.k; font.weight: Font.Bold }
        T { objectName: "chargeTimeLeft"; visible: cf.look === "time" && text !== ""; anchors.verticalCenter: parent.verticalCenter
            text: cf.low ? (R.toEmpty(cf.secsToEmpty) || "low battery") : cf.full ? "100%" : R.toFull(cf.secsToFull) || "charging"; color: "#a9b2ae"; font.pixelSize: 12 * cf.k }
    }
}
