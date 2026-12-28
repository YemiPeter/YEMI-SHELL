// YEMI-Shell: what the "Date and time on the bar" page holds (owner, 2026-12-28): the date and the clock, a switch each
// (`topbar`: ShellConfig's), the six designs as pictures (Flags.barClock) and, for the design without a pill, its font
// (Flags.barClockFont).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock" as Bar
import "../barclock/barclock.js" as B

ColumnLayout {
    id: card
    spacing: 14
    property var topbar: null
    readonly property var lk: QsSingletons.Look
    readonly property string design: B.design(QsSingletons.Flags.barClock)
    readonly property date sample: new Date(2026, 11, 28, 14, 32)

    Look.Section {
        Layout.fillWidth: true
        title: "What it shows"
        columns: 2
        Text {
            objectName: "onIslandNote"
            visible: QsSingletons.Flags.islandShowsTime
            Layout.columnSpan: 2; Layout.fillWidth: true; Layout.leftMargin: 4; wrapMode: Text.WordWrap
            text: "The island shows the date and time now, so the bar does not. What you pick here is used when they are back on the bar."
            color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: card.lk.size.sm
        }
        Look.SwitchTile {
            objectName: "barDate"
            Layout.preferredWidth: 1
            label: "Date"; hint: "Day and month"
            checked: !!card.topbar && card.topbar.clockTextVisible; onToggled: on => card.topbar.clockTextVisible = on
        }
        Look.SwitchTile {
            objectName: "barTime"
            Layout.preferredWidth: 1
            label: "Clock"; hint: "Hours and minutes"
            checked: !!card.topbar && card.topbar.clockVisible; onToggled: on => card.topbar.clockVisible = on
        }
    }

    Look.Section {
        Layout.fillWidth: true
        title: "Design"
        columns: 2
        Repeater {
            model: B.DESIGNS
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool on: card.design === modelData.key
                function choose() { QsSingletons.Flags.barClock = modelData.key }
                objectName: "barDesign-" + modelData.key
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
    }

    // each name in its own letters
    Look.Section {
        objectName: "barFonts"
        visible: card.design === "plain"
        Layout.fillWidth: true
        title: "Font"
        columns: 2
        Repeater {
            model: B.FONTS
            Rectangle {
                id: fp
                required property var modelData
                readonly property bool on: B.font(QsSingletons.Flags.barClockFont).key === modelData.key
                function choose() { QsSingletons.Flags.barClockFont = modelData.key }
                objectName: "barFont-" + modelData.key
                Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 44; radius: 11
                color: on ? card.lk.accentSoft : fh.hovered ? card.lk.pillHover : card.lk.well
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
