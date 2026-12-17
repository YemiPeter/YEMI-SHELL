pragma Singleton

import QtQuick
import Quickshell

// The launcher's settings: pibble's keys with pibble's defaults (config/
// Settings.qml, config/Defaults.qml), as constants. Gestures are off for
// now (keyboard and mouse); the island's own settings tab can take these
// over later.
Singleton {
    readonly property int appsCols: 6
    readonly property int appsRows: 4
    readonly property int wallsCols: 3
    readonly property int wallsRows: 3
    readonly property int wallsVisible: 7
    // pibble ids: "carousel" (parallax, the 3D-feel strip: owner's choice),
    // "carousel-flat", "grid".
    readonly property string wallpaperStyle: "carousel"
    readonly property string animStyle: "bloom"
    readonly property string launchAnimation: "grow-top-left"
    readonly property bool hiddenMenuAnimations: true
    // Off: video previews open on sight instead of all 28+ being kept open
    // in the background (see WallpaperVideoPool.qml).
    readonly property bool preload: false
    readonly property bool singleClickActivate: true
    readonly property real dimOpacity: 0.4
    readonly property real fontScale: 1
    function gesturesEnabled() { return false; }
}
