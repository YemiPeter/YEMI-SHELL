import QtQuick
import Quickshell
import "services"

// The first island (latto's, with the owner's media card): one IslandWindow per screen and the
// services it needs running. Shown when Flags.islandKind is not "rosa" (the Settings "Island"
// choice; the old "notch" value means this one too), in the island style (IslandRoot) and in the
// Mac style (qi/yemi/QuickintoshRoot), where it sits in the menu bar instead of reserving a strip.
Item {
    id: root

    // Mac style: no strip of its own (the menu bar reserves one), drawn at the very top.
    property bool inMenuBar: false
    // Mac style: nothing else marks the island live there (IslandRoot does it in the island style).
    property bool ownLive: false

    // Services with background work. Referencing them here starts their polling.
    readonly property var background: [Hud, Lyrics, Clipboard, Caffeine, Privacy, Downloads, Timers, Bluetooth,
        Network, Calendar, Notifications, Claude, NightLight]

    Component.onCompleted: if (root.ownLive) IslandState.live = true
    Component.onDestruction: if (root.ownLive) IslandState.live = false

    Variants {
        model: Quickshell.screens
        delegate: IslandWindow { inMenuBar: root.inMenuBar }
    }
}
