// YEMI-Shell: one setting, a row on its card (Section.qml; owner's Settings drawing, 2026-12-28): a name and a note. kind:
//   "switch"  on or off: the switch is at the left and the whole row flips it (`checked`; toggled)
//   "pick"    one of a list: a ring at the left, filled on the one in use (`checked`; pressed)
//   "link"    opens a page of its own: what is in use now (`value`) and an arrow at the right (pressed)
// Anything put inside sits at the right end and is pressed by itself. Click the row, or press Space or Return.
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Rectangle {
    id: row
    property string kind: "switch"
    property string label: ""
    property string note: ""
    property string value: ""
    property bool checked: false
    property color valueColor: lk.textSoft
    default property alias extra: end.data
    signal toggled(bool on)
    signal pressed()
    readonly property var lk: QsSingletons.Look
    function act() { if (kind === "switch") toggled(!checked); else pressed() }

    objectName: "row-" + label
    Layout.fillWidth: true
    implicitHeight: Math.max(62, words.implicitHeight + 16)
    radius: 14
    color: hov.hovered ? lk.line : "transparent"
    opacity: enabled ? 1 : 0.5
    border.width: activeFocus ? 2 : 0; border.color: lk.accent
    activeFocusOnTab: true
    Accessible.role: kind === "switch" ? Accessible.CheckBox : kind === "pick" ? Accessible.RadioButton : Accessible.Button
    Accessible.name: value ? label + ": " + value : label
    Accessible.description: note
    Accessible.checked: checked
    Accessible.onPressAction: act()

    Item {
        id: mark
        x: 12; width: row.kind === "link" ? 0 : row.kind === "pick" ? 24 : 40; height: 24
        anchors.verticalCenter: parent.verticalCenter
        Toggle { visible: row.kind === "switch"; anchors.fill: parent; checked: row.checked; enabled: false; Accessible.ignored: true }   // the row is what is pressed
        Rectangle {
            visible: row.kind === "pick"
            anchors.fill: parent; radius: 12
            color: row.checked ? row.lk.accent : row.lk.groove
            Behavior on color { ColorAnimation { duration: 140 } }
            Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; visible: row.checked; color: row.lk.accentInk }
        }
    }
    Column {
        id: words
        x: mark.x + mark.width + (mark.width ? 16 : 0); width: right.x - x - 16
        anchors.verticalCenter: parent.verticalCenter; spacing: 3
        Text { width: parent.width; text: row.label; elide: Text.ElideRight; color: row.lk.text; font.family: row.lk.font; font.pixelSize: 15; font.weight: Font.Medium }
        Text { objectName: "note"; width: parent.width; visible: !!text; text: row.note; wrapMode: Text.WordWrap; lineHeight: 1.12
               color: row.lk.textDim; font.family: row.lk.font; font.pixelSize: 13 }
    }
    Row {
        id: right
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        Text { objectName: "value"; anchors.verticalCenter: parent.verticalCenter; visible: !!text; text: row.value
               color: row.valueColor; font.family: row.lk.font; font.pixelSize: 13; font.weight: Font.Medium }
        Text { anchors.verticalCenter: parent.verticalCenter; visible: row.kind === "link"; text: "\u{f0142}"
               color: row.lk.textSoft; font.family: row.lk.iconFont; font.pixelSize: 20 }
        Row { id: end; anchors.verticalCenter: parent.verticalCenter; spacing: 6 }
    }
    HoverHandler { id: hov; enabled: row.enabled; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: at => { if (!end.contains(end.mapFromItem(row, at.position))) row.act() } }     // what sits at the end has its own press
    Keys.onSpacePressed: act()
    Keys.onReturnPressed: act()
}
