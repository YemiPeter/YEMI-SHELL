// YEMI-Shell: a key with a word on it, lit in the accent when it is the one in use, or the one to press. Click it, or press
// Space or Return.
import QtQuick
import "../singletons" as QsSingletons

Rectangle {
    id: key
    property string label: ""
    property bool lit: false
    property bool choice: false               // one of a few, read out like that
    signal pressed()
    readonly property var lk: QsSingletons.Look
    implicitHeight: 36; implicitWidth: word.implicitWidth + 32
    radius: height / 2
    color: lit ? lk.accent : hov.hovered ? lk.pillHover : lk.stage
    opacity: enabled ? 1 : 0.5
    border.width: activeFocus ? 2 : 0; border.color: lit ? lk.text : lk.accent
    Behavior on color { ColorAnimation { duration: 140 } }
    activeFocusOnTab: true
    Accessible.role: choice ? Accessible.RadioButton : Accessible.Button
    Accessible.name: label
    Accessible.checked: lit
    Accessible.onPressAction: pressed()
    Text { id: word; anchors.centerIn: parent; text: key.label; color: key.lit ? key.lk.accentInk : key.lk.text
           font.family: key.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: key.pressed() }
    Keys.onSpacePressed: pressed()
    Keys.onReturnPressed: pressed()
}
