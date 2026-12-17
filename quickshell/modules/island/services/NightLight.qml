pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: night light through the shell's Hyprsunset service.
QtObject {
    readonly property bool active: !!QsServices.Hyprsunset.enabled

    function toggle() { setActive(!active); }
    function setActive(on) {
        QsServices.Hyprsunset.setEnabled(on);
        Activities.show("nightLight", 70, { label: on ? "Night light on" : "Night light off", value: -1, off: !on }, 1800);
    }
}
