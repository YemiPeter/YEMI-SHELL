// YEMI-Shell: Stay awake, look C "cup" (owner, 2026-12-25): a coffee cup that is full when it starts and empties
// as the time runs out (always full when on until turned off; steam while on), the time left under it; beside it
// the quick times and a slim ruler, the Start / Stop key, and Today: how long the switch kept the computer awake
// today and in how many turns (KeepAwake counts it, the bar's coffee cup too).
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchawake.js" as A

Item {
    id: look
    objectName: "awakeCupLook"
    property var page: null
    readonly property real u: page ? page.u : 1
    property real fill: page ? A.cupFill(page.remainingMs, page.totalMs, page.on, page.indefinite) : 0
    Behavior on fill { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * look.u; elide: Text.ElideRight; textFormat: Text.PlainText; font.features: { "tnum": 1 } }

    NW.LiftCard {
        id: cupCard
        u: look.u
        width: 250 * look.u; height: parent.height
        Rectangle { visible: look.page && look.page.on; anchors.fill: parent; radius: ST.R.card * look.u; color: "transparent"; border.width: 2; border.color: look.page ? look.page.tint : "white" }
        Item {
            id: cup
            objectName: "awakeCup"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16 * look.u; width: 150 * look.u; height: width
            readonly property real k: look.u
            // the mug
            Rectangle {
                id: mug
                x: 18 * cup.k; y: 30 * cup.k; width: 100 * cup.k; height: 110 * cup.k; radius: 18 * cup.k; color: "#e8e2d8"
                Rectangle {   // the coffee
                    objectName: "awakeCoffee"
                    x: 8 * cup.k; width: parent.width - 16 * cup.k
                    readonly property real full: parent.height - 16 * cup.k
                    height: full * look.fill; y: 8 * cup.k + full * (1 - look.fill)
                    radius: 10 * cup.k
                    gradient: Gradient { GradientStop { position: 0; color: "#a06a3c" } GradientStop { position: 1; color: "#5a3820" } }
                }
                Rectangle { x: 8 * cup.k; y: 8 * cup.k; width: parent.width - 16 * cup.k; height: parent.height - 16 * cup.k; radius: 10 * cup.k
                            color: "transparent"; border.width: 2; border.color: "#c9c1b5" }
            }
            Rectangle { x: 112 * cup.k; y: 58 * cup.k; width: 30 * cup.k; height: 46 * cup.k; radius: 16 * cup.k; color: "transparent"
                        border.width: 9 * cup.k; border.color: "#e8e2d8" }
            // steam while on
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    visible: look.page && look.page.on
                    x: (46 + index * 20) * cup.k; width: 4 * cup.k; height: 18 * cup.k; radius: 2 * cup.k; color: "#55ffffff"
                    y: (6 + (index % 2) * 6) * cup.k
                    SequentialAnimation on opacity {
                        running: visible && look.visible; loops: Animation.Infinite
                        PauseAnimation { duration: index * 300 }
                        NumberAnimation { from: 0.2; to: 0.8; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.8; to: 0.2; duration: 900; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 16 * look.u
            T { objectName: "awakeCupLeft"; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: ST.T.d1 * look.u * 0.92; font.weight: Font.DemiBold
                color: look.page && look.page.on ? look.page.tint : ST.C.text
                text: !look.page ? "" : look.page.indefinite ? "Always on" : look.page.on ? A.left(look.page.remainingMs) : "Off" }
            T { anchors.horizontalCenter: parent.horizontalCenter; color: ST.C.textDim
                text: !look.page ? "" : look.page.indefinite ? "until you turn it off" : look.page.on ? A.until(look.page.endsAt) : "pick a time to fill it" }
        }
    }
    NW.LiftCard {
        id: how
        u: look.u
        x: cupCard.width + A.GAP * look.u
        width: parent.width - x; height: 120 * look.u
        Item {
            anchors.fill: parent; anchors.margins: 14 * look.u
            T { text: "How long"; color: ST.C.textDim }
            Row {
                y: 22 * look.u; spacing: 8 * look.u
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
            AwakeRuler {
                anchors.bottom: parent.bottom; width: parent.width; height: 34 * look.u
                compact: true; u: look.u; tint: look.page ? look.page.tint : "white"
                minutes: look.page ? look.page.minutes : 45
                onPicked: m => look.page.pick(m)
            }
        }
    }
    NW.LiftCard {
        u: look.u
        x: how.x; y: how.height + A.GAP * look.u
        width: (how.width - A.GAP * look.u) / 2; height: parent.height - y
        Item {
            anchors.fill: parent; anchors.margins: 14 * look.u
            AwakeParts.Go {
                u: look.u; size: 48; tint: look.page ? look.page.tint : "white"
                on: !!look.page && look.page.on
                onPressed: look.page.on ? look.page.stop() : look.page.start(look.page.chosen)
            }
            T { anchors.bottom: parent.bottom; width: parent.width; color: ST.C.textDim; wrapMode: Text.Wrap; maximumLineCount: 2
                text: "The bar's coffee cup is the same switch" }
        }
    }
    NW.LiftCard {
        u: look.u
        x: how.x + (how.width + A.GAP * look.u) / 2; y: how.height + A.GAP * look.u
        width: (how.width - A.GAP * look.u) / 2; height: parent.height - y
        Item {
            anchors.fill: parent; anchors.margins: 14 * look.u
            Row { spacing: 8 * look.u
                Text { text: "\u{f0594}"; font.family: ST.ICON_FONT; font.pixelSize: 16 * look.u; color: look.page ? look.page.tint : "white" }
                T { text: "Today"; color: ST.C.textDim } }
            T { objectName: "awakeToday"; y: 26 * look.u; text: look.page ? A.today(look.page.todayMs) : ""; font.pixelSize: ST.T.d1 * look.u * 0.92; font.weight: Font.DemiBold }
            T { anchors.bottom: parent.bottom; color: ST.C.textDim; text: look.page ? A.sessionsLine(look.page.todaySessions) : "" }
        }
    }
}
