pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: the shell's brightness service (backlight or DDC) under latto's
// Brightness API. level and set() are 0..1.
QtObject {
    // maxBrightness is a constant in the shell's service; a backlight exists
    // only once its device was found.
    readonly property bool available: (QsServices.Brightness.backlightDevice || "").length > 0
    readonly property real level: available ? Math.max(0, Math.min(1, QsServices.Brightness.level || 0)) : 0

    function set(fraction) { QsServices.Brightness.setBrightness(Math.max(0, Math.min(1, fraction))); }
}
