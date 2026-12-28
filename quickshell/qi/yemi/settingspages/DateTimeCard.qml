// YEMI-Shell: Settings → Dynamic Island, "Date and time" (owner, 2026-12-28). A switch: off, the date and time are on the
// bar's right side and the closed island shows no clock; on, the island shows them and the bar's go. Never both
// (Flags.islandShowsTime). Turning it on picks the clock with the day under it, so the date comes along too; another
// clock can be picked in "Island designs". While the bar has them, one row opens their designs, on a page of their own
// (BarDateTimePage.qml). Only for the Mac style: the Dynamic Island style has no bar.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock/barclock.js" as B

Look.Section {
    id: card
    objectName: "yemiDateTime"
    signal openDesigns()
    title: "Date and time"
    Look.SwitchTile {
        objectName: "islandTime"
        label: "Show on the island"
        hint: "On: the island shows them and the bar does not.  Off: only the bar shows them"
        checked: QsSingletons.Flags.islandShowsTime
        onToggled: on => {
            if (on) QsSingletons.Flags.islandRestClock = "day";
            QsSingletons.Flags.islandTime = on;
        }
    }
    Look.LinkRow {
        objectName: "barDesignLink"
        Layout.fillWidth: true
        visible: !QsSingletons.Flags.islandShowsTime
        label: "Design on the bar"
        value: B.label(QsSingletons.Flags.barClock)
        onOpened: card.openDesigns()
    }
}
