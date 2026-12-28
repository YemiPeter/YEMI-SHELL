// YEMI-Shell: one setting with a few choices (owner's Settings look A, 2026-12-26): its name on the left, the choices
// as pills on the right, the chosen one in the accent. options: [{key, label}] or plain strings; current: a key.
import QtQuick
import "../singletons" as QsSingletons

Rectangle {
    id: ch
    property string label: ""
    property string hint: ""
    property var options: []
    property string current: ""
    property real u: 1
    signal picked(string key)
    readonly property var lk: QsSingletons.Look
    function keyOf(o) { return typeof o === "string" ? o : o.key }
    function nameOf(o) { return typeof o === "string" ? o : (o.label || o.key) }
    implicitHeight: (hint ? 60 : 52) * u
    radius: 14 * u
    color: lk.well
    Column {
        x: 14 * ch.u; anchors.verticalCenter: parent.verticalCenter; spacing: 2 * ch.u
        width: parent.width - pills.width - 36 * ch.u
        Text { width: parent.width; text: ch.label; color: ch.lk.text; font.family: ch.lk.font; font.pixelSize: ch.lk.size.md * ch.u; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { width: parent.width; visible: !!ch.hint; text: ch.hint; color: ch.lk.textDim; font.family: ch.lk.font; font.pixelSize: ch.lk.size.xs * ch.u; elide: Text.ElideRight }
    }
    Row {
        id: pills
        anchors.right: parent.right; anchors.rightMargin: 8 * ch.u; anchors.verticalCenter: parent.verticalCenter
        spacing: 4 * ch.u
        Repeater {
            model: ch.options
            Rectangle {
                id: pill
                required property var modelData
                readonly property bool on: ch.keyOf(modelData) === ch.current
                objectName: "choice-" + ch.keyOf(modelData)
                height: 28 * ch.u; width: word.implicitWidth + 20 * ch.u; radius: height / 2
                color: on ? ch.lk.accent : hov.hovered ? ch.lk.pillHover : ch.lk.pill
                Behavior on color { ColorAnimation { duration: 140 } }
                Text { id: word; anchors.centerIn: parent; text: ch.nameOf(pill.modelData); color: pill.on ? ch.lk.accentInk : ch.lk.text
                       font.family: ch.lk.font; font.pixelSize: ch.lk.size.sm * ch.u; font.weight: Font.DemiBold }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: ch.picked(ch.keyOf(pill.modelData)) }
                Accessible.role: Accessible.RadioButton
                Accessible.name: ch.label + ": " + ch.nameOf(pill.modelData)
                Accessible.checked: on
            }
        }
    }
}
