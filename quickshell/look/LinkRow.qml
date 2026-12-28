// YEMI-Shell: a row that opens a page of its own (owner, 2026-12-28: a Settings page shows one tidy row per feature; its
// designs, previews and options live on the page behind it). The name on the left, the current pick and an arrow on the right.
import QtQuick
import "../singletons" as QsSingletons

Rectangle {
    id: lr
    property string label: ""
    property string hint: ""
    property string value: ""
    property real u: 1
    signal opened()
    readonly property var lk: QsSingletons.Look
    implicitHeight: (hint ? 56 : 46) * u                  // with a hint, as tall as a SwitchTile
    radius: 14 * u
    color: hov.hovered ? lk.pill : lk.well
    border.width: activeFocus ? 2 : 0; border.color: lk.accent
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: value ? label + ": " + value : label
    Accessible.onPressAction: lr.opened()
    Column {
        x: 14 * lr.u; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - right.width - 42 * lr.u
        Text { width: parent.width; text: lr.label; color: lr.lk.text; font.family: lr.lk.font; font.pixelSize: lr.lk.size.lg * lr.u; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { width: parent.width; visible: !!lr.hint; text: lr.hint; color: lr.lk.textDim; font.family: lr.lk.font; font.pixelSize: lr.lk.size.xs * lr.u; elide: Text.ElideRight }
    }
    Row {
        id: right
        anchors.right: parent.right; anchors.rightMargin: 14 * lr.u; anchors.verticalCenter: parent.verticalCenter; spacing: 6 * lr.u
        Text { objectName: "linkValue"; visible: !!lr.value; text: lr.value; anchors.verticalCenter: parent.verticalCenter; color: lr.lk.textDim; font.family: lr.lk.font; font.pixelSize: lr.lk.size.md * lr.u }
        Text { text: "\u{f0142}"; anchors.verticalCenter: parent.verticalCenter; color: lr.lk.textDim; font.family: lr.lk.iconFont; font.pixelSize: 20 * lr.u }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: lr.opened() }
    Keys.onSpacePressed: lr.opened()
    Keys.onReturnPressed: lr.opened()
}
