pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's WallpaperSettings API on top of
// YEMI-Shell's own wallpaper system (skwd, singletons/WallpaperState). The
// shell sets wallpapers; this only tells the glass which image is showing.
// No video or engine wallpapers behind the glass yet (projectFor/videoFor empty).
import QtQuick
import Quickshell
import "../../singletons" as QsSingletons

Singleton {
    id: root
    readonly property var options: ({ videoEnabled: false })
    readonly property var sharedVideos: ({})
    readonly property var frames: ({})
    readonly property string primaryFrame: ""
    function projectFor(name) { return null }
    function videoFor(name) { return "" }
    function pathFor(name) { return QsSingletons.WallpaperState.current || "" }
}
