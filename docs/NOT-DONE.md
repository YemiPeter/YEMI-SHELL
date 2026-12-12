# Not done yet (as of 2026-12-12)

Beta `v1.0.0-beta.1` is tagged locally. Everything below is still open.

## Release / git
- [ ] Push `main` and tag `v1.0.0-beta.1` to origin (needs your OK)
- [ ] Decide if the uncommitted edits belong in the beta: `install.sh`, `fish/config.fish`, `ghostty/themes/yemi-auto`, `hypr/modules/env.lua`, `hypr/modules/rules.lua`, `kitty/kitty.conf`, `kitty/theme.conf`

## Inputs needed from you
- [ ] skwd repo URL
- [ ] SDDM theme git URL + name
- [ ] Location of the custom ASCII script
- [ ] Location of the fastfetch images

## v1.0.0 build items (see docs/MAP.md)
- [ ] `deps/manifest.toml` (url, pinned ref, dest, build, link, check per dependency)
- [ ] Rewrite `install.sh` from the manifest (still Arch-only, missing packages, qylock unpinned, README mentions nonexistent `./setup`)
  - Missing packages: hypridle, fastfetch, gpu-screen-recorder, ddcutil, nvibrant, Zen Kaku Gothic New
- [ ] Doctor / health-check script (category K)
- [ ] Welcome dashboard teaching the shell mechanics (category J)
- [ ] Track zsh and bash configs (none in repo), ASCII script, fastfetch image pack, SDDM theme config

## Cleanup / dead code
- [x] `settings` IPC loads nonexistent `modules/settings/SettingsWindow.qml` (A1: now opens the settings pill)
- [ ] `modules/osd` is never instantiated
- [ ] ~9 services with no consumer: ScreenTime, TimerService, MemoryPressureService, Hyprsunset, IdleInhibitor, Privacy, Screenshot, SystemInfo, Updates
- [ ] `WallpaperListener` depends on nonexistent `Config.options`
- [x] Legacy wallpaper list/thumb Process blocks in `shell.qml` duplicate `Walls.qml` (A1: removed)
- [x] IPC handlers split out of `shell.qml` into `quickshell/Ipc.qml` (A1)
- [ ] Dead `quickshell/config.d/50-startup.kdl`

## New finds (logged as we go)
- [ ] `scripts/reload-shell.sh` does not exist, though `start-shell.sh` and docs refer to it (A4). Manual reload: `qs -p shell.qml kill` then `scripts/start-shell.sh`
- [ ] Startup warning: `Mixer: ddcutil read failed, exit code: 124` (ddcutil timeout; ddcutil missing from installer packages)
- [ ] Quickshell built against Qt 6.11.2 but system has Qt 6.12.1; `quickshell-git` needs a rebuild (crash risk). Installer/doctor should detect this
- [ ] `wallpaper random` after A1 refactor not yet tested live
- [ ] `~/.config/quickshell/scripts/reset-app-usage.sh` hardcodes `~/.config/quickshell/app_usage.json` (A4 RICE_HOME work)
- [ ] `niri/config/70-binds.kdl.d12d` calls `$HOME/.config/quickshell/shell settings` (a path that doesn't exist)
- [ ] `Walls.qml` uses `hypr/scripts/wallpaper-thumbs.sh`, so Niri (no hypr dir) may lack the thumb script
- [ ] Wallpaper path `~/Pictures/Wallpapers` is hardcoded in several places

## Next up (yours to pick)
- [ ] Design work and new features, starting with one category (bar, center pill, etc.)
