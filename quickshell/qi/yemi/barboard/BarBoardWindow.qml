// YEMI-Shell: the window of the board under the bar's date (docs/BAR.md, step 6). How it opens and closes: PopWindow.
import QtQuick
import "../../../services" as QsServices
import "../barpanel" as Panel

Panel.PopWindow {
    id: root
    property var model
    opened: QsServices.BarControls.board
    space: "yemi-bar-board"
    pivot: 0.82
    body: BarBoard { model: root.model }
}
