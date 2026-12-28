# The old launcher (the imported Spotlight, Mac style)

Taken off on 2026-12-28: "remove the app launcher. I don't want to have two app launcher running." The one launcher is
`modules/island/launcher/` (docs/LAUNCHER.md). Nothing here is loaded; every file keeps its path under `quickshell/`.

It also did two jobs others need, so those live on in `qi/yemi/desktop/`: the wallpaper layer (`WallpaperLayer.qml`) and the
clipboard record for the island's Clipboard card (`ClipboardRecord.qml`, `clip-record.sh`).

Gone with it: looking through the whole home folder every 5 minutes for its file search, a spare full-size wallpaper kept
loaded for "random wallpaper", its Settings page and its options. It could also send a screenshot to a public website for
Google Lens; that went too. The complete version, working, is commit `32d37bf`.
