pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/WorkspaceWatcher.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    signal changed()

    readonly property var eventNames: ["workspace", "workspacev2", "activespecial", "activespecialv2"]

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (root.eventNames.indexOf(event.name) !== -1)
                root.changed()
        }
    }
}
