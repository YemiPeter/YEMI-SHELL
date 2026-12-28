pragma Singleton
// YEMI-Shell bridge (not imported): YEMI SHELL's "open the applications" goes
// to the shell's own launcher (modules/island/launcher, pibble's, kept by the
// owner), on the focused screen.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../modules/island/launcher/services" as YemiLauncher

Singleton {
    id: root

    property string pendingAction: ""
    signal requested()

    function openApplications() {
        // The same launcher in both styles (owner, 2026-12-28; docs/LAUNCHER.md). Spotlight still answers `requested`.
        YemiLauncher.LauncherState.open("apps", Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")
    }
}
