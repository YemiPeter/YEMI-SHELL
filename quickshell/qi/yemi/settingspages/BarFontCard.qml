// YEMI-Shell: Settings → Bar & Island → Date and time → Font (owner, 2026-12-28): the four fonts for the date and time without a
// pill (Flags.barClockFont), each on a strip as the bar shows it.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock" as Bar
import "../barclock/barclock.js" as B

Look.Section {
    id: card
    readonly property date sample: new Date(2026, 11, 28, 14, 32)
    Repeater {
        model: B.FONTS
        Look.SettingRow {
            id: line
            required property var modelData
            objectName: "barFont-" + modelData.key
            kind: "pick"; label: modelData.label
            checked: B.font(QsSingletons.Flags.barClockFont).key === modelData.key
            onPressed: QsSingletons.Flags.barClockFont = modelData.key
            Rectangle {
                width: 150; height: 38; radius: 10; color: Qt.darker(card.lk.accent, 2.6)
                Bar.BarClock { anchors.centerIn: parent; look: "plain"; font: line.modelData.key; now: card.sample }
            }
        }
    }
}
