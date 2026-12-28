// YEMI-Shell: Settings → Menu Bar, the first card (owner, 2026-12-28): one row per button of the bar's right side, each
// opening its own page of designs and options. Never pictures here. Date and time is the first; its page is
// BarDateTimePage.qml. The switch that moves them to the island is on the Dynamic Island page (DateTimeCard.qml).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../barclock/barclock.js" as B

Look.Section {
    id: card
    objectName: "yemiBarButtons"
    signal openPage(string page)
    title: "Right side"
    Look.LinkRow {
        objectName: "barDesignLink"
        Layout.fillWidth: true
        label: "Date and time"
        value: QsSingletons.Flags.islandShowsTime ? "On the island" : B.label(QsSingletons.Flags.barClock)
        onOpened: card.openPage("bar-datetime")
    }
    Look.SwitchTile {
        objectName: "barQuickSwitch"
        label: "Quick controls"
        hint: "One button for Wi-Fi, Bluetooth, brightness and volume"
        checked: QsSingletons.Flags.barQuick
        onToggled: on => QsSingletons.Flags.barQuick = on
    }
}
