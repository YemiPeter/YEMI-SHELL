// YEMI-Shell: the bar's one button for Wi-Fi, Bluetooth and battery (owner, 2026-12-28; docs/BAR.md): a press opens the controls
// panel (qi/yemi/barpanel), another closes it. Settings, Menu Bar, Background takes the pill away and leaves the icons.
// When something changes it opens a little and the words slide by (BarSpeaker.qml); a press then opens the card it is about (Bar.qml).
// What it shows and its colours: bar.js. `model` is the panel's own BarModel, so the button and the panel always agree.
import QtQuick
import qs.qi.services
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "bar.js" as B
import "speak.js" as S

Item {
    id: key
    property var model: null
    property color barInk: "white"            // the bar's text colour (Settings, Colours)
    property string mode: "auto"
    property bool backed: QsSingletons.Flags.barBackground
    property bool open: false                 // its drawer is out: it is one piece with it
    property real warm: 0                     // how far the drawer has taken the accent (services/BarControls.qml)
    property bool moving: true                // the charging battery moves
    readonly property var lk: QsSingletons.Look
    readonly property var paint: B.paint(open, backed, mode, barInk, lk)
    readonly property var link: model.link
    property bool percent: QsSingletons.Flags.barBatteryPercent
    property color ink: paint.ink
    Behavior on ink { ColorAnimation { duration: ShellMotion.duration(180) } }
    readonly property color lean: Qt.rgba(lk.accent.r, lk.accent.g, lk.accent.b, open ? lk.drawerLean * warm : 0)
    property color ground: B.hole(paint, backed, open)
    readonly property color hole: Qt.tint(ground, lean)
    Behavior on ground { ColorAnimation { duration: ShellMotion.duration(180) } }
    property var saying: null                 // what it says now (speak.js)
    property bool hurry: false                // more waits to be said
    signal said(var item)                     // it went by often enough
    signal pressed()

    implicitWidth: Math.ceil(row.implicitWidth) + 28 + speaker.wide;       // whole pixels: its drawer is joined to its sides
    implicitHeight: B.HEIGHT
    Rectangle {
        anchors.fill: parent; radius: height / 2; color: key.paint.back
        Behavior on color { ColorAnimation { duration: ShellMotion.duration(180) } }
        Rectangle { objectName: "bar-lean"; anchors.fill: parent; radius: parent.radius; color: key.lean; visible: key.lean.a > 0 }
    }
    BarSpeaker {
        id: speaker
        objectName: "bar-speaker"
        x: 14; height: parent.height; opacity: row.opacity
        saying: key.saying; hurry: key.hurry; onFinished: item => key.said(item); moving: key.moving; ink: key.ink; alarm: B.tone(0, false, key.paint.ink)
    }
    Row {
        id: row
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 12
        opacity: press.containsMouse ? 0.75 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(120) } }
        Item {
            width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
            Panel.Icon { objectName: "bar-cable"; anchors.centerIn: parent; visible: key.link.kind === "cable"; name: "cable"; size: 17; line: 2.2; color: key.ink }
            Panel.WifiMark { objectName: "bar-wifi"; visible: key.link.kind === "wifi"; ink: key.ink; bars: key.link.bars; crossed: key.link.crossed; moving: key.moving }
        }
        Panel.BluetoothMark {
            objectName: "bar-bluetooth"
            visible: key.model.btThere; anchors.verticalCenter: parent.verticalCenter
            size: 17; ink: key.ink; look: key.model.blue; moving: key.moving
        }
        BarBattery {
            objectName: "bar-battery"
            visible: key.model.batteryThere; anchors.verticalCenter: parent.verticalCenter
            pct: key.model.battery.pct; plugged: key.model.battery.plugged; charging: key.model.battery.charging; moving: key.moving
            number: key.percent; ink: key.ink; hole: key.hole
            tone: plugged || pct <= 15 ? B.tone(pct, plugged, key.paint.ink) : key.ink
        }
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: key.pressed() }
    Accessible.role: Accessible.Button
    Accessible.name: (saying ? S.words(saying) + ". " : "") + B.words(link, model.wifiName, model.btThere ? model.blue : null, model.device ? model.device.name : "", model.batteryThere ? model.battery.pct : -1, model.battery.charging)
    Accessible.onPressAction: key.pressed()
}
