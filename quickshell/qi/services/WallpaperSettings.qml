pragma Singleton
// YEMI-Shell bridge (not imported): YEMI SHELL's WallpaperSettings API on top of YEMI-Shell's own
// wallpaper system (skwd, singletons/WallpaperState, scripts/set-wallpaper.sh). The shell sets
// wallpapers; their screens read the current one here, and choosing a picture in their wallpaper
// screens sets it through the shell's set-wallpaper.sh. The shell keeps its own video wallpaper
// plumbing and folders/favorites; no wallpaper engine, per-display wallpapers or cycling.
import QtQuick
import Quickshell
import "../../singletons" as QsSingletons

Singleton {
    id: root
    readonly property var options: ShellConfig.options.wallpaper
    readonly property string current: QsSingletons.WallpaperState.current || ""

    function isVideo(path) { return /\.(mp4|webm|mkv|mov|avi|gif)$/i.test(String(path || "")) }
    function pathFor(name) { return root.current }
    function pictureFor(name) { return root.current }
    function previewPath(name, target) { return root.current }
    function itemFor(name) { return { path: root.current, video: false } }
    function independent(name) { return false }
    function sameWallpaper(a, b) { return String(a || "") === String(b || "") }

    // Choosing a picture: the shell's single wallpaper setter (pictures only; the desktop target).
    function apply(display, target, item) {
        const path = item && item.path ? String(item.path) : ""
        if (!path || root.isVideo(path) || (target && target !== "desktop" && target !== "wallpaper")) return
        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/set-wallpaper.sh", "hyprland", "set", path])
    }

    // Their walls: folders and favourites live in the shell's own settings file.
    function favorite(path) {
        const p = String(path || "")
        if (!p) return
        const list = Array.isArray(root.options.favorites) ? root.options.favorites : []
        root.options.favorites = list.includes(p) ? list.filter(v => v !== p) : list.concat([p])
    }
    function addFolder(path) {
        const p = String(path || "")
        if (!p) return
        const list = Array.isArray(root.options.folders) ? root.options.folders : []
        if (!list.includes(p)) root.options.folders = list.concat([p])
    }
    function removeFolder(path) {
        const p = String(path || "")
        const list = Array.isArray(root.options.folders) ? root.options.folders : []
        root.options.folders = list.filter(v => v !== p)
    }
    function removeSpace(name) {}
}
