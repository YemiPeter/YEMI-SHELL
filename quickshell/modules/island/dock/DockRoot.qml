import QtQuick
import Quickshell

// One dock per monitor, island style only (loaded by IslandRoot).
Item {
    Variants {
        model: Quickshell.screens
        delegate: DockWindow {}
    }
}
