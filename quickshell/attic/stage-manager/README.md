# Stage Manager (imported, Mac style): packed for later

Packed on 2026-12-28 (owner: "nice features to add. But just keep all this one for later. Pack them so that they won't be running in the
background"). The window in use stays in the middle, the others wait as small pictures down the left side. Nothing here is loaded; every
file keeps its path under `quickshell/`. It comes back as one of the last extras: `docs/FEATURES.md`, section 8.

To bring it back: move the files to their paths, put `StageManager {}` in `qi/yemi/YemiShellRoot.qml`, its row in
`qi/ui/settings/pages/DockPage.qml`, and the call to `StageManagerState.selectAddress` in `qi/tahoedock/TahoeDockSurface.qml`. Leave out
the shortcuts of Mission Control and the workspaces: they live in `qi/yemi/desktop/MissionKeys.qml` now. Its saved options
(`stageManager` in `qi/services/SettingsPreferences.qml`) are still declared. The complete version is commit `1c35ab8a`.
