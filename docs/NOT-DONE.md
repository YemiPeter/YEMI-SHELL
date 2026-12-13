# Not done yet (as of 2026-12-12)

Beta `v1.0.0-beta.1` is tagged locally. Everything below is still open.

## Release / git
- [ ] Push `main` and tag `v1.0.0-beta.1` to origin (needs your OK)
- [ ] Decide if the uncommitted edits belong in the beta: `install.sh`, `fish/config.fish`, `ghostty/themes/yemi-auto`, `hypr/modules/env.lua`, `hypr/modules/rules.lua`, `kitty/kitty.conf`, `kitty/theme.conf`

## Inputs needed from you
- [x] skwd repo URL: https://github.com/liixini/skwd-wall (installed as the AUR `skwd-*-bin` packages, beta.17)
  - The binaries are stock (`pacman -Qkk` shows no changes). The YEMI changes live in config + shell glue, so the installer must lay those down after installing the packages:
    - `~/.config/skwd-wall-v2/config.json`: `theme.authority: "external"`, `theme.policy: "off"` (skwd never themes; `after-wall.sh` is the only colour writer), slices picker preset, `randomRotate`
    - `quickshell/scripts/skwd-wall-sync.sh` (skwd picker → state file + colours) and `set-wallpaper.sh` (shell → `skwd-helm`): already tracked
    - `systemd/user/.../skwd-walld.service`: already tracked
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

## Done in v1 work
- [x] A4: RICE_HOME everywhere, `reload-shell.sh`
- [x] A2: table-driven Hyprland dispatch translation, Niri event stream (see Niri test below)
- [x] A1: IPC split into `Ipc.qml`, dead wallpaper code removed, `settings` IPC fixed
- [x] A3: `schemaVersion` + backup/migration for flags.json, every key documented in `docs/FLAGS.md`

## Cleanup / dead code
- [x] `settings` IPC loads nonexistent `modules/settings/SettingsWindow.qml` (A1: now opens the settings pill)
- [ ] `modules/osd` is never instantiated
- [ ] ~9 services with no consumer: ScreenTime, TimerService, MemoryPressureService, Hyprsunset, IdleInhibitor, Privacy, Screenshot, SystemInfo, Updates
- [ ] `WallpaperListener` depends on nonexistent `Config.options`
- [x] Legacy wallpaper list/thumb Process blocks in `shell.qml` duplicate `Walls.qml` (A1: removed)
- [x] IPC handlers split out of `shell.qml` into `quickshell/Ipc.qml` (A1)
- [ ] Dead `quickshell/config.d/50-startup.kdl`

## New finds (logged as we go)
- [ ] Quickshell crashed once during a live config hot-reload (A2 merge, auto-restarted OK; report in ~/.cache/quickshell/crashes/r9ikj60qt). Likely the Qt 6.11.2/6.12.1 mismatch; rebuild quickshell-git and retest
- [ ] A2 Niri event-stream refresh is UNTESTED (no Niri session available). Test on Niri: workspace switch, window open/close, monitor hotplug, and kill/restart niri to check stream recovery
- [ ] Hyprland.qml still refreshes workspaces on a 500 ms timer on top of events; remove after confirming events alone suffice
- [ ] `AppIcons.qml` sends `focus-window --id` (niri syntax) via compositor.dispatch; on Hyprland this passes through untranslated
- [x] `scripts/reload-shell.sh` created (A4); README/MIC_FIX/MAP now point to it
- [ ] Startup warning: `Mixer: ddcutil read failed, exit code: 124` (ddcutil timeout; ddcutil missing from installer packages)
- [ ] Quickshell built against Qt 6.11.2 but system has Qt 6.12.1; `quickshell-git` needs a rebuild (crash risk). Installer/doctor should detect this
- [ ] `wallpaper random` after A1 refactor not yet tested live
- [x] `reset-app-usage.sh` uses RICE_HOME (A4)
- [ ] `niri/config/70-binds.kdl.d12d` calls `$HOME/.config/quickshell/shell settings` (a path that doesn't exist)
- [ ] `Walls.qml` uses `hypr/scripts/wallpaper-thumbs.sh`, so Niri (no hypr dir) may lack the thumb script
- [ ] Wallpaper path `~/Pictures/Wallpapers`: set-wallpaper.sh now honours `RICE_WALLPAPERS`, but Walls.qml and other scripts still hardcode it
- [ ] Many QML files use `Quickshell.env("RICE_HOME") + ...` with no fallback (Input, Display, IdleLock, AltSwitcher, AltTab...); start-shell.sh now exports RICE_HOME, but a shell started any other way breaks
- [ ] `niri/config/70-binds.kdl.d12d` is a stray tracked backup file; delete or fold into config.d/70-binds.kdl

- [ ] 15 flags.json keys are stored but never read (see docs/FLAGS.md "Unused keys"); remove in a future schema version
- [ ] `manualHue` / `manualDark` / `manualSat` have no UI or reader; the manual-palette feature looks unfinished
- [ ] Flags values are defaults for a moment at boot (blockLoading does not block before first access); possible first-frame flash
- [ ] A flags.json from a newer shell is left alone on load, but any setting change in the older shell rewrites it and drops unknown keys
- [x] `~/.config/skwd-wall-v2/config.json` is now tracked (the stale `skwd-wall/` allowlist entry was replaced). Templates and `.bak` stay untracked
- [ ] `~/.config/skwd-wall-v2/matugen/templates/*` look dead: theme policy is `off` and nothing in the config references them. Confirm, then drop or track
- [ ] skwd is pinned to nothing: the AUR `-bin` packages float to whatever upstream ships. The manifest should pin a tested version (currently 1.0.0_beta.17)
- [ ] `~/YEMI-SHELL/skwd-wall/` is an old v1 copy (config + reload scripts); likely obsolete

## Next up (yours to pick)
- [ ] Design work and new features, starting with one category (bar, center pill, etc.)
