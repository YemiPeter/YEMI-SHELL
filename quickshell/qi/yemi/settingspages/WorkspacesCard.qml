// YEMI-Shell: Settings → Dynamic Island, card 3 "Workspaces" (owner's design, 2026-12-26; page design A). One switch for
// the island's own workspace pop-up (a row of numbers round the new workspace, the new one lit and named; rosa's event
// "desk", setting srcDesk). Rosa's old always-on workspace dots are removed from the island (patch rosanoworkspacedots).
// Writes through `config` (RosaPage hands in Rosa.IslandConfig; tests a stand-in with s() and setStyle()).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look

Look.Section {
    id: card
    objectName: "yemiWorkspaces"
    property var config: null
    title: "Workspaces"
    Look.SwitchTile {
        objectName: "workspacePopup"
        label: "Workspace pop-up"
        hint: "When you switch workspace: a row of numbers, the new one lit"
        checked: card.config ? card.config.s("srcDesk") !== false : true
        onToggled: on => { if (card.config) card.config.setStyle("srcDesk", on) }
    }
}
