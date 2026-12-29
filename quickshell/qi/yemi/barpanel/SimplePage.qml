// YEMI-Shell: the controls panel's simple page (owner, 2026-12-28; docs/BAR.md; Settings → Animated buttons off): plain buttons
// that switch with one press, an arrow on each for its card, and sliders for the brightness and the volume.
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchcontrols/notchcontrols.js" as C
import "barpanel.js" as P
import "motion.js" as M

Column {
    id: page
    property var model
    property real t: 0
    property bool moving: true
    property real from: -26
    signal open(string key, real x, real y)
    signal settings()
    readonly property var lk: QsSingletons.Look
    function has(key) { return !!model && model.buttons.indexOf(key) >= 0 }
    width: P.INNER; spacing: P.GAP

    component Arrow: Tap { id: arrow; property string to: ""; property color ink: page.lk.text; label: "Open the " + to + " card"; Icon { anchors.centerIn: parent; name: "next"; size: 14; line: 2.6; color: arrow.ink } }
    // one button: a press switches it, the arrow opens its card
    component Key: Item {
        id: key
        property string what: ""
        property string card: what
        property string name: P.button(what).name
        property string says: page.model ? page.model.says[what] : ""
        property string icon: "wifi"
        property bool on: !!page.model && page.model.on[what]
        property bool swings: false
        readonly property color ink: on ? page.lk.accentInk : page.lk.text
        width: (page.width - 10) / 2; height: 58
        Plate { anchors.fill: parent }
        Rectangle { anchors.fill: parent; radius: 20; color: page.lk.accent; opacity: key.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } } }
        Item { anchors.fill: parent; clip: true; Splash { id: light; x: 19; anchors.verticalCenter: parent.verticalCenter; moving: page.moving } }
        Tap {
            objectName: "key-" + (key.what === "display" ? "night" : key.what)
            width: parent.width - 36; height: parent.height; corner: 20; moving: page.moving; checked: key.on
            label: "Turn " + key.name + (key.on ? " off" : " on")
            onTapped: { light.go(); if (page.moving) jump.restart(); page.model.flip(key.what) }
            Item {
                id: ic
                property real dy: 0
                x: 14; y: (key.height - 20) / 2 + dy; width: 20; height: 20
                // Wi-Fi and Bluetooth have the bar's own icons, so the two always agree
                Icon { name: key.icon; size: 20; color: key.ink; visible: key.what !== "wifi" && key.what !== "bluetooth" }
                WifiMark { objectName: "keyWifi"; visible: key.what === "wifi"; size: 20; ink: key.ink; bars: page.model ? page.model.wifiBars : 3; crossed: !!page.model && !page.model.wifiOn; moving: page.moving }
                BluetoothMark { objectName: "keyBluetooth"; visible: key.what === "bluetooth"; size: 20; ink: key.ink; look: page.model ? page.model.blue : ({ kind: "bluetooth", crossed: false, faint: false }); moving: page.moving }
            }
            Column { x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44; spacing: 2
                Word { text: key.name; width: parent.width; color: key.ink }
                Word { text: key.says; width: parent.width; size: 12; strong: false; color: key.on ? page.lk.accentInk : page.lk.textSoft } }
            NumberAnimation { id: jump; property real p: 0; target: jump; property: "p"; from: 0; to: 1; duration: 600
                onPChanged: { if (key.swings) ic.rotation = M.keys(p, [[0, 0], [0.2, 18], [0.45, -14], [0.7, 7], [1, 0]]); else { ic.dy = M.hop(p).y; ic.scale = M.hop(p).scale } } }
        }
        Arrow { objectName: "more-" + (key.what === "display" ? "night" : key.what); x: parent.width - 36; width: 36; height: parent.height; to: key.name; ink: key.ink; moving: page.moving; onTapped: page.open(key.card, 0, 0) }
    }
    component Level: Item {
        id: lv
        property string what: ""
        property string name: ""
        property string icon: ""
        property real value: 0
        signal moved(real v)
        width: parent ? parent.width : 0; height: 46
        Icon { name: lv.icon; size: 19; anchors.verticalCenter: parent.verticalCenter; color: page.lk.text }
        RoundSlider { objectName: "level-" + lv.what; x: 31; width: parent.width - 31 - 12 - 34 - 12 - 30; anchors.verticalCenter: parent.verticalCenter; label: lv.name; value: lv.value; onMoved: v => lv.moved(v) }
        Word { x: parent.width - 76; width: 34; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; size: 13; elide: Text.ElideNone; text: C.percent(lv.value) + "%" }
        Arrow { objectName: "more-" + lv.what; x: parent.width - 30; width: 30; height: 36; anchors.verticalCenter: parent.verticalCenter; to: lv.name; moving: page.moving; onTapped: page.open(lv.what, 0, 0) }
    }

    Part {
        from: page.from; moving: page.moving; visible: page.has("wifi") || page.has("bluetooth")
        Grid { columns: 2; spacing: 10
            Key { what: "wifi"; icon: "wifi"; height: 64; visible: page.has("wifi") }
            Key { what: "bluetooth"; icon: "bluetooth"; height: 64; visible: page.has("bluetooth") } }
    }
    Part {
        order: 1; from: page.from; moving: page.moving; visible: (page.has("display") && page.model.lightThere) || page.has("volume")
        Plate {
            width: page.width; height: rows.height + 16
            Column { id: rows; x: 16; y: 8; width: parent.width - 22
                Level { what: "display"; name: "Brightness"; icon: "sun"; visible: page.has("display") && page.model.lightThere; value: page.model ? page.model.brightness : 0; onMoved: v => page.model.setBrightness(v) }
                Level { what: "volume"; name: "Volume"; icon: page.model && page.model.muted ? "mute" : "volume"; visible: page.has("volume"); value: page.model ? page.model.volume : 0; onMoved: v => page.model.setVolume(v) } }
        }
    }
    Part {
        order: 2; from: page.from; moving: page.moving; visible: page.has("quiet") || page.has("display") || page.has("awake") || page.has("battery")
        Grid { columns: 2; spacing: 10
            Key { what: "quiet"; icon: "bell"; swings: true; visible: page.has("quiet") }
            Key { what: "display"; name: "Night light"; says: on ? "On" : "Off"; icon: "moon"; swings: true; visible: page.has("display") }
            Key { what: "awake"; icon: "cup"; visible: page.has("awake") }
            Key { what: "battery"; name: "Saver"; says: on ? "On" : "Off"; icon: "battery"; visible: page.has("battery") } }
    }
    Part {
        order: 3; from: page.from; moving: page.moving
        Item { width: page.width; height: 38
            Word { objectName: "batteryLine"; x: 8; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; size: 13; strong: false; visible: page.has("battery"); text: page.model ? "Battery " + page.model.says.battery.replace(", saver on", "") : "" }
            SmallKey { objectName: "powerKey"; label: "Open the Power card: lock, sleep, restart, shut down"; icon: "power"; x: parent.width - 86; width: 38; height: 38; size: 18; moving: page.moving; onTapped: page.open("power", 0, 0) }
            SmallKey { objectName: "settingsKey"; label: "Open Settings"; icon: "gear"; x: parent.width - 40; width: 38; height: 38; size: 18; moving: page.moving; onTapped: page.settings() } }
    }
}
