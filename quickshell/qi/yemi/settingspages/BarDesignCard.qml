// YEMI-Shell: Settings → Bar & Island → Date and time → Design (owner, 2026-12-28): the six ways to show the date and time on
// the bar, as pictures (Flags.barClock). The one without a pill has a font to pick, on its own page (BarFontCard.qml).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock" as Bar
import "../barclock/barclock.js" as B

Look.Section {
    id: card
    readonly property string design: B.design(QsSingletons.Flags.barClock)
    readonly property date sample: new Date(2026, 11, 28, 14, 32)
    columns: 2; pad: 12; gap: 10
    Text {
        objectName: "onIslandNote"
        visible: QsSingletons.Flags.islandShowsTime
        Layout.columnSpan: 2; Layout.fillWidth: true; Layout.margins: 6; wrapMode: Text.WordWrap
        text: "The island shows the date and time now, so the bar does not. Your pick here is used when they are back on the bar."
        color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: 13
    }
    Repeater {
        model: B.DESIGNS
        Rectangle {
            id: tile
            required property var modelData
            readonly property bool on: card.design === modelData.key
            function choose() { QsSingletons.Flags.barClock = modelData.key }
            objectName: "barDesign-" + modelData.key
            Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 96; radius: 16
            color: hov.hovered && !on ? card.lk.pillHover : card.lk.stage
            border.width: on || activeFocus ? 2 : 0; border.color: on ? card.lk.accent : card.lk.textDim
            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: "Date and time on the bar: " + modelData.label
            Accessible.checked: on
            Rectangle {
                x: 10; y: 10; width: parent.width - 20; height: 46; radius: 10; clip: true
                color: Qt.darker(card.lk.accent, 2.6)
                Bar.BarClock { anchors.centerIn: parent; look: tile.modelData.key; font: QsSingletons.Flags.barClockFont; now: card.sample }
            }
            Text { x: 13; y: 68; text: tile.modelData.label; color: card.lk.text; font.family: card.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { visible: tile.on; anchors.right: parent.right; anchors.rightMargin: 12; y: 67; text: "\u{f012c}"; color: card.lk.accent; font.family: card.lk.iconFont; font.pixelSize: 16 }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: tile.choose() }
            Keys.onSpacePressed: choose()
            Keys.onReturnPressed: choose()
        }
    }
}
