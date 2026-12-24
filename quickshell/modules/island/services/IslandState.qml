pragma Singleton

import QtQuick
import Quickshell.Io

// UI state shared between views, the island windows and the outside world.
//  - A view that needs the island to stay open (a password field being typed
//    into) calls holdOpen(); the island ignores the pointer leaving until
//    release().
//  - openRequested / closeRequested open the island on a tab, or close it,
//    from a keybind or script:
//        qs -p <latto> ipc call island open notifications
//        qs -p <latto> ipc call island close
QtObject {
    id: root

    // True while the island bar style is loaded (set by IslandRoot). The
    // singletons outlive the island windows, so their own clocks and pollers
    // stop when this goes false.
    property bool live: false

    property int holds: 0
    readonly property bool heldOpen: holds > 0

    // tab is a tab name (media, notifications, stats, ...) or "" for the current one.
    signal openRequested(string tab)
    signal closeRequested()
    // A key for an island tab: opens the island on it, or closes the island if
    // it is already open on that tab (Ipc.qml routes keys here in island style).
    signal toggleRequested(string tab)

    function holdOpen() {
        holds++;
    }

    function release() {
        holds = Math.max(0, holds - 1);
    }

    // Set by qi/yemi/RosaBridge while it runs (rosa's island answers these too, in either bar style).
    property bool bridged: false
    property IpcHandler ipc: IpcHandler {
        target: "island"
        enabled: root.live || root.bridged

        function open(tab: string): void { root.openRequested(tab); }
        function close(): void { root.closeRequested(); }
    }
}
