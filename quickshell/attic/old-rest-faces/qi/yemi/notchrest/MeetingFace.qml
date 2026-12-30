// YEMI-Shell: a meeting about to start, on the resting island (owner, 2026-12-26; notchrest.js MEETINGS): the ring,
// the Join button, the app's colour or the big minutes. Purple before it starts, green once it has; a tap on the
// island joins it (qi-yemi.py rosawinmeeting). rosa's IslandPill shows it in place of the resting clock.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: mf
    property string look: "ring"
    property string title: "Meeting"
    property string link: ""
    property real startMs: 0
    property real nowMs: Date.now()
    property real progress: 0          // 0..1 over the 5 minutes before
    property real h: 38
    readonly property real k: h / 38
    readonly property int mins: R.minsTo(startMs, nowMs)
    readonly property bool started: mins <= 0
    readonly property color tint: started ? "#51cf66" : "#9775fa"
    readonly property string when: R.meetWhen(mins)
    readonly property var app: R.meetApp(link)
    readonly property var big: R.bigParts(mins)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * mf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    component G: Text { font.family: ST.ICON_FONT; text: "\u{f0567}" }

    Row {
        id: row
        objectName: "meetingFace-" + mf.look
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10 * mf.k

        // 1 ring: fills over the last 5 minutes round the video icon
        Item { visible: mf.look === "ring"; width: 28 * mf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; objectName: "meetingRing"; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 2 * mf.k
                readonly property real fill: mf.started ? 1 : Math.max(0, Math.min(1, mf.progress))
                ShapePath { strokeColor: "#24ffffff"; strokeWidth: 3 * mf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: mf.tint; strokeWidth: 3 * mf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * ring.fill } } }
            G { anchors.centerIn: parent; font.pixelSize: 13 * mf.k; color: mf.tint } }
        T { objectName: "meetingWhen"; visible: mf.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: mf.when; font.pixelSize: (mf.mins < 0 ? 15 : 18) * mf.k; font.weight: Font.Bold; color: mf.tint }
        T { objectName: "meetingTitle"; visible: mf.look === "ring"; anchors.verticalCenter: parent.verticalCenter
            text: R.title(mf.title, 16); color: "#a9b2ae"; font.pixelSize: 12 * mf.k }

        // 3 join: the name, when under it, a green Join button
        Column { visible: mf.look === "join"; anchors.verticalCenter: parent.verticalCenter; spacing: -1 * mf.k
            T { text: R.title(mf.title, 18); font.pixelSize: 13 * mf.k }
            T { text: mf.when; font.pixelSize: 11 * mf.k; color: mf.tint } }
        Rectangle { objectName: "meetingJoin"; visible: mf.look === "join"; anchors.verticalCenter: parent.verticalCenter
            height: 24 * mf.k; radius: height / 2; width: joinRow.implicitWidth + 18 * mf.k; color: "#51cf66"
            Row { id: joinRow; anchors.centerIn: parent; spacing: 4 * mf.k
                G { font.pixelSize: 13 * mf.k; color: ST.C.ink; anchors.verticalCenter: parent.verticalCenter }
                T { text: "Join"; color: ST.C.ink; font.pixelSize: 13 * mf.k; font.weight: Font.Bold } } }

        // 4 app: a badge in the app's colour, the name, when
        Rectangle { objectName: "meetingApp"; visible: mf.look === "app"; anchors.verticalCenter: parent.verticalCenter
            width: 22 * mf.k; height: width; radius: 6 * mf.k; color: mf.app.color
            G { anchors.centerIn: parent; font.pixelSize: 13 * mf.k; color: "white" } }
        T { visible: mf.look === "app"; anchors.verticalCenter: parent.verticalCenter; text: R.title(mf.title, 16) }
        T { visible: mf.look === "app"; anchors.verticalCenter: parent.verticalCenter; text: mf.when; color: mf.tint; font.weight: Font.Bold }

        // 5 big: the minutes big, the word and the name beside them
        T { objectName: "meetingBig"; visible: mf.look === "big"; anchors.verticalCenter: parent.verticalCenter
            text: mf.big[0]; font.pixelSize: 24 * mf.k; font.weight: Font.Black; color: mf.tint }
        Column { visible: mf.look === "big"; anchors.verticalCenter: parent.verticalCenter; spacing: -2 * mf.k
            T { text: mf.big[1]; font.pixelSize: 11 * mf.k; color: "#a9b2ae" }
            T { text: R.title(mf.title, 18); font.pixelSize: 13 * mf.k } }
    }
}
