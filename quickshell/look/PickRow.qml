// YEMI-Shell: one of a list, as a row: its name, a note, and a check on the one in use. For choices that need a note; short
// ones are a Choice.
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Rectangle {
    id: pr
    property string label: ""
    property string hint: ""
    property bool checked: false
    signal picked()
    readonly property var lk: QsSingletons.Look
    Layout.fillWidth: true
    implicitHeight: hint ? 56 : 46
    radius: 14
    color: checked ? lk.accentSoft : hov.hovered ? lk.pill : lk.well
    border.width: activeFocus ? 2 : checked ? 1 : 0; border.color: checked ? lk.accent : lk.textDim
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.description: hint
    Accessible.checked: checked
    Accessible.onPressAction: picked()
    Column {
        x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 54
        Text { width: parent.width; text: pr.label; color: pr.lk.text; font.family: pr.lk.font; font.pixelSize: pr.lk.size.lg; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { width: parent.width; visible: !!text; text: pr.hint; color: pr.lk.textDim; font.family: pr.lk.font; font.pixelSize: pr.lk.size.xs; elide: Text.ElideRight }
    }
    Text { visible: pr.checked; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
           text: "\u{f012c}"; color: pr.lk.accent; font.family: pr.lk.iconFont; font.pixelSize: 16 }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: pr.picked() }
    Keys.onSpacePressed: picked()
    Keys.onReturnPressed: picked()
}
