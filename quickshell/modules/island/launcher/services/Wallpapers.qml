pragma Singleton

import QtQuick
import Quickshell
import "../../../pill/Singletons" as PillS

// Adapter: the shell's wallpaper list and its one setter (pill
// Singletons/Walls.qml -> scripts/set-wallpaper.sh, so the theme pipeline
// runs) under pibble's Wallpapers API: list of { path, thumb, blur, gif,
// video }. Video files are in (previews play in the picker; the thumbnail is
// the first frame the shell's thumbnail script extracts).
Singleton {
    readonly property var list: (PillS.Walls.entries || [])
        .filter(e => e && e.path)
        .map(e => {
            const video = /\.(mp4|webm|mkv|mov)$/i.test(e.path);
            return { path: e.path, thumb: e.thumb || (video ? "" : e.path), blur: "", gif: /\.gif$/i.test(e.path), video: video };
        })

    // Path of the wallpaper on screen now (set-wallpaper.sh's state file).
    readonly property string current: PillS.Walls.current || ""

    function rescan() { PillS.Walls.refresh(); }
    function apply(path) { if (path) PillS.Walls.apply(path); }
}
