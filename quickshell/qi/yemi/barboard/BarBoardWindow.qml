// YEMI-Shell: the window of the board under the bar's date (docs/BAR.md, step 6). How it opens and closes: PopWindow.
import QtQuick
import "../barpanel" as Panel

Panel.PopWindow {
    id: root
    property var model
    what: "board"
    space: "yemi-bar-board"
    body: BarBoard { model: root.model }
}
