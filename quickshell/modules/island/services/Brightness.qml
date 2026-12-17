pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: the shell's brightness service (backlight or DDC) under latto's
// Brightness API. level and set() are 0..1.
QtObject {
    readonly property bool available: (QsServices.Brightness.maxBrightness || 0) > 0
    readonly property real level: available ? Math.max(0, Math.min(1, QsServices.Brightness.level || 0)) : 0

    function set(fraction) { QsServices.Brightness.setBrightness(Math.max(0, Math.min(1, fraction))); }
}
