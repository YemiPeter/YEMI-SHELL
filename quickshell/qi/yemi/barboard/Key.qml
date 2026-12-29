// YEMI-Shell: a small key of the board, a word or an icon (docs/BAR.md, step 6).
import QtQuick
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel

Panel.Tap {
    id: k
    property string name: ""
    property string icon: ""
    property bool strong: false               // in the accent: the one to press
    property real tall: 28
    property real most: 1000                  // no wider than this
    readonly property var lk: QsSingletons.Look
    label: name
    height: tall; width: icon !== "" ? tall : Math.min(most, Math.ceil(word.implicitWidth) + 24)
    Rectangle { anchors.fill: parent; radius: height / 2; color: k.strong ? k.lk.accent : k.hovered ? k.lk.lit : k.lk.pillHover }
    Panel.Word { id: word; visible: k.icon === ""; x: 12; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; text: k.name; size: 12; color: k.strong ? k.lk.accentInk : k.lk.text }
    Loader { active: k.icon !== ""; anchors.centerIn: parent; sourceComponent: Panel.Icon { name: k.icon; size: 15; line: 2.4; color: k.strong ? k.lk.accentInk : k.lk.text } }
}
