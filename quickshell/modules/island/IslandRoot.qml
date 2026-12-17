import QtQuick
import Quickshell
import "services"
import "launcher"
import "dock"
import "launcher/services" as Launcher

// The island bar style: one floating island per monitor. Loaded by shell.qml
// only while Flags.barStyle is "island" (see lib/style.js).
Item {
    id: root

    // Services with background work. Referencing them here starts their
    // polling even when no island is currently showing their data.
    readonly property var background: [Hud, Lyrics, Clipboard, Caffeine, Privacy, Downloads, Timers, Bluetooth,
        Network, Calendar, Notifications, Claude, NightLight]

    Component.onCompleted: IslandState.live = true
    Component.onDestruction: {
        IslandState.live = false;
        Launcher.LauncherState.close();
    }

    // Super+Space launcher and Super+W wallpaper picker (full screen).
    LauncherRoot {}

    // The macOS-style dock (docs/ISLAND.md item 6).
    DockRoot {}

    Variants {
        model: Quickshell.screens
        delegate: IslandWindow {}
    }
}
