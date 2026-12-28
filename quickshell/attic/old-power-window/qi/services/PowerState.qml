pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/PowerState.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.

import Quickshell
import QtQuick

Singleton {
    id: root

    property string action: ""

    function request(name) {
        root.action = name
    }

    function clear() {
        root.action = ""
    }
}
