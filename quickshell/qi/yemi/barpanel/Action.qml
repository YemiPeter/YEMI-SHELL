// YEMI-Shell: a word to press in the controls panel (docs/BAR.md): Connect, Disconnect. `strong`: in the accent, the one to press.
import QtQuick
import "../../../singletons" as QsSingletons

Tap {
    id: k
    property string name: ""
    property bool strong: true
    readonly property var lk: QsSingletons.Look
    label: name
    height: 36; width: word.implicitWidth + 36
    Pill { anchors.fill: parent; strong: k.strong; hovered: k.hovered }
    Word { id: word; anchors.centerIn: parent; text: k.name; size: 13; color: k.strong ? k.lk.accentInk : k.lk.text }
}
