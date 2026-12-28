// YEMI-Shell: the shell's switch, as drawn for the bar's panel and for Settings (docs/BAR.md): the accent when on, a dark hole
// with a dim knob when off. The knob follows its height. Click or press Space.
import QtQuick
import "../singletons" as QsSingletons

Rectangle {
    id: sw
    property bool checked: false
    property real u: 1
    signal toggled(bool on)
    readonly property var lk: QsSingletons.Look
    implicitWidth: 46 * u; implicitHeight: 26 * u; radius: height / 2
    color: checked ? lk.accent : lk.groove
    Behavior on color { ColorAnimation { duration: 160 } }
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: Qt.lighter(lk.accent, 1.3)
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    Rectangle {
        width: parent.height - 6 * sw.u; height: width; radius: width / 2; y: 3 * sw.u
        x: sw.checked ? parent.width - width - 3 * sw.u : 3 * sw.u
        color: sw.checked ? sw.lk.accentInk : sw.lk.textDim
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    TapHandler { onTapped: sw.toggled(!sw.checked) }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    Keys.onSpacePressed: sw.toggled(!sw.checked)
}
