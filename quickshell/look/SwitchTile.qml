// YEMI-Shell: a setting that is on or off, as a tile (owner's Settings look A, 2026-12-26): its name and the switch.
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Rectangle {
    id: tile
    property string label: ""
    property string hint: ""
    property bool checked: false
    property real u: 1
    signal toggled(bool on)
    readonly property var lk: QsSingletons.Look
    Layout.fillWidth: true
    implicitHeight: Math.max(56 * u, words.implicitHeight + 20 * u); radius: 14 * u; color: lk.well
    Column { id: words; x: 14 * tile.u; anchors.verticalCenter: parent.verticalCenter; width: parent.width - sw.width - 40 * tile.u
        Text { width: parent.width; text: tile.label; color: tile.lk.text; font.family: tile.lk.font; font.pixelSize: tile.lk.size.lg * tile.u; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { width: parent.width; visible: !!tile.hint; text: tile.hint; color: tile.lk.textDim; font.family: tile.lk.font; font.pixelSize: tile.lk.size.xs * tile.u
               wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight } }
    Toggle { id: sw; objectName: "switch-" + tile.label; u: tile.u; checked: tile.checked; onToggled: on => tile.toggled(on)
             anchors.right: parent.right; anchors.rightMargin: 12 * tile.u; anchors.verticalCenter: parent.verticalCenter }
}
