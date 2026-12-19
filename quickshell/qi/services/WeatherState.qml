pragma Singleton
// YEMI-Shell bridge (temporary, not imported): weather is merged with the
// shell's weather service later in phase 2. Until then nothing is fetched here,
// so automatic light/dark uses its 07:00 / 19:00 fallback.
import QtQuick
import Quickshell

Singleton {
    readonly property bool available: false
    readonly property string sunrise: ""
    readonly property string sunset: ""
}
