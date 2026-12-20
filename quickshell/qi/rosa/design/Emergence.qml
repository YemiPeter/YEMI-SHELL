pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/design/Emergence.qml @ assembled; see qi/NOTICE.

import Quickshell
import QtQuick

Singleton {
    id: root

    signal launched()

    function launch() { root.launched(); }
}
