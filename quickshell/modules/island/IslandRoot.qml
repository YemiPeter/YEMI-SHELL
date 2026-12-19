import QtQuick
import Quickshell
import "services"
import "launcher"
import "dock"
import "launcher/services" as Launcher
import "../../qi/yemi" as Qi

// The island bar style. Loaded by shell.qml only while Flags.barStyle is
// "island" (see lib/style.js). Since phase 3 of docs/QUICKINTOSH-IMPORT.md the
// island is Quickintosh's notch (qi/), with the owner's media card inside its
// dashboard; the launcher, wallpaper picker and dock below are YEMI-Shell's.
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

    // Quickintosh's notch, one per screen, and its links to the shell
    // (notifications, keys, the media card's buttons).
    Variants {
        model: Quickshell.screens
        delegate: Qi.NotchHost {}
    }
    Qi.NotchBridge {}
}
