// YEMI-Shell: Game mode is a level of Do Not Disturb (owner, 2026-12-28; dndlevels.js): choosing it turns
// services/GameMode.qml on, and leaving it (another level, or off) turns that off. The other way round too: the
// `gameMode` command turns the level on or off. Turning Do Not Disturb off goes back to its plain level.
import QtQuick
import Quickshell
import qs.qi.services
import "../../../singletons" as QsSingletons

Scope {
    id: root
    property bool enabled: true
    readonly property bool wanted: QsSingletons.Flags.dnd === true && QsSingletons.Flags.dndLevel === "game"
    function follow() { if (root.enabled && GameMode.enabled !== root.wanted) GameMode.enabled = root.wanted }
    onWantedChanged: follow()
    Connections {
        target: root.enabled ? QsSingletons.Flags : null
        function onDndChanged() { if (QsSingletons.Flags.dnd !== true) { root.follow(); QsSingletons.Flags.dndLevel = "dnd" } }
    }
    Connections {
        target: root.enabled ? GameMode : null
        function onEnabledChanged() {
            if (GameMode.enabled === root.wanted) return;
            if (GameMode.enabled) { QsSingletons.Flags.dndLevel = "game"; QsSingletons.Flags.dnd = true }
            else QsSingletons.Flags.dnd = false
        }
    }
}
