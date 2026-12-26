// YEMI-Shell: the open card's layouts, in a row along the top of the island (owner, 2026-12-26: "an edit button at the
// top right or left corner ... on the top of that, it shows the different layouts"). The island grows by `extra` and
// the card slides down, so the row covers nothing. Only for cards with more than one design (carddesigns.js). The one
// in use is lit; picking one changes the card at once and is remembered. DesignKey.qml, in the island's corner, opens and
// closes it; it also closes when the page changes or the island closes.
import QtQuick
import Quickshell.Io
import "../../../singletons" as QsSingletons
import "carddesigns.js" as D

Item {
    id: row
    property int page: 0
    property string kind: ""
    property bool shown: true            // the island is open
    property bool still: false           // reduce motion
    property int gap: 12                 // the space the island's column puts under the row
    property bool open: false
    readonly property var lk: QsSingletons.Look
    readonly property var card: D.cardFor(page, kind)
    readonly property string design: card ? D.current(card, QsSingletons.Flags[card.flag]) : ""
    readonly property int full: 30
    readonly property int extra: open ? full + gap : 0      // how much taller the island is; it animates its own height
    property real t: open ? 1 : 0                          // in step with the island's own spring
    Behavior on t { NumberAnimation { duration: row.still ? 0 : 380; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

    function pick(key) { if (card) QsSingletons.Flags[card.flag] = key }
    onCardChanged: open = false
    onShownChanged: if (!shown) open = false

    // the edit key from outside (a keybind, or a check of the live island): qs ipc call islandLayouts toggle
    IpcHandler { target: "islandLayouts"; enabled: row.shown && !!row.card
                 function toggle(): string { row.open = !row.open; return row.card.card + " " + row.design } }

    implicitHeight: full * t
    visible: t > 0.001
    opacity: Math.max(0, Math.min(1, t * 1.6 - 0.6))
    enabled: open

    Row {
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
        spacing: 6
        Repeater {
            model: row.card ? row.card.designs : []
            Rectangle {
                id: name
                required property var modelData
                readonly property bool on: modelData[0] === row.design
                objectName: "design-" + modelData[0]
                height: row.full; radius: height / 2; width: word.implicitWidth + 28
                color: on ? row.lk.accent : hov.hovered ? row.lk.pillHover : row.lk.pill
                Behavior on color { ColorAnimation { duration: row.still ? 0 : 140 } }
                Text { id: word; anchors.centerIn: parent; text: name.modelData[1]; color: name.on ? row.lk.accentInk : row.lk.text
                       font.family: row.lk.font; font.pixelSize: row.lk.size.md; font.weight: Font.DemiBold }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: row.pick(name.modelData[0]) }
                Accessible.role: Accessible.RadioButton
                Accessible.name: "Layout: " + name.modelData[1]
                Accessible.checked: on
            }
        }
    }
}
