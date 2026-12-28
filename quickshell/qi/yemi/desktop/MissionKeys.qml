import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.qi.services

// The shortcuts a key can be bound to (`hl.dsp.global("yemi-shell:mission-control")`) for Mission Control and for walking through the
// workspaces. They sat inside Stage Manager, which is packed away (attic/stage-manager). None is bound yet.
Scope {
    GlobalShortcut { appid: "yemi-shell"; name: "mission-control"; description: "Mission Control"; onPressed: WorkspaceOverviewState.toggle() }
    GlobalShortcut { appid: "yemi-shell"; name: "mission-open"; description: "Open Mission Control"; onPressed: WorkspaceOverviewState.open() }
    GlobalShortcut { appid: "yemi-shell"; name: "mission-close"; description: "Close Mission Control"; onPressed: WorkspaceOverviewState.close() }
    GlobalShortcut { appid: "yemi-shell"; name: "app-expose"; description: "Show application windows"; onPressed: WorkspaceOverviewState.openApp([]) }
    GlobalShortcut { appid: "yemi-shell"; name: "space-next"; description: "Next workspace"; onPressed: WorkspaceOverviewState.step(1) }
    GlobalShortcut { appid: "yemi-shell"; name: "space-previous"; description: "Previous workspace"; onPressed: WorkspaceOverviewState.step(-1) }
}
