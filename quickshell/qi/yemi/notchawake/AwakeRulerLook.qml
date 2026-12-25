// YEMI-Shell: Stay awake, look A "ruler" (owner, 2026-12-25, the default): a big card with the state, the
// countdown and when it ends, and rosa's drag ruler (outlined in the coffee colour while on); a second card with
// the quick times and the big Start / Stop key.
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchawake.js" as A

Item {
    id: look
    objectName: "awakeRulerLook"
    property var page: null
    readonly property real u: page ? page.u : 1

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * look.u; elide: Text.ElideRight; textFormat: Text.PlainText; font.features: { "tnum": 1 } }

    NW.LiftCard {
        id: main
        u: look.u
        width: 500 * look.u; height: parent.height
        Rectangle { visible: look.page && look.page.on; anchors.fill: parent; radius: ST.R.card * look.u; color: "transparent"; border.width: 2; border.color: look.page ? look.page.tint : "white" }
        Item {
            anchors.fill: parent; anchors.margins: 16 * look.u
            Row {
                spacing: 10 * look.u
                AwakeParts.Badge { u: look.u }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    T { text: "Stay awake · " + (look.page && look.page.on ? "on" : "off"); font.pixelSize: ST.T.xl * look.u; font.weight: Font.DemiBold }
                    T { text: "Screen and computer stay awake"; color: ST.C.textDim }
                }
            }
            T {
                id: big
                objectName: "awakeBig"
                y: 48 * look.u
                text: !look.page ? "" : look.page.indefinite ? "∞" : look.page.on ? A.countdown(look.page.remainingMs) : A.length(look.page.chosen)
                font.pixelSize: ST.T.d3 * look.u * 1.1; font.weight: Font.DemiBold
                color: look.page && look.page.on ? look.page.tint : ST.C.text
            }
            T { anchors.left: big.right; anchors.leftMargin: 18 * look.u; anchors.baseline: big.baseline; color: ST.C.textDim; font.pixelSize: ST.T.lg * look.u
                text: !look.page ? "" : look.page.indefinite ? "until you turn it off" : look.page.on ? A.until(look.page.endsAt) : "pick a time" }
            AwakeRuler {
                objectName: "awakeRulerStrip"
                visible: look.page && !look.page.indefinite
                y: 114 * look.u; width: parent.width; height: 70 * look.u
                u: look.u; tint: look.page ? look.page.tint : "white"
                minutes: look.page ? look.page.minutes : 45
                onPicked: m => look.page.pick(m)
            }
            T { anchors.bottom: parent.bottom; color: ST.C.textDim
                text: look.page && look.page.indefinite ? "Pick a time to set an end" : "Drag the ruler to change the time" }
        }
    }
    NW.LiftCard {
        u: look.u
        x: main.width + A.GAP * look.u
        width: parent.width - x; height: parent.height
        Item {
            anchors.fill: parent; anchors.margins: 14 * look.u
            T { text: "Quick times"; color: ST.C.textDim }
            Grid {
                y: 24 * look.u; columns: 3; spacing: 8 * look.u
                Repeater {
                    model: A.PRESETS
                    AwakeParts.Pill {
                        required property int modelData
                        minutes: modelData; u: look.u; tint: look.page ? look.page.tint : "white"
                        lit: !!look.page && look.page.presetLit === modelData && (look.page.on || modelData > 0)
                        onPressed: look.page.start(modelData)
                    }
                }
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
