// YEMI-Shell: Settings → Dynamic Island, "Open island" (owner, 2026-12-27): which of the control cards the open island
// offers in Extensions (Flags.island*Card). Their looks are on the island's own edit key.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "islandpage.js" as P

Look.Section {
    id: card
    objectName: "yemiOpenIsland"
    title: "Cards on the open island"
    Row {
        id: row
        Layout.fillWidth: true; spacing: 8
        Repeater {
            model: P.CARDS
            PickTile {
                required property var modelData
                objectName: "card-" + modelData.flag
                tall: true; width: (row.width - 4 * row.spacing) / 5
                label: modelData.name; glyph: modelData.glyph; tint: modelData.tint
                checked: QsSingletons.Flags[modelData.flag] === true
                onToggled: on => QsSingletons.Flags[modelData.flag] = on
            }
        }
    }
}
