import QtQuick
import Quickshell

// One launcher window per monitor; only the one LauncherState opens on shows.
Item {
    Variants {
        model: Quickshell.screens
        delegate: LauncherWindow {}
    }
}
