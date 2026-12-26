// YEMI-Shell: Stay awake, look B "dial" (owner, 2026-12-25): a dial you turn like a kitchen timer (one turn is
// two hours, on a five-minute grid) with the time in the middle; beside it the quick times, - and + by five
// minutes, and the big Start / Stop key.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchawake.js" as A
import "../../../singletons" as QsSingletons

Item {
    id: look
    objectName: "awakeDialLook"
    property var page: null
    readonly property real u: page ? page.u : 1
    readonly property real part: !page ? 0 : page.indefinite ? 1 : A.dialPart(page.on ? page.remainingMs / 60000 : page.chosen)

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * look.u; elide: Text.ElideRight; textFormat: Text.PlainText; font.features: { "tnum": 1 } }

    NW.LiftCard {
        id: dialCard
        u: look.u
        width: 300 * look.u; height: parent.height
        Rectangle { visible: look.page && look.page.on; anchors.fill: parent; radius: ST.R.card * look.u; color: "transparent"; border.width: 2; border.color: look.page ? look.page.tint : "white" }
        Item {
            id: dial
            objectName: "awakeDial"
            anchors.centerIn: parent
            width: 196 * look.u; height: width
            readonly property real r: width / 2 - 14 * look.u
            readonly property real knobA: (-90 + 360 * look.part) * Math.PI / 180
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: QsSingletons.IslandTint.track; strokeWidth: 14 * look.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: dial.width / 2; centerY: dial.height / 2; radiusX: dial.r; radiusY: dial.r; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: look.page ? look.page.tint : "white"; strokeWidth: 14 * look.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: dial.width / 2; centerY: dial.height / 2; radiusX: dial.r; radiusY: dial.r; startAngle: -90; sweepAngle: 360 * look.part } }
            }
            Rectangle {
                visible: look.page && !look.page.indefinite
                x: dial.width / 2 + dial.r * Math.cos(dial.knobA) - width / 2
                y: dial.height / 2 + dial.r * Math.sin(dial.knobA) - height / 2
                width: 26 * look.u; height: width; radius: width / 2; color: "white"
                RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
            }
            Column {
                anchors.centerIn: parent
                T { objectName: "awakeDialTime"; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: ST.T.d2 * look.u * 1.1; font.weight: Font.DemiBold
                    color: look.page && look.page.on ? look.page.tint : ST.C.text
                    text: !look.page ? "" : look.page.indefinite ? "∞" : look.page.on ? A.countdown(look.page.remainingMs).replace(/^0:/, "") : A.length(look.page.chosen) }
                T { anchors.horizontalCenter: parent.horizontalCenter; color: ST.C.textDim
                    text: !look.page ? "" : look.page.indefinite ? "until you turn it off" : look.page.on ? A.until(look.page.endsAt) : "turn to set" }
            }
            // turn it: drag round the ring
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                function at(m) { return A.dialMinutes(A.angleAt(m.x, m.y, width / 2, height / 2)) }
                onPressed: m => look.page.chosen = at(m)
                onPositionChanged: m => { if (pressed) look.page.chosen = at(m) }
                onReleased: m => look.page.pick(at(m))
            }
            Accessible.role: Accessible.Dial; Accessible.name: "Stay awake for"
        }
    }
    NW.LiftCard {
        u: look.u
        x: dialCard.width + A.GAP * look.u
        width: parent.width - x; height: parent.height
        Item {
            anchors.fill: parent; anchors.margins: 16 * look.u
            Row {
                spacing: 10 * look.u
                AwakeParts.Badge { u: look.u }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    T { text: "Stay awake · " + (look.page && look.page.on ? "on" : "off"); font.pixelSize: ST.T.xl * look.u; font.weight: Font.DemiBold }
                    T { text: "Turn the dial: one full turn is 2 hours"; color: ST.C.textDim }
                }
            }
            Row {
                y: 56 * look.u; spacing: 8 * look.u
                Repeater {
                    model: [15, 30, 60, 120, 240, -1]
                    AwakeParts.Pill {
                        required property int modelData
                        minutes: modelData; u: look.u; tint: look.page ? look.page.tint : "white"
                        lit: !!look.page && look.page.presetLit === modelData && (look.page.on || modelData > 0)
                        onPressed: look.page.start(modelData)
                    }
                }
            }
            Row {
                y: 104 * look.u; spacing: 10 * look.u
                NW.RaisedKey { size: 34 * look.u; filled: false; glyph: "\u{f0374}"; Accessible.name: "Five minutes less"
                               onPressed: look.page.pick(look.page.minutes - 5) }
                T { anchors.verticalCenter: parent.verticalCenter; text: "5 min"; font.pixelSize: ST.T.lg * look.u }
                NW.RaisedKey { size: 34 * look.u; filled: false; glyph: "\u{f0415}"; Accessible.name: "Five minutes more"
                               onPressed: look.page.pick(look.page.minutes + 5) }
            }
            AwakeParts.Go {
                anchors.bottom: parent.bottom
                u: look.u; tint: look.page ? look.page.tint : "white"
                on: !!look.page && look.page.on
                onPressed: look.page.on ? look.page.stop() : look.page.start(look.page.chosen)
            }
        }
    }
}
