pragma Singleton

import QtQuick
import "../../pill/Singletons" as PillS

// Adapter: the shell's UPower battery (pill Singletons/Battery.qml) under
// latto's Battery API. percent is 0..100.
QtObject {
    readonly property bool available: !!PillS.Battery.present
    readonly property int percent: available ? Math.round(PillS.Battery.pct || 0) : 0
    readonly property bool charging: available && !!PillS.Battery.charging
    readonly property string status: available ? (PillS.Battery.stateLabel || "") : ""
}
