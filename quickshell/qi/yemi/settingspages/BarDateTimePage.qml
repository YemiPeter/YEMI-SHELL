// YEMI-Shell: Settings → Dynamic Island → Date and time → Design on the bar: the page behind that row (catalog.json
// "bar-datetime", a child of the Dynamic Island page, so Back returns there). Its cards are in BarDateTimeCards.qml.
import QtQuick
import QtQuick.Layouts
import qs.qi.ui.settings.widgets

ContentPage {
    pageTitle: "Date and time on the bar"
    BarDateTimeCards { Layout.fillWidth: true }
}
