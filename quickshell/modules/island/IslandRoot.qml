import QtQuick
import Quickshell
import "services"
import "launcher"
import "dock"
import "launcher/services" as Launcher
import qs.qi.yemi as Qi
import "../../singletons" as QsSingletons

// The island bar style. Loaded by shell.qml only while Flags.barStyle is
// "island" (see lib/style.js). The island is the first island (FirstIsland: latto's, with the
// owner's media card), or rosa's island when Flags.islandKind is "rosa". (Quickintosh's notch
// was the island from phase 3 until the owner swapped it back, 2026-12-21.) The launcher,
// wallpaper picker and dock below are YEMI-Shell's.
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

    readonly property bool rosa: QsSingletons.Flags.islandKindUsed === "rosa"   // the Original Island is parked (lib/style.js)

    // The first island, one per screen. It reads the shell's services itself and answers the
    // island keys through IslandState.
    LazyLoader {
        active: !root.rosa
        FirstIsland {}
    }
    // The bridge feeds the notification service rosa's island reads; island keys are not sent to
    // Quickintosh's notch any more (RosaBridge answers them in rosa mode).
    Qi.NotchBridge {
        keys: false
    }

    // Rosa's island, with its reserved strip.
    LazyLoader {
        active: root.rosa
        Qi.RosaHost {}
    }
}
