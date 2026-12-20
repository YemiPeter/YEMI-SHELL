pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's "open the applications" goes
// to the shell's own launcher (modules/island/launcher, pibble's, kept by the
// owner), on the focused screen.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../modules/island/launcher/services" as YemiLauncher
import "../../singletons" as QsSingletons

Singleton {
    id: root

    property string pendingAction: ""
    signal requested()

    function openApplications() {
        root.pendingAction = "applications"
        // Island style: the shell's launcher. Quickintosh style: their Launchpad answers `requested`.
        if (QsSingletons.Flags.barStyle === "island")
            YemiLauncher.LauncherState.open("apps", Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")
        root.requested()
    }
}
