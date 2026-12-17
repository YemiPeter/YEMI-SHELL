pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: keep-awake through the shell's idle inhibitor (one inhibitor for
// the pill and the island).
QtObject {
    readonly property bool active: !!QsServices.IdleInhibitor.inhibited

    function toggle() {
        if (active) QsServices.IdleInhibitor.disableInhibitor();
        else QsServices.IdleInhibitor.enableInhibitor();
    }
}
