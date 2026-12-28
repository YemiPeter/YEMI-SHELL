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
    Rectangle { anchors.fill: parent; radius: height / 2; color: k.strong ? k.lk.accent : k.hovered ? Qt.lighter(k.lk.lit, 1.15) : k.lk.lit }
    Word { id: word; anchors.centerIn: parent; text: k.name; size: 13; color: k.strong ? k.lk.accentInk : k.lk.text }
}
