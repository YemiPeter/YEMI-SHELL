pragma Singleton

import QtQuick
import Quickshell
import "../../../pill/Singletons" as PillS

// Adapter: the shell's wallpaper list and its one setter (pill
// Singletons/Walls.qml -> scripts/set-wallpaper.sh, so the theme pipeline
// runs) under pibble's Wallpapers API: list of { path, thumb, blur, gif,
// video }. Still images only for now: video files are left out.
Singleton {
    readonly property var list: (PillS.Walls.entries || [])
        .filter(e => e && e.path && !/\.(mp4|webm|mkv|mov)$/i.test(e.path))
        .map(e => ({ path: e.path, thumb: e.thumb || e.path, blur: "", gif: /\.gif$/i.test(e.path), video: false }))

    // Path of the wallpaper on screen now (set-wallpaper.sh's state file).
    readonly property string current: PillS.Walls.current || ""

    function rescan() { PillS.Walls.refresh(); }
    function apply(path) { if (path) PillS.Walls.apply(path); }
}
