// YEMI-Shell: a Pomodoro running on the resting island (owner, 2026-12-26; notchrest.js POMODOROS): the ring (with
// the round dots), the chip (the clock stays) or the bar along the bottom. Focus is coral, breaks are blue; the face
// dims while paused. rosa's IslandPill shows it in place of the resting clock.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: pf
    property string look: "ring"
    property string phase: "focus"     // focus | break | longBreak
    property real secs: 0              // seconds left in this phase
    property real phaseSecs: 1500      // the phase's full length
    property int done: 0               // rounds finished so far
    property int rounds: 4             // rounds before the long break
    property bool running: true
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property bool onBreak: R.isBreak(phase)
    readonly property color tint: onBreak ? "#74c0fc" : "#ff7a59"
    readonly property string glyph: onBreak ? "\u{f0176}" : "\u{f09d1}"
    readonly property real remain: R.phaseLeft(secs, phaseSecs)
    readonly property int filled: R.roundsDone(done, rounds)
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * pf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component G: Text { font.family: ST.ICON_FONT; text: pf.glyph }

    Row {
        id: row
        objectName: "pomodoroFace-" + pf.look
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: pf.look === "bar" ? -2 * pf.k : 0
        spacing: (pf.look === "bar" ? 8 : 10) * pf.k
        opacity: pf.running ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // 1 ring: empties round the icon; the round dots after the time
        Item { visible: pf.look === "ring"; width: 28 * pf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; objectName: "pomodoroRing"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * pf.k
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * pf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: pf.tint; strokeWidth: 3 * pf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * pf.remain } } }
            G { anchors.centerIn: parent; font.pixelSize: 13 * pf.k; color: pf.tint } }
        T { objectName: "pomodoroTime"; visible: pf.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: R.countdown(pf.secs); font.pixelSize: 19 * pf.k; font.weight: Font.Bold; color: pf.tint }
        Row { objectName: "pomodoroDots"; visible: pf.look === "ring"; anchors.verticalCenter: parent.verticalCenter; spacing: 4 * pf.k
            Repeater { model: pf.rounds
                Rectangle { required property int index; objectName: "pomodoroDot"; width: 7 * pf.k; height: width; radius: width / 2
                    readonly property bool full: index < pf.filled
                    color: full ? pf.tint : index === pf.filled ? Qt.alpha(pf.tint, 0.5) : "#33ffffff" } } }

        // 2 chip: the clock stays, the phase and time on a chip
        Row { visible: pf.showTime && (pf.look === "chip"); anchors.verticalCenter: parent.verticalCenter; spacing: 1
            T { text: pf.p.h; font.pixelSize: 17 * pf.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * pf.k; font.weight: Font.Bold; color: pf.accent }
            T { text: pf.p.m; font.pixelSize: 17 * pf.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        Rectangle { visible: pf.look === "chip"; anchors.verticalCenter: parent.verticalCenter; height: 26 * pf.k; radius: height / 2
            width: chipRow.implicitWidth + 18 * pf.k; color: pf.tint
            Row { id: chipRow; anchors.centerIn: parent; spacing: 4 * pf.k
                G { font.pixelSize: 13 * pf.k; color: ST.C.ink; anchors.verticalCenter: parent.verticalCenter }
                T { objectName: "pomodoroChip"; text: R.phaseWord(pf.phase) + " " + R.countdown(pf.secs); color: ST.C.ink; font.pixelSize: 13 * pf.k; font.weight: Font.Bold } } }

        // 4 bar: the icon, the word and the time (the bar itself is below)
        G { visible: pf.look === "bar"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15 * pf.k; color: pf.tint }
        T { visible: pf.look === "bar"; anchors.verticalCenter: parent.verticalCenter; text: R.phaseWord(pf.phase); color: "#c8cad0" }
        T { objectName: "pomodoroBarTime"; visible: pf.look === "bar"; anchors.verticalCenter: parent.verticalCenter
            text: R.countdown(pf.secs); font.pixelSize: 17 * pf.k; font.weight: Font.Bold }
    }
    // 4 bar: a thin bar along the bottom fills as the phase runs
    Rectangle { objectName: "pomodoroBar"; visible: pf.look === "bar"; opacity: row.opacity
        x: -12 * pf.k; width: parent.width + 24 * pf.k; y: parent.height - 6 * pf.k; height: 3 * pf.k; radius: height / 2; color: "#24ffffff"
        Rectangle { objectName: "pomodoroBarFill"; width: parent.width * (1 - pf.remain); height: parent.height; radius: parent.radius; color: pf.tint
            Behavior on width { NumberAnimation { duration: 400 } } } }
}
