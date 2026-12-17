pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: keep-awake through the shell's idle inhibitor (one inhibitor for
// the pill and the island).
QtObject {
    readonly property bool active: !!QsServices.IdleInhibitor.inhibited

    // `inhibited` is the service's input: it starts or stops the inhibitor.
    function toggle() { QsServices.IdleInhibitor.inhibited = !active; }
}
