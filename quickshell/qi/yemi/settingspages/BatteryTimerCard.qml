// YEMI-Shell: Settings → Dynamic Island, "Battery and timer" (owner, 2026-12-27): the closed island's plain on/off extras, and the way to the page of
// the battery's messages (BatteryMessages.qml).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../notchpower/notchpower.js" as P

Look.Section {
    id: card
    objectName: "yemiBatteryTimer"
    signal openPage(string page)
    title: "Battery and timer"
    Look.LinkRow { objectName: "batteryLink"; Layout.fillWidth: true; label: "Battery messages"; hint: "The charger, and the levels it tells you about"
        value: P.levelsLine(QsSingletons.Flags.batteryLevels); onOpened: card.openPage("island-battery") }
    Look.SwitchTile { label: "Battery next to the clock"; hint: "Always there while the island rests"
        checked: QsSingletons.Flags.islandRestBattery; onToggled: on => QsSingletons.Flags.islandRestBattery = on }
    Look.SwitchTile { label: "Smart battery"; hint: "The battery shows itself now and then, then hides again"
        checked: QsSingletons.Flags.islandRestSmartBattery; onToggled: on => QsSingletons.Flags.islandRestSmartBattery = on }
    Look.SwitchTile { label: "Red last 10 seconds"; hint: "A timer pulses red just before it ends"
        checked: QsSingletons.Flags.islandRestTimerUrgent; onToggled: on => QsSingletons.Flags.islandRestTimerUrgent = on }
}
