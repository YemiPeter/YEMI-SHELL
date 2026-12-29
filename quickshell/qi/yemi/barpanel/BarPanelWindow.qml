// YEMI-Shell: the window of the bar's controls panel (docs/BAR.md): under the button, on the screen whose button was pressed
// (services/BarControls.qml). How it opens and closes: PopWindow.
import QtQuick
import "../../../services" as QsServices

PopWindow {
    id: root
    property var model
    opened: QsServices.BarControls.controls
    space: "yemi-bar-controls"
    body: BarPanel { model: root.model; card: QsServices.BarControls.card }
}
