// YEMI-Shell: D, the low battery card (owner's design, 2026-12-24), stepping up like E: at 20 % a calm
// amber card with the time left, at 10 % red with the minutes left and a Saver key (power saver mode),
// at 5 % "Battery critical · save your work" with the battery pulsing, held on the island until the
// laptop is plugged in (a tap on the island opens Home and hides it for a minute; the 10 %/5 % warning
// left alone for 30 s turns power saver on, services/PowerAlerts.qml). The battery is the owner's bar battery.
// Rosa's bigger card shows it for the "low" kind (patch rosapowerlow in qi/tools/qi-yemi.py).
import QtQuick
import QtQuick.Effects
import "../../island-shelf"
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchpower.js" as P
import "../notchwidgets" as NW

Item {
    id: card
    objectName: "notchLowCard"
    readonly property var pw: QsServices.PowerAlerts
    // the step being warned about (the lowest reached this discharge)
    readonly property int step: pw.warned > 0 ? pw.warned : (pw.step > 0 ? pw.step : 20)
    readonly property var words: P.lowText(step, pw.timeToEmpty)
    readonly property color hue: step === 20 ? P.AMBER : P.RED
    readonly property color cream: QsSingletons.Theme.cream

    // the battery in a soft circle; at 5 % it pulses
    Rectangle {
        id: badge
        anchors.left: parent.left; anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 40; height: 40; radius: 20
        // a raised grey key (pop-ups look A); the battery inside keeps its warning colour
        color: "transparent"
        NW.IconKey { anchors.fill: parent; size: 40; filled: false; z: -1 }
        SequentialAnimation on opacity {
            running: card.step === 5 && card.visible
            loops: Animation.Infinite
            NumberAnimation { to: 0.45; duration: 500; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
            onStopped: badge.opacity = 1
        }
        NotchBattery {
            anchors.centerIn: parent
            scale: 1.15
            level: card.pw.pct / 100
            plugged: false
        }
    }
    Column {
        anchors.left: badge.right; anchors.leftMargin: 12
        anchors.right: saverKey.visible ? saverKey.left : parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Row {
            spacing: 6
            Text {
                objectName: "notchLowTitle"
                text: card.words.title
                color: card.cream
                font.family: QsSingletons.Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
            }
            Text {
                text: card.pw.pct + "%"
                color: card.hue
                font.family: QsSingletons.Theme.font; font.pixelSize: 14; font.weight: Font.Bold; font.features: { "tnum": 1 }
            }
        }
        Text {
            objectName: "notchLowSub"
            width: parent.width
            text: card.words.sub   // the lit Saver key says when power saver is on
            color: "#8e8e93"; elide: Text.ElideRight
            font.family: QsSingletons.Theme.font; font.pixelSize: 12
        }
    }
    ShelfButton {
        id: saverKey
        objectName: "notchLowSaver"
        visible: card.words.saver
        anchors.right: parent.right; anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        // lit with a tick while power saver is on (the real mode, read back over D-Bus); a tap turns it off
        text: card.pw.saving ? "\u2713 Saver on" : "Saver"
        selected: card.pw.saving
        selectedColor: "#ff2f9e44"
        accessibleLabel: card.pw.saving ? "Power saver is on; turn it off" : "Turn on power saver"
        // raised like the island's other keys (2026-12-25)
        RectangularShadow { anchors.fill: parent; z: -1; radius: height / 2; offset.y: 2; blur: 8; color: "#b3000000" }
        onClicked: card.pw.saver()
    }
    // A tap anywhere else on the island opens Home (and hides the 5 % card for a minute): the island asks
    // here whether the tap was on the Saver key first (patch rosalowtap in qi/tools/qi-yemi.py).
    function hitsSaver(p) {
        if (!saverKey.visible) return false
        var q = saverKey.mapFromItem(null, p.x, p.y)
        return q.x >= 0 && q.y >= 0 && q.x <= saverKey.width && q.y <= saverKey.height
    }
    Component.onCompleted: card.pw.saverHit = card.hitsSaver
    Component.onDestruction: if (card.pw.saverHit === card.hitsSaver) card.pw.saverHit = null
}
