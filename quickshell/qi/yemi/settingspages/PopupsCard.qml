// YEMI-Shell: Settings → Dynamic Island, "Pop-ups" (owner, 2026-12-27): what may pop up on the closed island, and for how
// long. The strip on top shows a sample of the pop-up under the pointer (else it goes round the ones that are on).
// `config` is rosa's IslandConfig, `prefs` rosa's Prefs (the weather switch). Logic in islandpage.js.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../notchevents/notchevents.js" as E
import "islandpage.js" as P

Look.Section {
    id: card
    objectName: "yemiPopups"
    property var config: null
    property var prefs: null
    property bool front: Window.active
    readonly property var lk: QsSingletons.Look
    title: "Pop-ups"
    function get(k) { return config ? config.s(k) : undefined }
    function pref(k) { return prefs ? prefs[k] : undefined }
    function isOn(e) { return P.eventOn(e, get, pref) }
    function write(e, on) { P.eventWrites(e, on).forEach(w => { if (w[0] === "pref") prefs.set(w[1], w[2]); else config.setStyle(w[1], w[2]) }); shown = e }
    function tintOf(e) { return E.look(e.id, {}, String(lk.accent)).tint }
    property var shown: P.events()[0]
    Timer { interval: 2200; repeat: true; running: card.front && card.visible && !strip.held
            onTriggered: { const on = P.events().filter(e => card.isOn(e)); if (on.length) card.shown = on[(on.findIndex(e => e.id === card.shown.id) + 1) % on.length] } }

    Rectangle {
        id: strip
        objectName: "popupStrip"
        property bool held: false
        readonly property bool on: card.isOn(card.shown)
        Layout.fillWidth: true; implicitHeight: 66; radius: 14; clip: true
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.darker(card.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(card.lk.accent, 3.6) } }
        Rectangle {
            anchors.centerIn: parent; width: words.implicitWidth + 28; height: 40; radius: 20; color: card.lk.stage; opacity: strip.on ? 1 : 0.45
            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            clip: true
            Row { id: words; anchors.centerIn: parent; spacing: 9
                Rectangle { width: 24; height: 24; radius: 12; anchors.verticalCenter: parent.verticalCenter; color: card.tintOf(card.shown)
                    Text { anchors.centerIn: parent; text: card.shown.glyph; font.family: card.lk.iconFont; font.pixelSize: 14; color: card.lk.ink } }
                Text { objectName: "popupWords"; anchors.verticalCenter: parent.verticalCenter; text: strip.on ? card.shown.say : card.shown.name + " is off"; color: card.lk.text
                       font.family: card.lk.font; font.pixelSize: card.lk.size.lg; font.weight: Font.DemiBold } }
        }
    }
    Repeater {
        model: P.GROUPS
        ColumnLayout {
            id: group
            required property var modelData
            Layout.fillWidth: true; spacing: 6
            Text { Layout.leftMargin: 4; text: group.modelData.name; color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: card.lk.size.sm }
            Flow {      // not a Grid: a tile left alone on its row takes the whole row
                id: tiles
                Layout.fillWidth: true; readonly property int columns: width > 620 ? 3 : 2; spacing: 8
                Repeater {
                    model: group.modelData.events
                    PickTile {
                        required property var modelData
                        required property int index
                        readonly property bool alone: tiles.columns === 2 && index % 2 === 0 && index === group.modelData.events.length - 1
                        objectName: "event-" + modelData.id
                        width: alone ? tiles.width : Math.floor((tiles.width - tiles.spacing * (tiles.columns - 1)) / tiles.columns)
                        label: modelData.name; glyph: modelData.glyph; tint: card.tintOf(modelData)
                        checked: card.isOn(modelData)
                        onToggled: on => card.write(modelData, on)
                        onHoveredChanged: { strip.held = hovered; if (hovered) card.shown = modelData }
                    }
                }
            }
        }
    }
    Look.Choice {
        objectName: "popupStay"
        Layout.fillWidth: true
        label: "How long they stay"; hint: "Notifications keep their own time"
        options: P.STAYS
        current: P.stay(card.get("dwellMs"))
        onPicked: key => { const s = P.stayFor(key); card.config.setStyle("dwellMs", s.dwell); card.config.setStyle("autoWideMs", s.wide) }
    }
}
