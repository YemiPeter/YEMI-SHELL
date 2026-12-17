import QtQuick

// Placeholder for pibble's WallpaperVideoPool (live wallpaper previews).
// Video wallpapers are a later item (docs/ISLAND.md item 5), so this shows
// nothing; the island's wallpaper list holds still images only.
Item {
    property string current: ""
    property bool live: false
    property bool warming: false
    property real surfaceX: 0
    property real surfaceY: 0
    property real surfaceWidth: width
    property real surfaceHeight: height
}
