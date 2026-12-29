// YEMI-Shell: Settings → Dynamic Island → Battery messages: the page behind that row (BatteryTimerCard.qml).
import QtQuick
import QtQuick.Layouts
import qs.qi.ui.settings.widgets

ContentPage {
    pageTitle: "Battery messages"
    BatteryMessages { objectName: "batteryMessages"; Layout.fillWidth: true }
}
