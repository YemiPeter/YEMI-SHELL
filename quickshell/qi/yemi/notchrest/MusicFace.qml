// YEMI-Shell: the resting island while music plays (owner, 2026-12-26; notchrest.js MUSIC): five faces. Round
// covers are discs and spin while playing; the square cover (song) stays still. rosa's IslandPill shows it in place
// of its own record and bars (patch rosarestmusic) and sizes the island to it.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: mf
    property string look: "clock"
    property string art: ""
    property string songTitle: ""
    property string artist: ""
    property bool playing: false
    property real progress: 0
    property color tint: "#ff8fa8"
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38        // everything scales with the island's height
    readonly property var p: R.parts(now)
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * mf.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; elide: Text.ElideRight }
    // the cover: round (a disc that spins while playing) or a still rounded square
    component Cover: Item {
        id: cv
        property real s: 20
        property bool round: true
        width: s; height: s
        // the round (or rounded) frame stays still; only the picture inside turns, smoothed, so the edge stays crisp
        ClippingRectangle {
            id: disc
            anchors.fill: parent; radius: cv.round ? width / 2 : width * 0.28
            antialiasing: true
            color: cv.round && mf.art === "" ? "#161616" : Qt.alpha(mf.tint, 0.35)
            Item {
                id: spinner
                objectName: "musicSpin"
                anchors.fill: parent
                antialiasing: true; smooth: true
                Image { anchors.fill: parent; source: mf.art; visible: mf.art !== ""; fillMode: Image.PreserveAspectCrop; asynchronous: true
                        smooth: true; mipmap: true; antialiasing: true
                        // loaded sharp: four times the size on screen, for the screen's scale
                        sourceSize: Qt.size(Math.ceil(cv.s * 4 * Screen.devicePixelRatio), Math.ceil(cv.s * 4 * Screen.devicePixelRatio)) }
                // no cover: a square shows a note; a disc is a little vinyl record (grooves and a coloured label)
                Text { anchors.centerIn: parent; visible: mf.art === "" && !cv.round; text: "\u{f075a}"; font.family: ST.ICON_FONT; font.pixelSize: cv.s * 0.5; color: "white" }
                Item { visible: mf.art === "" && cv.round; anchors.fill: parent
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.78; height: width; radius: width / 2; color: "transparent"; border.width: 0.6; border.color: "#33ffffff" }
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.62; height: width; radius: width / 2; color: "transparent"; border.width: 0.6; border.color: "#26ffffff" }
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.42; height: width; radius: width / 2; color: mf.tint
                        Rectangle { x: parent.width * 0.18; y: parent.height * 0.18; width: parent.width * 0.22; height: width; radius: width / 2; color: "#55ffffff" } } }
                NumberAnimation on rotation { running: cv.round && cv.visible && mf.visible; paused: running && !mf.playing; from: 0; to: 360; duration: 9000; loops: Animation.Infinite }
            }
            // the spindle hole (still, at the centre)
            Rectangle { visible: cv.round; anchors.centerIn: parent; width: 3.5 * mf.k; height: width; radius: width / 2; color: "#c0000000"; border.width: 0.5; border.color: "#70ffffff" }
        }
        // a faint rim so the disc's edge reads cleanly against the island
        Rectangle { visible: cv.round; anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: 1; border.color: "#1affffff"; antialiasing: true }
    }
    // the bars: they dance while playing, rest low when paused
    component Bars: Row {
        id: bars
        property color c: mf.tint
        spacing: 2.5 * mf.k
        Repeater {
            model: 5
            Rectangle {
                required property int index
                property real k: 0.35
                width: 3.5 * mf.k; radius: width / 2; color: bars.c; anchors.verticalCenter: parent.verticalCenter
                height: (4 + 15 * (mf.playing ? k : 0.15)) * mf.k
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                Timer { interval: 170 + index * 37; repeat: true; running: mf.playing && mf.visible
                        onTriggered: parent.k = 0.25 + Math.random() * 0.75 }
            }
        }
    }
    component Clock: Row { spacing: 1
        T { text: mf.p.h; font.pixelSize: 18 * mf.k; font.weight: Font.Bold }
        T { text: ":"; font.pixelSize: 18 * mf.k; font.weight: Font.Bold; color: mf.accent }
        T { text: mf.p.m; font.pixelSize: 18 * mf.k; font.weight: Font.Medium; color: "#a8aaa8" } }

    Row {
        id: row
        objectName: "musicFace-" + mf.look
        anchors.verticalCenter: parent.verticalCenter
        spacing: 13 * mf.k
        // 1 clock / 4 glow / 6 small: a spinning disc on the left
        Cover { visible: mf.look === "clock" || mf.look === "glow" || mf.look === "small"; objectName: "musicDisc"; s: 28 * mf.k; round: true; anchors.verticalCenter: parent.verticalCenter }
        // 2 song: a still square cover
        Cover { visible: mf.look === "song"; objectName: "musicCover"; s: 28 * mf.k; round: false; anchors.verticalCenter: parent.verticalCenter }
        // 3 record: a spinning record with a progress ring
        Item {
            visible: mf.look === "record"; objectName: "musicRecord"
            width: 30 * mf.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Shape { id: ring; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                readonly property real c: width / 2
                readonly property real r: width / 2 - 1.5 * mf.k
                ShapePath { strokeColor: Qt.alpha("#ffffff", 0.14); strokeWidth: 2.5 * mf.k; fillColor: "transparent"; PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: mf.tint; strokeWidth: 2.5 * mf.k; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: ring.c; centerY: ring.c; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, mf.progress)) } } }
            Rectangle { anchors.centerIn: parent; width: parent.width - 6 * mf.k; height: width; radius: width / 2; color: "#111"
                Cover { anchors.centerIn: parent; s: parent.width - 6 * mf.k; round: true } }
        }
        // the middle
        Clock { visible: mf.showTime && (mf.look === "clock" || mf.look === "glow"); anchors.verticalCenter: parent.verticalCenter }
        Column { visible: mf.look === "song"; anchors.verticalCenter: parent.verticalCenter; spacing: -2
            T { objectName: "musicTitle"; text: R.title(mf.songTitle, 22); font.pixelSize: 14 * mf.k; width: Math.min(implicitWidth, 170 * mf.k) }
            Text { text: R.title(mf.artist, 26); visible: mf.artist !== ""; color: "#9a98a3"; font.family: "Inter Display"; font.pixelSize: 11.5 * mf.k; font.weight: Font.Medium
                   width: Math.min(implicitWidth, 170 * mf.k); elide: Text.ElideRight } }
        T { visible: mf.look === "record"; text: R.title(mf.songTitle, 18); font.pixelSize: 14 * mf.k; width: Math.min(implicitWidth, 150 * mf.k); anchors.verticalCenter: parent.verticalCenter }
        Bars { anchors.verticalCenter: parent.verticalCenter; c: mf.look === "glow" ? Qt.lighter(mf.tint, 1.5) : mf.tint }
    }
}
