// YEMI-Shell: Settings → Menu Bar → Date and time: the page behind that row (catalog.json
// "bar-datetime", a child of the Menu Bar page, so Back returns there). Its cards are in BarDateTimeCards.qml.
import QtQuick
import QtQuick.Layouts
import qs.qi.services
import qs.qi.ui.settings.widgets

ContentPage {
    pageTitle: "Date and time on the bar"
    BarDateTimeCards { Layout.fillWidth: true; topbar: ShellConfig.options.topbar }
}
