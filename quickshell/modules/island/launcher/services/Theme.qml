pragma Singleton

import QtQuick
import Quickshell
import "../../theme" as Island

// pibble's Theme names on the island's theme (wallpaper colours from Dyn).
Singleton {
    readonly property color accent: Island.Theme.accent
    readonly property color fg: Island.Theme.text
    readonly property color muted: Island.Theme.textSecondary
    readonly property color surface: Island.Theme.islandSolid
    readonly property string fontFamily: Island.Theme.fontFamily
    function fontSize(px) { return Math.round(px * Settings.fontScale); }
}
