# Hot corners (imported, Mac style): packed for later

Packed on 2026-12-28 (owner: "nice features to add. But just keep all this one for later. Pack them so that they won't be running in the
background"). Pushing the mouse into a corner opened the apps or the clipboard, turned Do Not Disturb on, locked, or turned the display
off. Nothing here is loaded; every file keeps its path under `quickshell/`. It comes back as one of the last extras:
`docs/FEATURES.md`, section 8.

To bring it back: move the files to their paths, and take the `HotCorners{` part of `qi/yemi/YemiShellRoot.qml` and the
`HotCornersSettings` row of `qi/ui/settings/pages/DockPage.qml` from commit `1c35ab8a`. Its saved options (`edges` in
`qi/services/ShellConfig.qml`) are still declared.
