// YEMI-Shell: Settings → Dynamic Island, "Battery and timer" (owner, 2026-12-27): the closed island's plain on/off extras.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons

Look.Section {
    objectName: "yemiBatteryTimer"
    title: "Battery and timer"
    Look.SwitchTile { label: "Battery next to the clock"; hint: "Always there while the island rests"
        checked: QsSingletons.Flags.islandRestBattery; onToggled: on => QsSingletons.Flags.islandRestBattery = on }
    Look.SwitchTile { label: "Smart battery"; hint: "The battery shows itself now and then, then hides again"
        checked: QsSingletons.Flags.islandRestSmartBattery; onToggled: on => QsSingletons.Flags.islandRestSmartBattery = on }
    Look.SwitchTile { label: "Red last 10 seconds"; hint: "A timer pulses red just before it ends"
        checked: QsSingletons.Flags.islandRestTimerUrgent; onToggled: on => QsSingletons.Flags.islandRestTimerUrgent = on }
}
