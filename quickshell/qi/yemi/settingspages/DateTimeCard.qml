// YEMI-Shell: Settings → Dynamic Island, "Date and time" (owner, 2026-12-28). A switch: off, the date and time are on the
// bar's right side and the closed island shows no clock; on, the island shows them and the bar's go. Never both
// (Flags.islandShowsTime). Turning it on picks the clock with the day under it, so the date comes along too; another
// clock can be picked in "Island designs". While the bar has them: the six designs as pictures (Flags.barClock), and the
// font of the design without a pill (Flags.barClockFont). Only for the Mac style: the Dynamic Island style has no bar.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock" as Bar
import "../barclock/barclock.js" as B

Look.Section {
    id: card
    objectName: "yemiDateTime"
    title: "Date and time"
    columns: 2
    readonly property var lk: QsSingletons.Look
    readonly property bool onBar: !QsSingletons.Flags.islandShowsTime
    readonly property string design: B.design(QsSingletons.Flags.barClock)
    readonly property date sample: new Date(2026, 11, 28, 14, 32)
    Look.SwitchTile {
        objectName: "islandTime"
        Layout.columnSpan: 2; Layout.fillWidth: true
        label: "Show on the island"
        hint: "On: the island shows them and the bar does not.  Off: only the bar shows them"
        checked: QsSingletons.Flags.islandShowsTime
        onToggled: on => {
            if (on) QsSingletons.Flags.islandRestClock = "day";
            QsSingletons.Flags.islandTime = on;
        }
    }
    Repeater {
        model: B.DESIGNS
        Rectangle {
            id: tile
            required property var modelData
            readonly property bool on: card.design === modelData.key
            function choose() { QsSingletons.Flags.barClock = modelData.key }
            objectName: "barDesign-" + modelData.key
            visible: card.onBar
            Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 92; radius: 14
            color: hov.hovered && !on ? card.lk.pill : card.lk.well
            border.width: on || activeFocus ? 2 : 0; border.color: on ? card.lk.accent : card.lk.textDim
            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: "Date and time on the bar: " + modelData.label
            Accessible.checked: on
            Rectangle {
                x: 10; y: 10; width: parent.width - 20; height: 44; radius: 9; clip: true
                color: Qt.darker(card.lk.accent, 2.6)
                Bar.BarClock { anchors.centerIn: parent; look: tile.modelData.key; font: QsSingletons.Flags.barClockFont; now: card.sample }
            }
            Text { x: 13; y: 65; text: tile.modelData.label; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.md; font.weight: Font.DemiBold }
            Text { visible: tile.on; anchors.right: parent.right; anchors.rightMargin: 12; y: 64; text: "\u{f012c}"; color: card.lk.accent; font.family: card.lk.iconFont; font.pixelSize: 16 }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: tile.choose() }
            Keys.onSpacePressed: tile.choose()
        }
    }
    // the font: only for the design without a pill, each name in its own letters
    Rectangle {
        objectName: "barFonts"
        visible: card.onBar && card.design === "plain"
        Layout.columnSpan: 2; Layout.fillWidth: true; implicitHeight: 40 + fonts.height + 12; radius: 14; color: card.lk.well
        Text { x: 14; y: 12; text: "Font"; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.md; font.weight: Font.DemiBold }
        Grid {
            id: fonts
            x: 12; y: 38; columns: 2; spacing: 8
            readonly property real w: (parent.width - 24 - 8) / 2
            Repeater {
                model: B.FONTS
                Rectangle {
                    id: fp
                    required property var modelData
                    readonly property bool on: B.font(QsSingletons.Flags.barClockFont).key === modelData.key
                    function choose() { QsSingletons.Flags.barClockFont = modelData.key }
                    objectName: "barFont-" + modelData.key
                    width: fonts.w; height: 38; radius: 11
                    color: on ? card.lk.accentSoft : fh.hovered ? card.lk.pillHover : card.lk.pill
                    border.width: on || activeFocus ? 1 : 0; border.color: on ? card.lk.accent : card.lk.textDim
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: "Font: " + modelData.label
                    Accessible.checked: on
                    Text { anchors.centerIn: parent; text: fp.modelData.label; color: card.lk.text; font.family: fp.modelData.family; font.pixelSize: fp.modelData.size; font.weight: fp.modelData.weight }
                    HoverHandler { id: fh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: fp.choose() }
                    Keys.onSpacePressed: fp.choose()
                }
            }
        }
    }
}
