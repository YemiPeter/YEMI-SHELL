// YEMI-Shell: one setting with a few short choices, a row on its card (Section.qml): its name and a note on the left, the
// choices as keys on the right, the chosen one in the accent. options: [{key, label}] or plain strings; current: a key.
// Longer choices, or ones that need a note, are a list of "pick" rows (SettingRow.qml).
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Item {
    id: ch
    property string label: ""
    property string note: ""
    property var options: []
    property string current: ""
    signal picked(string key)
    readonly property var lk: QsSingletons.Look
    function keyOf(o) { return typeof o === "string" ? o : o.key }
    function nameOf(o) { return typeof o === "string" ? o : (o.label || o.key) }
    Layout.fillWidth: true
    implicitHeight: Math.max(62, words.implicitHeight + 16)
    Column {
        id: words
        x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 3
        width: keys.x - x - 12
        Text { width: parent.width; text: ch.label; elide: Text.ElideRight; color: ch.lk.text; font.family: ch.lk.font; font.pixelSize: 15; font.weight: Font.Medium }
        Text { width: parent.width; visible: !!text; text: ch.note; wrapMode: Text.WordWrap; lineHeight: 1.12; color: ch.lk.textDim; font.family: ch.lk.font; font.pixelSize: 13 }
    }
    Row {
        id: keys
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        Repeater {
            model: ch.options
            Key {
                required property var modelData
                readonly property bool on: ch.keyOf(modelData) === ch.current
                objectName: "choice-" + ch.keyOf(modelData)
                implicitHeight: 32
                label: ch.nameOf(modelData); lit: on; choice: true
                Accessible.name: ch.label + ": " + label
                onPressed: ch.picked(ch.keyOf(modelData))
            }
        }
    }
}
