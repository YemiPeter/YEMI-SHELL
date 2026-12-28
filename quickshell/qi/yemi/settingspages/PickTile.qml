// YEMI-Shell: a tile that is on (lit) or off (dim), with an icon; the whole tile is the button.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    id: pt
    property string label: ""
    property string glyph: ""
    property color tint: lk.accent
    property bool checked: false
    readonly property alias hovered: hov.hovered
    signal toggled(bool on)
    readonly property var lk: QsSingletons.Look
    implicitHeight: 44; radius: 14
    color: checked ? hov.hovered ? Qt.lighter(lk.pillHover, 1.12) : lk.pillHover : hov.hovered ? lk.pill : lk.stage
    border.width: activeFocus ? 2 : 0; border.color: Qt.lighter(lk.accent, 1.3)
    Behavior on color { ColorAnimation { duration: 140 } }
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: checked
    Rectangle {
        x: 9; anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 26; radius: 13
        color: pt.checked ? pt.tint : pt.lk.track
        Behavior on color { ColorAnimation { duration: 140 } }
        Text { anchors.centerIn: parent; text: pt.glyph; font.family: pt.lk.iconFont; font.pixelSize: 15; color: pt.checked ? pt.lk.ink : pt.lk.textDim }
    }
    Text {
        x: 43; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 72
        text: pt.label; elide: Text.ElideRight; color: pt.checked ? pt.lk.text : pt.lk.textDim
        font.family: pt.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold
    }
    Text { visible: pt.checked; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
           text: "\u{f012c}"; font.family: pt.lk.iconFont; font.pixelSize: 14; color: pt.lk.accent }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: pt.toggled(!pt.checked) }
    Keys.onSpacePressed: pt.toggled(!pt.checked)
}
