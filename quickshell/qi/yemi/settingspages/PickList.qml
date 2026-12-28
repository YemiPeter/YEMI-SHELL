// YEMI-Shell: a card with a few choices, a row each (look/SettingRow.qml), the ring of the one in use filled. `options`:
// [{ key, label, hint }], with later: true for one that cannot be picked yet. `extra`: something for a row's right end; it can
// read `option` (the row's choice). `has`: which rows have it.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look

Look.Section {
    id: list
    property var options: []
    property string current: ""
    property Component extra: null
    property var has: (option, on) => true
    signal picked(string key)
    Layout.fillWidth: true
    Repeater {
        model: list.options
        Look.SettingRow {
            id: line
            required property var modelData
            objectName: "pick-" + modelData.key
            kind: "pick"
            label: modelData.label; note: modelData.hint || ""
            checked: modelData.key === list.current
            enabled: modelData.later !== true
            onPressed: list.picked(modelData.key)
            Loader { readonly property var option: line.modelData; active: list.extra !== null && list.has(option, line.checked); sourceComponent: list.extra }
        }
    }
}
