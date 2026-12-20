pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's WallpaperSettings API on top of YEMI-Shell's own
// wallpaper system (skwd, singletons/WallpaperState, scripts/set-wallpaper.sh). The shell sets
// wallpapers; their screens read the current one here, and choosing a picture in their wallpaper
// screens sets it through the shell's set-wallpaper.sh. No video or Wallpaper Engine wallpapers,
// no per-display wallpapers, no cycling (those are theirs and would fight skwd).
import QtQuick
import Quickshell
import "../../singletons" as QsSingletons

Singleton {
    id: root
    readonly property var options: ({ videoEnabled: false, perDisplay: false, engineFolders: [], pendingWorkshopRemoval: [] })
    readonly property var sharedVideos: ({})
    readonly property var frames: ({})
    readonly property string primaryFrame: ""
    readonly property string current: QsSingletons.WallpaperState.current || ""

    function isVideo(path) { return /\.(mp4|webm|mkv|mov|avi|gif)$/i.test(String(path || "")) }
    function projectFor(name) { return null }
    function videoFor(name) { return "" }
    function pathFor(name) { return root.current }
    function pictureFor(name) { return root.current }
    function previewPath(name) { return root.current }
    function itemFor(name) { return { path: root.current, video: false } }
    function profile(name) { return { cycling: false, duration: 900, path: root.current } }
    function independent(name) { return false }
    function controls(output, path) { return ({}) }
    function sameWallpaper(a, b) { return String(a || "") === String(b || "") }

    // Choosing a picture: the shell's single wallpaper setter (pictures only; the desktop target).
    function apply(display, target, item) {
        const path = item && item.path ? String(item.path) : ""
        if (!path || root.isVideo(path) || (target && target !== "desktop" && target !== "wallpaper")) return
        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/set-wallpaper.sh", "hyprland", "set", path])
    }
    function set(name, key, value) { if (key === "path" && value) root.apply(name, "desktop", { path: value }) }

    // Their wallpaper library and engine controls: not used with skwd.
    function frame(output, path) {}
    function shareVideo(output, path) {}
    function favorite(path) {}
    function advance(name, date) {}
    function configure(output, path, key, value) {}
    function inherit(name) {}
    function addFolder(path) {}
    function removeFolder(path) {}
    function removeSpace(name) {}
}
