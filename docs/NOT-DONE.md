# Not done yet (started 2026-12-12, last full review 2026-12-22)

Beta `v1.0.0-beta.1` is tagged locally. Everything below is still open.

## Rolled back (2026-12-22, owner's call)
All code is back to `2efbc50` (2026-12-20 11:03, the end of the Quickintosh port), as one forward commit; history keeps everything after it. Undone with it: all of 2026-12-21 (rosa's idle life, sizing and glass, the Island/Rosa choice, the doubled Wi-Fi/Bluetooth fix, the dashboard close fix, Wi-Fi "Scanning", freedesktop tones, rosa's weather/cava on the shell's services, the exact-match `pgrep` in the start scripts, **`yemi-shell.service` and the crash restart**, the patched-Quickshell recipe) and all of 2026-12-22's glass work (Hyprland blur size back to 2). Docs below still describe those items; they are not in the running code. Correction: the patched Quickshell package was **never installed** (installed build is from 2026-12-16, `pacman -Qi quickshell-git`); the crash in `HyprlandToplevel::updateFromObject` happened again on the first start after the rollback (`~/.cache/quickshell/crashes/bkk76tcgqt`). The recipe is in history (`85a494c`, `quickshell/tools/quickshell-pkg/`).
Brought back on the owner's OK (same day): `yemi-shell.service` + `run-shell.sh` (crash restart, from `7b6fa9c`), the exact-match `pgrep` in the start/reload scripts (`f8cbbb3`), and rosa's dashboard closing on a tap outside or Esc (`e1fbc74`).

## Release / git
- [x] Pushed `main` (up to `ebebd57`) and tag `v1.0.0-beta.1` to origin on 2026-12-16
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
- [x] `deps/manifest.toml` (url, pinned ref, dest, build, link, check per dependency) **Done (I):** `deps/manifest.toml` + `deps/manifest.py`
- [x] Rewrite `install.sh` from the manifest (still Arch-only, missing packages, qylock unpinned, README mentions nonexistent `./setup`) **Done (I):** the missing packages are in the manifest (hypridle, fastfetch, gpu-screen-recorder, ddcutil, playerctl, Zen Kaku font); `nvibrant` is not packaged anywhere (optional, install by hand)
  - Missing packages: hypridle, fastfetch, gpu-screen-recorder, ddcutil, nvibrant, Zen Kaku Gothic New
- [ ] Doctor / health-check script (category K)
- [ ] Welcome dashboard teaching the shell mechanics (category J)
- [ ] Track zsh and bash configs (none in repo), ASCII script, fastfetch image pack, SDDM theme config

## Done in v1 work
- [x] A4: RICE_HOME everywhere, `reload-shell.sh`
- [x] A2: table-driven Hyprland dispatch translation, Niri event stream (see Niri test below)
- [x] A1: IPC split into `Ipc.qml`, dead wallpaper code removed, `settings` IPC fixed
- [x] A3: `schemaVersion` + backup/migration for flags.json, every key documented in `docs/FLAGS.md`
- [x] B1: `scripts/theme-targets.py` is the one registry of themed apps (kitty, ghostty, fastfetch, hypr borders); `--list [--json]` for doctor/welcome. Replaces `apply-terminal-colors.py`, `fastfetch/apply-colors.py` and the `terminal.json` file
- [x] B4: unit tests for the contrast/hue rules (`python3 -m unittest discover -s quickshell/tests -v`, 26 tests, ~1 s, no ImageMagick). Found and fixed a real bug: `text_on` returned text below 4.5:1 (down to 4.34) on mid-tone containers
- [x] Qt/KDE theming: `kde` target in theme-targets.py applies a `YemiAuto` KDE colour scheme (Dolphin, Kate, KCalc, Konsole, ... update live); toggle "Theme Qt/KDE apps" in Settings > Appearance (`themeQt`). Verified on Dolphin by screenshot
- [x] F: Alt+Tab overview. `AltSwitcher.qml` 1,380 -> 989 lines: layouts are `AltGrid/AltList/AltStrip.qml` with one shared `AltHoverSelect.qml` (was copy-pasted 3x), pure window logic is `altwindows.js` (recency order, ghost filtering, walk stepping, focus classification) with 16 tests. Verified against the previous code on your live windows (same list, same order) and live overlay in all 3 layouts incl. hover-select. Fixed app labels: reverse-DNS ids showed as "Com Anthropic Claude" / "Org Telegram Desktop", now "Claude" / "Telegram" (desktop entry name first). Bind lines and behaviour documented in `docs/ALT-SWITCHER.md`
- [x] E: wallpaper stack hardened. `scripts/wallpaper-health.sh` (read-only check of skwd, service, socket, renderer, folder, saved pick, jq/ImageMagick/ffmpeg; `--json`); `set-wallpaper.sh` fails at once without skwd (was a 90 s wait), starts a stopped service, reports an empty folder, restores the state file when a paint fails, writes `~/.local/state/quickshell/wallpaper-status.json` instead of notify-send; the Wallpaper screen shows it as a banner with the fix and a Retry. 34 tests. Also fixed `jq '.wallpaperVideoEngine // true'` (the kill-switch could never be off), removed a leftover `hyprctl reload` that reloaded the whole Hyprland config on every wallpaper change, and stopped Walls.qml restarting the sync watcher every 2 s on a machine without skwd
- [x] D1: `Pill.qml` 1,999 -> 1,311 lines: `PillHover.qml` (expanded cluster), `PillQuickChooser.qml`, `PillQuickCount.qml` split out in place. Verified: loads with no errors, and the live pinned pill matches a before-merge capture (icons and outline identical; only clock/battery/temperature values differ)
- [x] D3: MusicPanel and the pill Media card stay separate (documented in `docs/FEATURES.md` section 4); one canonical active-player rule now lives in `services/Players.qml` (skips `skwd-music` and the `playerctld` proxy, prefers playing > paused with a track > controllable), so the media keys and visualizer follow the player the Media card shows. `bash quickshell/tests/qml/players-pick.sh` (10 cases)
- [x] D2: launcher usage lives only in `~/.local/state/yemi-shell/launcher-usage.json`; the stale `quickshell/app_usage.json` (created empty by `shell.qml` and `install.sh`) is gone, and `reset-app-usage.sh` now resets the real file
- [x] D4: Link, Wi-Fi and Bluetooth screens say so when NetworkManager is not running, there is no Wi-Fi adapter, or there is no Bluetooth adapter (toggles that cannot work are hidden). Verified in a test window with the system D-Bus unreachable
- [x] D5: Updates follow release tags: `check-update.sh` (version / check) and `apply-update.sh` (fast-forward to the newest `v*` tag, refuses on diverged history), 16 tests; reload now goes through `reload-shell.sh`
- [x] D6: Settings screens back up the config files they edit (Keybinds, Input, Display, Look, Idle/Lock; 9 files) when they open, before any change; Settings > Backups has UNDO (itself undoable) and ORIGINAL per file. Backups in `~/.local/state/quickshell/config-backups/`, first copy kept forever + newest 20. `scripts/config-backup.sh`, 17 tests. Not yet clicked live: UNDO/ORIGINAL (the script and the singleton are tested; the screen was opened and rendered)
- [x] D8: tests for the keybind parsers (`node --test 'quickshell/tests/js/*.test.js'`, 40 tests, also run on the real Hyprland/Niri bind files). They found and fixed 5 real bugs, see below
- [x] C1: removed 4 dead bar popup windows (Network/Bluetooth/Volume/Brightness, 1,717 lines, nothing referenced them); every bar icon already opens a pill surface, so the pill is the canonical UI
- [x] B3: legacy iNiR-compat code removed: `config/Appearance.qml` 196 -> 97 lines (unused font/rounding/spacing passthroughs, `fontSize`, `fontFamily`, `colors` map, 12 of 13 `aurora` entries, `yemiCreamBase`), 20 unused flat aliases in `Dyn.qml`; the 3 visualizers now read `Theme.onGlow` directly
- [x] B2: legacy `wallcolors.py` pipeline removed (both copies, `YEMI_LEGACY_COLORS` branch in `after-wall.sh`, unused `SCHEME_TYPE`)

## Cleanup / dead code
- [x] Quickintosh wallpaper engine path removed (`WallpaperEngine`, `WallpaperVideo`, `WorkshopWallpapers`, `WallpaperDiagnostics`, `EngineControls`, engine tools; 2027-01-01, see new finds below)
- [x] `settings` IPC loads nonexistent `modules/settings/SettingsWindow.qml` (A1: now opens the settings pill)
- [ ] `modules/osd` is never instantiated
- [ ] ~9 services with no consumer: ScreenTime, TimerService, MemoryPressureService, Hyprsunset, IdleInhibitor, Privacy, Screenshot, SystemInfo, Updates
- [ ] `WallpaperListener` depends on nonexistent `Config.options`
- [x] Legacy wallpaper list/thumb Process blocks in `shell.qml` duplicate `Walls.qml` (A1: removed)
- [x] IPC handlers split out of `shell.qml` into `quickshell/Ipc.qml` (A1)
- [ ] Dead `quickshell/config.d/50-startup.kdl`

## New finds (logged as we go)

### From removing the wallpaper engine (2027-01-01)

- **Removed:** the disabled Quickintosh `WallpaperEngine` / `linux-wallpaperengine` path and its dead code:
  `qi/services/{WallpaperEngine,WallpaperVideo,WorkshopWallpapers,WallpaperDiagnostics}.qml`,
  `qi/services/playback-policy.js`, `qi/ui/settings/pages/EngineControls.qml`,
  `qi/tools/wallpaper-video-render.py`, `qi/tools/engine/{catalog.py,player.py,prepare.py,steam-host.cjs}`.
  Hyprland keeps skwd as its only painter; Niri keeps `Backdrop` + `WallpaperLayer`. The shell's active video
  plumbing stays (lockscreen `LockContext`/`LockVideoPlayer`/`VideoFrameRelay`, glass
  `LiquidGlassBackdrop`/`AnimatedBackdrop`/`WallpaperCrossfade`, island launcher `WallpaperVideoPool`,
  `set-wallpaper.sh`).
- **Kept working:** `WallpaperSettings.qml` is still the bridge, now exposing the real trimmed
  `ShellConfig.options.wallpaper`; folders and favourites update the shell's settings file, and choosing a
  picture still calls `set-wallpaper.sh`. `ShellConfig.qml` dropped the engine/per-display/cycling/shuffle
  fields. Old `island-config.json` files may still contain those keys; they are ignored on load.
- **Settings:** the Mac Wallpaper page (`WallpaperPage.qml`) keeps the static library, photos, videos,
  favourites, collections, pickers, display/fit controls, the desktop/lock-screen target and the video
  switches, plus back/forward navigation; Workshop/engine filters, Worker details and performance
  diagnostics are gone. `catalog.json` search terms and `SOURCES.txt` / `qi-deps.py` were cleaned; unused
  engine/Workshop phrases were removed from `qi/assets/i18n/*.json` (active "Open Steam" and video playback
  strings stay).
- **Re-import:** `qi-yemi.py` removes the engine files again, cleans the unused engine phrases from the
  translations, and patches the retained files (`LockScreen`, `GlassWallpaper`, `LiquidGlassBackdrop`,
  `WallpaperLayer`, `MonitorsPage`, `ShellConfig`, `WallpaperSettings`, `WallpaperPage`, `catalog.json`,
  `qi-deps.py`, `SOURCES.txt`); verified by restoring the old files in a copy of `qi/` and running the
  script twice. Test: `tests/test_wallpaper_engine_removed.py`.
- **Checked live (2027-01-01):** after the merge, `systemctl --user restart yemi-shell.service` started
  cleanly (exit-active, new PID 30788, no new crash report, no load errors in the log). On Hyprland
  `hyprctl layers` shows only `skwd-paper` for the wallpaper, no `quickshell:wallpaper` layer. The live
  `island-config.json` dropped the removed engine keys on load and kept the wallpaper path. The Mac Settings
  Wallpaper page compiles and loaded off-screen against stand-ins (folders/favourites and navigation
  checked), not opened on the live desktop. `WallpaperSettings.apply` still only sets non-video desktop
  pictures. With the engine sink gone, `GlassWallpaper.videoSinks` is empty unless another source registers
  one; lockscreen video does not use it (`LockSurface` uses `VideoFrameRelay` directly). Niri was not
  restarted or tried live (no Niri session).

### From the 38 designs of the island (2026-12-30)

- **Not checked for real:** stopping a screen share (`scripts/stop-share.py`), a USB stick (`scripts/usb-sticks.py`), a second screen (extend, mirror), a print, an incoming call. All
  were tested with pretend ones only: nothing of the owner's was shared, ejected or changed.
- **Not reachable any more:** rosa's own cards for these messages (`IslandBody.qml`: the screenshot pop `qi/yemi/notchevents/ShotPop.qml`, call, timer, record, command, device, weather) are only drawn when a design is
  switched off or for something without a design ("Focus off", tasks). To pack away once the owner has tested the new ones.
- **Missing:** `qi/tools/display-manager.py`, which the Settings pages for displays call: changing a display there cannot work. The island's second-screen keys do not use it.
- **Open:** "Focus off" and tasks have no drawing yet and keep their old text. The Settings samples show each design small, with sample words.
- **Fixed before it went live:** the clock's design also asked for rosa's own `srcClock` switch, which is off by default: with the island used alone the time would never have shown.
- **Fixed before it went live:** Bluetooth devices all had a speaker as their icon. They use the bar's rule now (earbuds, headphones, speaker, mouse, keyboard, else the Bluetooth sign).

### From the side bar and the silver light (2026-12-29)

- **Fixed:** the strips on the closed island (volume, Wi-Fi, Bluetooth) could be cut at both ends: half an icon, "50" without its "%". The drawing kept the narrow
  clip from before the island widened. They have no clip any more. Seen in the test's pictures; whether it also happened on the owner's screen is not known.
- **Fixed:** Hyprland had no volume and brightness keys (`hypr/modules/binds.lua`). Not checked: the real keys of the owner's keyboards.
- **Tests under load:** the five tests of the real closed island (`notchtune`, `notchsize`, `notchflip`, `notchdesk`, `notchlining`) failed in one full run while a
  film was rendered beside it (load 11 on 8 cores), and each passed alone right after. They measure time; run nothing heavy beside them.
- **Not checked:** the side bar on the real screen with a real change (no test may touch the real volume or brightness).

### From the notification without its tile (2026-12-29)

- **Icons:** the owner's references are in `docs/ICONS.md`; more pictures are coming, then the owner says which go where.
- **Workspaces by the bot (built):** while the 5 % battery message stays on the island, a workspace change shows nothing there. Not checked: a named
  workspace on the real desktop, two screens.
- **Tests and sleep:** a full test run during which the computer slept behind the lock screen had two failures in `test_lock_health.py` and five window
  tests; all pass awake and unlocked. Probably the lock test sees the real lock screen (not looked into).
- **Not checked:** the app's own icon with a real app opening; a real player going from song to song.

### From the flips (2026-12-29)

- [ ] **A dip of 3 px as the dashboard opens, now and then (2026-12-29, cause not found).** On the small screen of `notchsize.sh` (1280 x 960) the width
  went from 316 to 313 before it grew to 800, in 2 full runs with the computer very busy (a third time the same day on the large screen, 356 to 353; alone it passed); in 9 more runs with every value recorded it did not come back.
  The dashboard follows the island's own width until two of its frames have been shown, so whatever narrows the island in that moment shows on it.
  That test also fails in other places when the computer is overloaded (load above 20), before this change as well.
- [x] **The capsule's body came after its own content (2026-12-29, fixed).** Whenever it grew or shrank, a pale strip stuck out at its right edge: the
  body was up to 30 px behind. Seen in a film of the flips; the tests asked the island for its size and never looked at the picture.
  `tests/qml/notchshape.sh` measures the picture. A bubble that melts into the island is still drawn the old way, told its size in time.
- [ ] **The live shell works all the time (2026-12-29, not looked into yet).** With nothing going on it took about 14 % of one core on average over
  2.5 hours, and between 45 and 65 % while another program kept the computer busy (`top -H`: half drawing, half the shell itself). The bot is about
  1 % of it. The island alone, at rest on an invisible screen, takes 13 %. Something redraws without need: find which window and why.
- [ ] The charging and low battery messages were never seen with a real battery running low, nor over a full-screen app.

### From the exact size of the island (2026-12-29)

- [x] **Tests on an invisible screen were killed when the computer was busy (2026-12-29, fixed).** KWin has the right to run at real-time
  priority, and this system kills a real-time program after 0.2 s without a pause (`ulimit -a`: rt cpu time; exit 137, empty logs). Start it
  with `setpriv --no-new-privs`, as `tests/qml/notchsize.sh` and `desktopparts.sh` now do.

### From the drawer (2026-12-29)

- [x] The cards ended 8 px further right than the date's pill (the pill keeps an empty edge). They now end together.
- [x] A drawer joined to a button that ends on half a pixel showed two dark dots at the join: the buttons end on whole pixels now.
- [ ] Not tried on a screen with a scale that is not whole (1.25, 1.5): the join may show a faint line there.

### From the board under the date (2026-12-29)

- [x] The island closed every message for its sender when its preview left: nothing could be answered or opened from a list afterwards.
  Mac style: it now stays open (`Island.qml` `letGo`).
- [x] No app ever offered a reply, for the shell never said it can take one (`inlineReplySupported`). Said on the Mac style now.
- [ ] **The same two in the island style** (used alone): its preview and its Notifications page have a reply box that no app can fill. Left as it
  was, for the island alone had to stay as it is. For the island step.
- [x] The Power card's hold was measured by its animation, which can run ahead on a busy computer: Shut down once counted as held after
  0.83 s instead of 1.2. It now needs the real time too (`HoldTile.qml`).
- [ ] The island's own Power card (`notchcontrols/PowerCard.qml`) measures its hold the same way. For the island step.
- [ ] Open messages are not in the board after the shell starts again or reloads (the list is kept in memory, as before).
- [ ] Not tried with a real chat app: whether Telegram, KDE Connect and so on offer the reply. Seen with real D-Bus messages in the sealed box: the
  reply, a button and a dismissal reach the sender.

### From the Wi-Fi and Bluetooth cards (2026-12-29)

- [x] A network never joined before could not appear on the bar's or the island's Wi-Fi card: Quickshell lists those only while its scanner
  (`WifiDevice.scannerEnabled`) is on, and only the pill turned it on. Now on while a card shows networks (`Network.look()`).
- [x] The signal was cut to 0 or 1 (`property int` on Quickshell's 0..1), so it read as nothing or full. Now 0..100. The island and the bar's icon too.
- [x] A wrong password: the refusal was not heard after 8 s, the bad password could stay saved, and the network then never asked again.
- [x] Network names with `&`, `$`, `;` and such were refused without a word. The password was on nmcli's command line; now only for WEP.
- [x] "Saved" went by the profile's name, not the network's.
- [x] `bartime.sh` heard this computer's own battery and failed below 10 %; it now has a pretend one.
- [ ] Networks that ask for a user name too (offices, universities) can not be joined from the card; it says so.
- [ ] Hidden networks (joining one by typing its name) have no place yet. Later, with the two around it (owner; `docs/FEATURES.md`, section 9).
- [ ] Pairing a Bluetooth device that shows or asks for a code (some keyboards) is not handled: `bluetoothctl pair` has nobody to answer it.
- [ ] Not tried with the owner's own router: the tests use a pretend NetworkManager (`tests/qml/fakes/fakenm.py`) with the real shell code. Nor was the
  panel taking the keyboard from Hyprland's focused window tried for typing.

### From the bell (2026-12-29)

- [x] A notification that is only passing through (a song title) counted as waiting once it had closed, because its saved copy forgot what it
  was (`NotifService.archiveClosed`). Fixed; this was so on the island too, so it changes there as well.
- [x] A message answered, opened or closed on the island's preview went on counting as unread. Fixed for the Mac style (`Waiting.read()`).
- [ ] The same in the island style: left as it was (used alone the island stays unchanged). Ask at the island step.
- [ ] Settings -> Island designs -> "Notifications waiting" does nothing in the Mac style now; its line says "The bell on the bar shows these".
- [ ] The bell beside the real island's preview was not tried on the owner's desktop: the test has the real list, bar and island logic, without its window.

### From the button that speaks (2026-12-28)

- [x] Bluetooth switched off and on again was announced as "TWS disconnected", although nothing had just left (`services/BtEvents.qml` kept
  the list from before). It now forgets the list when Bluetooth goes off. This was so on the island too.
- [x] A full-screen app hid the island, and with it every low battery warning. In the Mac style it now comes out for that one thing.
- [ ] The same in the island style: left as it was (the owner wants the island alone unchanged). Ask at the island step.
- [x] (2026-12-29: both packed away, attic/old-charge-faces) The resting island's charging and low battery faces (`islandRestCharge`, `islandRestLow`) are on for a new user in the Mac style too,
  beside a bar that shows the battery already. Off on the owner's laptop. Decide at the island step.
- [ ] A low battery over a real full-screen app was not tried on the owner's desktop: only the pieces are tested.

### From taking off the notification panel, the AI window and the second Alt+Tab (2026-12-28)

Owner, from the list of what had no button: "Notification Center side panel remove", "AI chat window remove", "A second Alt+Tab switcher
remove, the one I have originally would be used and repurpose".

- [x] In `quickshell/attic/` (`old-notification-panel`, `old-ai`, `old-switcher`). The notification service, the island's Notifications and
  AI cards and the owner's Alt+Tab (`modules/altswitcher`) are untouched. With the AI window went its ChatGPT popup, edge glow and
  Settings page ("Intelligence & Assistant"), and with the panel its hot corner action.
- [ ] The AI window's own files stay where they were: `~/.config/macos-shell/ai.json` and an empty `ai-chats` folder. Nothing reads them now.
- [ ] The owner will repurpose Alt+Tab: wait for their design.
- [x] Mission Control (`qi/workspaceoverview`): kept, in the look the owner picked from three pictures (2026-12-28): the strip with a small
  picture of each workspace is always open. Those pictures were blank, because they came from a compiled helper that is not in the repo;
  they are now drawn from the windows. `tests/test_mission_control.py`.
- [ ] Mission Control has no key or button yet (`qs ipc call workspaces toggle`); the owner picks one. Super+Tab is "next window".
- [ ] Its window cards ask for `WorkspaceGlass.frag.qsb`, which is not in the repo either: no glass edge or shadow, only a warning in the log.
- [ ] More files the imported code asks for that are not there: `services/genie.*.qsb` (window genie), `components/icon-style.frag.qsb` (icon
  styles), `emoji/catalog.json` (emoji picker), `tahoedock/icons.json` (dock icons), some pictures in `assets/`. Not checked what each breaks.

### From taking off the widgets panel and the second launcher (2026-12-28)

Owner: "remove the quick touch widgets panel, remove everything ... remove the app launcher. I don't want to have two app launcher running."

- [x] Both are in `quickshell/attic/` (`old-widgets`, `old-launcher`, a README each), with their Settings pages, commands, hot corner
  actions and options. Weather, which was behind the Widgets page, has its own row in the sidebar. `tests/test_attic.py` keeps them out.
- [x] Find: the old launcher's window file also drew the wallpaper and kept the clipboard history the island shows. Both live on in
  `qi/yemi/desktop/`. It also went through the whole home folder every 5 minutes for its file search, and kept a spare wallpaper loaded.
- [ ] The two saved widget lists in `~/.config/yemi-shell/core/widgets.json` are kept, unread (a music and a lyrics sticker).
- [ ] The old search's list `~/.cache/yemi-shell/spotlight_file_index.txt` is no longer written or read; it can be deleted (owner's OK).
- [x] The wallpaper was drawn twice on Hyprland: by skwd (`skwd-paper`) and by `WallpaperLayer.qml`
  (`quickshell:wallpaper`) right above it. `YemiShellRoot.qml` now loads `WallpaperLayer` only when
  `Compositor.isNiri`; on Hyprland skwd is the single painter, while Niri keeps both `WallpaperLayer`
  and `Backdrop` for the wallpaper overview (`tests/test_desktop_wallpaper.py`). Details and live
  check list: `docs/WALLPAPER-LAYER-NOTE.md`.
- [x] Quick Note, the action ring, the menu on selected text and the old power confirmation window are off (owner, 2026-12-28: "remove the
  rest"), kept in `quickshell/attic/`. `tests/test_attic.py`. The ring and the text menu come back as the very last extras
  (`docs/FEATURES.md`, section 8).
- [x] Stage Manager and hot corners are packed away too, so nothing of them runs (owner, 2026-12-28: "nice features to add. But just keep
  all this one for later"). Mission Control's shortcuts sat in Stage Manager's file; they are in `qi/yemi/desktop/MissionKeys.qml` now.
- [ ] Still loaded with no button: the hidden music panel (it has Super+M) and the drag basket.
- [ ] Python helpers beside the shell take about 108 MB together; `islandd` (Rust) takes about 1 MB per job. Rewriting them in Rust, the
  biggest first, is what Rust could save here (the owner asked). The windows and animations are QML, drawn by Qt.

### From the cursor jumping when switching apps (2026-12-28)

- [x] Going to an app from the bar's open apps moved the pointer to the middle of the window: Hyprland's default
      `cursor:no_warps = false`, never set in our config. Now `no_warps = true` in `hypr/modules/input.lua` (owner: never jump).
      Read back live with `hyprctl getoption cursor:no_warps`; the owner has not yet tried it by hand.

### From the rename to YEMI SHELL (2026-12-28)

- [x] Right after a start the bar lit none of the open apps (seen live 2026-12-28): Hyprland's `activeToplevel` stays empty until the
  first switch of windows. `services/runningapps.js` then takes the window's own word (`wayland.activated`). Other readers of
  `Compositor.activeToplevel` still have that gap after a start.
- [x] The window tests ran in the user's real home: they made and changed files in `~/.config/quickintosh` (island, widgets,
      notes). Now every one switches to a throwaway home first (`tests/qml/throwaway-home.inc`).
- [x] Settings → Software Update ran the original project's own updater (`~/.cache/yemi-qi/quickintosh/arch/update.py`), which
      would install their desktop over this shell. Disconnected; the page says there is no updater yet.
- [ ] YEMI SHELL needs an updater of its own (or the Software Update page goes): the owner decides when we reach that page.
- [ ] The logo (`qi/components/logo/yemi-shell.png`, a bitten leaf; start-up screen) is still the original project's drawing.
      The owner has to give one.
- [x] `tests/qml/launcher-load.sh` crashed now and then (SIGSEGV in KDE's `libKF6IconThemes`). Found 2026-12-28: an image with
      `asynchronous: true` draws a theme's icon on a second thread, and KDE's icon library is not made for that; if the shell looks an
      icon up at the same moment, the **whole shell** crashes. The launcher now draws theme icons on the main thread
      (`launcher/services/Icons.qml`), 8 repeats of the test passed.
- [ ] **The same crash can still come from other places** that draw theme icons in the background: `qi/rosa/overlays/cards/NotifCard.qml`,
      `CallCard.qml`, `qi/rosa/overlays/IslandWindow.qml`, `qi/ui/desktop/DesktopIcon.qml`, `modules/island/components/NotificationIcon.qml`,
      `modules/pill/Launcher.qml` (which of these images really get a theme icon is not checked yet). Three of the 38 saved crash reports of
      the live shell name that library (2026-10-05, 2026-10-31, 2026-12-21; the last one was not read closely).
- [ ] The launcher keeps the icons it has drawn: after changing the icon theme the shell has to be restarted to show the new ones.
- [ ] Some keys call a command that has never existed on this machine (`quickintosh ipc ...`, now `yemi-shell ipc ...`):
      `island-shelf/WidgetLibrary.qml`, `services/ShelfState.qml`, `ui/settings/pages/WidgetsPage.qml` (Edit Widgets), the backend.

- [ ] **The night light check starts programs every second** (2026-12-28): once an island page that shows the night light has been
      opened, `services/Hyprsunset.qml` runs `bash`, `sleep` and `pgrep` each second until the shell restarts, only to see
      whether `hyprsunset` is still there. Seen running live. The bar's controls load it at their first opening, not at start.
- [x] **Alarm, Game mode and the phone button after the Control Center went** (2026-12-28): Alarm is an Extensions icon and Game mode
      a level of Do Not Disturb; the phone button stays gone (owner: "we don't need it").
- [ ] **`qi-island.sh` can fail by chance** (2026-12-28, once in five runs): `qi/services/BluetoothState.qml` gives
      "Unable to assign [undefined] to bool" when Bluetooth is not ready yet at start.
- [ ] **An alarm needs the laptop awake** (2026-12-28): it cannot wake it from sleep (that needs a system timer). One missed while
      asleep rings on waking, up to 10 minutes late. It also cannot be heard when the sound is muted.
- [ ] **Game mode is not tried on the real desktop yet** (2026-12-28): tests use stand-ins for `hyprctl` and `powerprofilesctl`.
      Leaving it runs `hyprctl reload`.
- [ ] **The Mac style asks for "SF Pro Text", which is not installed** (2026-12-28): it draws in Noto Sans instead (volume and
      battery numbers, menus...; "SF Pro" is named in 125 files). The bar's date has the owner's own fonts now.
- [ ] **The installed Manrope cannot be used** (2026-12-28): it is split into subsets with the same family name
      ("Manrope ExtraLight"), and Qt falls back to Noto Sans.
- [x] **Settings changed quickly, or several at once, undid each other** (found and fixed 2026-12-28). When Quickshell has written
      `flags.json` it puts the *written* values back into the settings, so whatever changed while the write was on its way was undone:
      in a test 133 of 400 quick changes were lost, and the second of three changes made in one go every time (the face's scripts
      "came back", a card moved twice went back). Reading the file also dropped the settings a version does not know. Now
      `singletons/Flags.qml` reads and writes the file as text and takes changes in one setting at a time (`flagsfile.js`): 0 of 400
      lost, unknown settings stay, a value of the wrong kind in the file is ignored, and a change in Settings reaches the shell in
      about 20 ms. `tests/qml/flags-shared.sh` (written again; it had been lost) and `tests/js/flagsfile.test.js` check it.
- [ ] **`tests/qml/idle-life.sh` was lost** in the revert `56fe468` (2026-12-28): AGENTS.md listed it, the repo does not have it. The
      resting island's own states are checked by `notchrest.sh` and `notchface.sh`; the idle glances and the light sweep have no test.
- [ ] **The new bar went live without its last checks** (the owner's choice, 2026-12-28). Since then the controls button has a test of
      its own (`tests/qml/barbutton.sh`). Still to do: the cable icon with a real network cable or phone (`services/Network.qml`
      `wired`, only tried with stand-ins); the face's low-battery and controls reaction with the real battery and pointer; the moment
      of plugging in and out on the real bar (the charging look was tried with the real battery at 99 %, the rest with a pretend one).
- [x] **The island's Settings page was taken apart** (2026-12-28, my mistake): the new bar's settings and the island's were built as one
      page with five tabs, live for some hours. The owner wanted two pages in one section (docs/BAR.md). The island's page is back:
      all its 683 parts in the same place as in `5a3ea04`, only the Face row added; their saved settings were never touched.
- [ ] **"Hide when not in use" is one switch** (2026-12-28): the page before it had four choices (always, on the desktop only, in
      full screen only, never). The two in between still work if they are in the settings file, but no button sets them.
- [ ] Two at once on the resting island (2026-12-28): a Pomodoro has no circle of its own, so when a pop-up, a timer or a meeting has the island it is out of sight until that ends (rosa's left circle only knows the timer kind).
- [ ] With a song playing, a recording has no Stop key on the resting island (only the dot): stop it from Extensions → Screen record or Live activities.
- [x] Settings → Dynamic Island, every button pressed in a sealed copy of the shell (2026-12-28). Three faults, fixed: "Swipe between pages" and
      "Contextual icons" were saved but the running island read them only when it started (patch `shelfwatchprefs`); the pop-ups "Wallpaper"
      and "Apps opening" had a switch but nothing ever sent them (now `qi/yemi/RosaBridge.qml`, `singletons/AppLaunches.qml`).
- [ ] Workspace pop-up: the first workspace switch after the shell starts shows nothing (`IslandSources.qml` `lastDesk` starts at -1); every one after it does.
- [x] Terminal commands on the island (owner's yes, 2026-12-28): fish tells it when a command of 10 seconds or more ends (`fish/conf.d/yemi-island.fish`,
      `quickshell/scripts/cmd-done.py`); only the command's name is sent. fish only: bash and zsh have no hook.
- [ ] Island pop-ups with no sender: finished/failed (`srcDone`, `srcFail`: nothing emits `IslandBus.finished/failed`), reminders (`srcRemind`:
      only the terminal can add one, `qs ipc call remind add`). Their tiles are off the Pop-ups card until something sends them;
      `tests/js/islandpage.test.js` fails for a tile without a sender.
- [ ] `hyprdo` (a tool of rosa's we do not have) is still called by `qi/rosa/services/Idle.qml` and `helpers/lock/idle-guard.sh` to turn the screen
      on and off, so those calls do nothing. The island's window focus used it too: fixed (patch `rosafocuswin`).
- [x] Settings → Dynamic Island: rosa's old sections had switches that did nothing (Customize shelf, camera in profile tile) or were mislabelled ("Open dashboard with right click" stopped the island opening at all), and Advanced showed 123 raw controls, five read by nothing. Replaced by the owner's cards 2026-12-27 (patch `rosawholepage`); saved values stay.
- [ ] **"Shake dragged files" cannot work yet:** `ShelfState.qml:162` waits for a Hyprland event `quickintosh-drag-shake` that nothing in the repo sends (it came from their compositor plugin; no Hyprland plugin is loaded). So its switch is not on the Settings page. It needs its own shake detection first.
- [ ] Pop-ups with no switch: low battery (on purpose), "while you were away", system updates, a meeting starting, a file added to the tray (`flash(..., true)` with no `src*` setting).
- [ ] Settings → Dynamic Island → Advanced → Position moves the closed island only; the open island is always centred (`IslandDashboard.qml:293`).

- [x] **Every shell restart left two helpers running** (2026-12-27): 26 leftovers counted live from about 22 hours: 12
      `qi/rosa/guard.py` (started by `qi/rosa/services/VoiceCalls.qml`), 12 `gdbus monitor` (`qi/services/NetworkManager.qml`)
      and 2 clipboard `flock` watchers (these two are meant to stay: the lock keeps it at one of each). Some 7 MB each. The first two sit waiting for events, so they do not notice the shell is
      gone, and `yemi-shell.service` has `KillMode=process` on purpose (apps opened from the shell must survive). Fixed: started through
      `setpriv --pdeathsig TERM` like `skwd-wall-sync.sh` (`tests/test_shell_helpers.py`). The old ones go at the next logout.
- [ ] **The Mac style's notification sounds are silent** (2026-12-27): `qi/services/NotificationAudio.qml` plays files from
      `qi/notification-sounds/assets/` (`rebound.wav`...), a folder that was never imported (log: "Notification sound could
      not be loaded", "Call ringtone: Could not open file"). Same cause as the missing `capture/assets/lucide.ttf` below.
      Needs sounds we may ship.
- [ ] `tests/qml/notchai.sh` fails for a while after midnight (2026-12-28, still at 00:49): its sample sessions from earlier then
      count as yesterday ("today 1", "Kilo today 0"). The test's clock, not the page.
- [x] **Settings: the Contextual icons switch always showed "on"** (2026-12-27): `ContextIconsCard.qml` called
      `ActivityIconPolicy.option()`, which does not exist (it was only in the test's stand-in). It now reads the saved
      value, else the default. The stand-in has the real shape now.
- [ ] **The Settings page column is 486 px wide in the default window** (2026-12-27): test Settings cards at 486, not only 716.
- [x] With the Fade, the open notch's two top corners stayed the wallpaper colour while the top edge is black (owner, 2026-12-26). They follow the Fade now (`qi-yemi.py` rosafadewings)
- [x] The open island lost its Fade on a low battery (owner, 2026-12-26): rosa's `shelfLowBatteryBlack` drops it at 15 % and below while unplugged. Off by default now; the switch is still in Settings (`qi-yemi.py` rosafadelowbattery)
- [x] (2026-12-27: the open island, its corners and its scrolling edges are black now, `qi-yemi.py` rosasolidblack; the resting island keeps its colour. Not seen live yet) Settings card 2, Material "Solid black" did not give black: with `Flags.islandDashboard` on, `IslandDashboard.qml` paints the open island `IslandTint.island` (the wallpaper-tinted grey) whatever `shelfMaterial` says, so it only removes the Fade. Same if `shelfLowBatteryBlack` is switched on

- [ ] **Sleep woke straight back up** (2026-12-26 21:27:49, the only suspend in the last 7 days of the journal): asked for
  through `systemctl suspend`, the kernel entered s2idle and left it about a second later ("PM: suspend entry",
  "PM: suspend exit"); the owner powered off by hand at 21:29. Cause not known; the enabled wake sources are XHCI (USB),
  RP09, RP10, AWAC, LID0 and PBTN. Hibernate has still never been tried here.
- [ ] `tests/test_lock_health.py` (the two `LockWrapper` tests) fails while the screen is really locked: `hypr/scripts/lock.sh`
  finds the running lock screen with `pgrep` and stops. Not a shell fault; the test needs a stand-in `pgrep` (2026-12-27).
- [ ] `scripts/screen-record.sh` finds the focused screen with `hyprctl`, so on Niri a full-screen recording names no screen
  (fine with one screen, wrong with several).
- [ ] The recording time on the island starts again from 0:00 if the shell restarts during a recording (`Recorder.qml`
  sets `startedAt` when it reads the pid file).
- [x] 2026-12-26 (fixed the same day: `scripts/heat-sensors.sh` finds the processor's own sensor): `services/SystemUsage.qml` `cpuTemp` reads the first thermal zone, which on the owner's laptop is `INT3400 Thermal`, a fixed 20 °C, while the processor (`x86_pkg_temp`, `coretemp`) was at 61 °C. Everything showing the CPU temperature from it is wrong.
- 2026-12-26: `tests/qml/qi-island.sh` reported bad=1 once while building the charging face, then passed twice in a row with no change (a flaky check; which one was not printed). Watch for it.
- **Git damaged by a crash, 2026-12-26 (repaired):** the machine went down without a shutdown between 07:01 and
  12:19 (next boot 12:19, no shutdown record). Git had just written a commit (60d0008, the Text grab change) and
  its objects were empty on disk (8 objects, all 07:01:30), so every git command failed; one worktree also had 11
  empty files. Repair: the empty objects moved to `.git/repair-backup-20261226/` (not deleted), `main` and the
  branch set back to the last good commit `ea6a0fa`, one bad index entry (QuickTools.qml) set to the good blob in
  both indexes, the emptied worktree files restored from `ea6a0fa`, the lost change made again; `git fsck` clean.
  The live config's files and the owner's local edits were untouched. Agents now run `sync` after a commit/merge.
- **Island morph feels laggy (2026-12-26, measured; fix later, owner: "we polish that one later"). The owner found the main cause: the machine was in low power mode (plan: animations follow the power mode, docs/ISLAND-TODO.md).** at rest the shell
  uses ~14% of a core and Hyprland ~33%, because rosa's island keeps animating with nothing happening: the Glow
  ("classic") resting look runs the idle crab whenever the user is idle, and after `sleepSec` (45 s) the island
  "breathes" forever; each frame redraws the glow, outline and shadow. The morph springs are also soft
  (`Motion.isleOpenResponse` 0.46, `isleWidthResponse` 0.38, damping 0.86). Card 2's moving pictures keep running while
  the Settings window is open (~39% of a core there; not the island lag: pausing Settings did not change Hyprland).
  Plan: stop the endless idle redraws, firmer morph springs, card 2 pictures only while the window is in front.
- **A squiggle just before a notification opens the island (2026-12-28, owner; mostly fixed, one part open):** measured frame by
  frame in a copy of the shell on an invisible screen. Causes: (1) the card loads late and had no size until then, so the island
  thinned to an empty strip (23 px high, 420 wide) and only then dropped down; (2) a squeeze and a bump played first; (3) the 14
  hidden resting faces, the hidden charging/timer liquids and the hidden rim were laid out again on every frame. Fixed (patches
  pillhiddenfaces, rimhidden, notifguess, notifmorph). Message to finished card: 1.2 to 1.8 s before, 0.33 to 0.53 s after, height
  only grows. **Still open:** the first 5 or 6 frames take 40 to 115 ms each (8 ms would be smooth at 120 Hz). Suspects, not
  proven: the notification centre rebuilding its hidden list on arrival (about 40 to 80 ms once), the hidden dashboard following
  the pill's size, card loading. The QML engine's memory clean-up takes about 0.3 s in small steps and can land on a morph too.
  Tried: holding back the hidden notification list until the morph is over. Two runs each: no clear gain on the second message
  (288, 421 ms without; 364, 465 ms with), perhaps some on the first (828, 879 ms; 658, 626 ms). Not put in.
- **Quickshell uses a lot of RAM (2026-12-28, owner asked; cause only partly known):** live, 12 min after start: about 770 MB (it was
  316 MB on 2026-12-22). In a copy at rest, one run each, RAM plus swap: an empty Quickshell window 104 MB, our shell 421 MB. Not
  the cause: preparing panels early (off: 434 MB), the notification centre loaded ahead (off: 467 MB). Returning freed memory at once
  (jemalloc `dirty_decay_ms:0`, two arenas) gave 375 MB, within reach of the noise. The live shell holds 200 to 350 MB more than the
  copy; why is **not known**. Next: log the live figure over a day (growing or flat?), then switch parts off one by one. Count swap
  too (`SwapPss`), and do not run test copies side by side on this 7.4 GB machine: they push the live shell into swap.
- **Settings → Dynamic Island, Gestures and Contextual icons (2026-12-26, the owner's design):** rosa's "Navigation &
  Favorites" became "Gestures": one switch, Swipe between pages (rosa's `navigationGestures`: with the island open, a
  two-finger touchpad swipe flips Home → File tray → Extensions), kept for others and turned off for the owner. Rosa's
  long "Contextual Icons" card became one switch (rosa's `iconPolicySmart`, "Automatic contextual icons"; there is no
  setting that hides the side icons completely; sizes, state icons and overrides keep their values). `look/SwitchTile`
  hints wrap to two lines.
- **Settings → Dynamic Island, cards dropped (2026-12-26, owner):** Media color, Command Center (Extensions replaces it)
  and Automatic hiding are gone from the page (patch `rosadropcards`); their settings keep their current values. Kept for
  now: Navigation & Favorites (the owner is weighing the touchpad swipe), Contextual Icons, Dashboard (needed to edit
  widgets), the old "Dynamic Island" switches, Calls & Privacy, Advanced (later).
- **Settings → Dynamic Island, card 3 "Workspaces" (2026-12-26, the owner's design):** one switch, "Workspace pop-up",
  for the island's own pop-up when you switch workspace (since 2026-12-29 the bot changes the number, `qi/yemi/notchdesk`;
  setting `srcDesk`, on by default). It has one look only (no other card for it). Rosa's always-on workspace dots
  (`workspaceIndicators`) are removed from the island (patch `rosanoworkspacedots`) and from Settings.
- **Regression, fixed (2026-12-26):** the new `look/Slider.qml` took the mouse wheel, so scrolling the Settings page over
  card 2's sliders changed the island's open size (the owner's became 600 × 200, the minimum, at 20:44). The slider no
  longer takes the wheel; a test checks it. The owner's value was 880 × 300 before.
- **Find: no test compiles rosa's IslandWindow.qml (2026-12-26).** A clash of two handlers of the same name ("Property
  value set multiple times") passed every suite and broke the live island for about a minute until fixed. A quick
  check: load it with `Qt.createComponent` from a probe in the quickshell folder; off-screen it stops at
  "No PanelWindow backend", which is fine, while code errors show before that. Worth a real test.
- **Settings → Dynamic Island, card 2 "Choose your island" (2026-12-26, the owner's design):** in place of rosa's "Shape &
  Material": Capsule and Notch tiles with a moving picture, Other screens (only with two or more screens), Resting look
  (Clean = droppy, Glow = classic; custom stays custom), Material (Fade, Solid black; Liquid glass shown "coming later",
  not pickable), Open width and Open height (rosa's shelf size, its limits and steps). New shared block `look/Slider.qml`.
  Rosa's `shelfOpenOnHover` was read by nothing; now wired (patch `rosahoveropen`, owner's OK): with it on, resting the
  pointer on the island for `shelfHoverDelay` opens its pages, leaving the island and its pages closes them after
  `shelfCollapseDelay`, a click keeps a hover-opened island open. Off by default (`rosahoveroff`), so the island still
  opens on a click until "Opens on: Hover" is picked. Not tried by hand yet (the cursor is the owner's). "Shake dragged files to open basket" left
  this card (it belongs to the File tray card); until then it is only in rosa's own settings.
- **The Original Island is parked (2026-12-26, owner):** "pack it one corner, don't let any of the code run till I want to
  revisit it". The owner's first island (`modules/island/FirstIsland.qml`, `IslandWindow.qml`, `components/`: latto's
  with the media card) no longer starts: the Island and Mac styles always show the Dynamic Mac Island (rosa's), the
  Pill style its pill. One switch: `ORIGINAL_ISLAND_PARKED` in `modules/island/lib/style.js`, read through
  `Flags.islandKindUsed` (IslandRoot, QuickintoshRoot, qi-root.py, Ipc). Settings card 1 has no island choice any more;
  `qs ipc call islandKind set island` is refused. The files stay where they are, because the island services in
  `modules/island/services/` are shared with the Dynamic Mac Island, and the tests still load the Original Island. The
  island style's launcher (Super+Space), wallpaper picker (Super+W) and dock are separate and still run.
- **Settings → Dynamic Island in page design A, "Stack" (2026-12-26):** the owner picked design A (one column of
  section cards) and designs the page card by card. Card 1 "Island" is built: a lifted card (quickshell/look/Section)
  titled Dynamic Island, with choice buttons for the Desktop style (Pill, Dynamic Island, Mac); no island choice since the Original Island is parked. In the Pill style (no Dynamic Island) the page shows only this card (patch `rosaislandonly`) in place of drop-downs (patch
  `rosaislandcard`). The other cards are unchanged until the owner designs them.
- **Settings → Dynamic Island, section 1 (2026-12-26):** the owner kept the section (Island, Desktop style); the
  "Quickintosh" choice is now called **Mac** on screen (the rebrand; the setting's value stays `quickintosh`). Find: the
  Island row shows "Pink" for the Rosa island, because I18n translates the word "Rosa" (Portuguese for pink). Not
  changed yet: the owner is renaming the borrowed names later.
- **Settings, look A, the frame only (2026-12-26):** the owner kept the ported Settings window and restyles it in the
  island's look on one shared look layer (`singletons/Look.qml`, the parts in `quickshell/look/`), so glass can later be
  switched on for everything at once. Only the frame is changed: the grey stage, the sidebar on a lifted card, the
  search box and title; Dynamic Island is first in the sidebar and opens first. **The pages are left exactly as they
  were: the owner designs each page** (a first try that restyled the pages' cards, forced dark and added island
  switches to the island page was undone the same day). New settings `islandWifiCard`, `islandBluetoothCard` (no
  switch on a page yet). `tests/qml/qi-settings.sh` fails as it did before (52 errors from its test setup).
- **Wi-Fi and Bluetooth cards (2026-12-26):** on page 13 like Display and Volume (`qi/yemi/notchnet/`), from two new
  Extensions icons and Home's Wi-Fi and Bluetooth keys (they opened the Settings window before). Three looks each, all
  built: Wi-Fi radar (default), list, glow (`Flags.islandWifiLook`); Bluetooth device (default), list, tiles
  (`Flags.islandBluetoothLook`); no Settings switch yet. `services/Network.qml` gained `forgetNetwork` (nmcli, like the
  pill). Tested with stand-ins only; not yet tried on the real Wi-Fi/Bluetooth by the owner. Limits: the band comes
  from NetEvents' probe (every few seconds), traffic is "since boot" (no per-day counter on the system), and
  earbuds' Left/Right/Case batteries are not reported by BlueZ here, so the Device look shows one battery.
- **Home's battery is the pill bar's battery (2026-12-26):** the owner did not like Home's own battery drawing;
  Home's capsule now holds `notchpower/NotchBattery.qml` (the copy of `modules/bar/components/Battery.qml`): teal
  with a shine and a pulsing bolt while charging, the liquid pill for 4 s after plugging in (not at start-up),
  amber/red when low. Not yet seen by the owner on a real plug-in.
- **Text grab taken out (2026-12-26):** the owner: "not ready ... just remove everything about it". The Extensions icon,
  its card and the QuickTools grabber are gone (20 icons now). The slurp/hyprpicker no_anim rule stays: Screen
  record's area mode and the Colour picker use it.
- **Text grab slow to show its area selector (2026-12-26, superseded: removed, see above):** the shell started slurp 0.35 s after the
  press (a pause only the colour picker needs; removed). Measured: slurp's overlay shows about 1 s after it starts,
  from a terminal or from the shell's service; Hyprland's global layersIn (bounce + slide) adds to it. A
  `no_anim` layer rule for slurp (namespace `selection`) and `hyprpicker` is now in `hypr/modules/shell-layers.lua`
  (owner's OK, same day). The 12 s case in the log never ended (the shell restarted).
- **Files opened in Firefox, 2026-12-26 (fixed):** the shell opened files with xdg-open, and the owner's system
  defaults point PDFs at qoder and folders at the Antigravity IDE (videos at VLC, which is a Flatpak), so files fell
  through to the browser. `scripts/open-with.py` now picks the app by kind: GNOME apps first on the owner's
  machine (Loupe, Showtime, Decibels, Papers, Text Editor, Files), KDE apps on a KDE desktop (Gwenview, Haruna,
  Elisa, Okular, Kate, Dolphin), each falling back to the other family, then mpv / xdg-open; videos go to VLC
  first; unknown files are shown selected in the file manager (`Flags.appFamily`, no Settings switch yet). Used
  by the island (File tray, Storage, screenshot pop-up, recordings), the screenshot and screen-recording services
  and rosa's screenshot card, floating tray and download pill. The system defaults themselves are untouched (the
  owner's to change).
- **Extensions capture tools, 2026-12-26 (fixed):** Screen record, Colour picker and Text grab opened the
  Quickintosh capture overlay, a second full window that bounced in over the island and needed Esc to leave. They
  now use the native tools from `services/QuickTools.qml`: `scripts/screen-record.sh` (slurp for an area, or the
  focused screen; wf-recorder, optional desktop sound), `hyprpicker` (one click, copied) and slurp + grim +
  tesseract (read and copied). Esc still cancels the native area selector. Rosa's island had a recording pill
  design that nothing switched on except its demo: it now shows while the recorder runs (patch
  `islandrecordkind`), and rosa's Stop and Live activities' Stop stop the recorder. Not tested by machine: the
  colour pick and text grab clicks (they need the owner's mouse).
- **Pomodoro lengths, 2026-12-26 (fixed):** focus, break, long break and rounds were fixed at 25 / 5 / 15 / 4 in
  `services/TimerService.qml`; they are settings now (`Flags.pomodoro*`) with − and + on the island's Pomodoro.

- **Notifications only reached the corner (2026-12-26, fixed).** Quickintosh's `settings-preferences.json`
  `notifications.placement` defaults to `"corner"`, so `NotifService.pushPopup` never handed notifications to rosa's
  island; only the corner banners showed. Now every notification goes to the island (patch `rosanotifpoproute`) and the
  banners are off while rosa's island runs (`QuickintoshRoot.qml`). Open edge: when `islandProvider` is "rosa" but
  rosa's island is not enabled yet (start-up cover), a notification goes to the island and is not shown. Also:
  rosa's island draws a coloured glow, ring, rim and shadow in the app's colour; these are now off for grey
  pop-ups (`rosanotifpopquiet`).
- **AI page, 2026-12-26 (new):** Amp keeps its sessions online, so the page shows only whether Amp is installed or
  running. Claude Code sessions show tokens but no cost (its session files do not hold a cost). The reader's first
  run reads every Claude Code session file of the last two weeks (about 7 s here); later runs reuse a cache in
  ~/.cache/yemi-shell/agent-sessions-cache.json and take about 1.5 s (the busy session's file changes all the time).
  Codex and Gemini have settings folders but are not installed, so they are not listed.
- **notchevents test sees a real running timer, 2026-12-26 (new):** tests/qml/notchevents.sh fails its "+1 min with no
  timer running" check while a timer runs on the live island (the timer state is shared with the test process). Not a
  code fault: rerun once the timer is done.
- **Island material, 2026-12-26 (new):** 42 island files now take their greys from `singletons/IslandTint.qml`
  instead of islandstyle.js; .js libraries and a few literal colours (the Display card's sky, the Volume wave stage,
  coloured keys, chips) keep their own colours on purpose. The tests run on a solid stand-in
  (tests/qml/fakes/singletons/IslandTint.qml), so the dynamic colours were only checked live and in
  tests/js/islandtint.test.js. The full scheme surfaces were too deep a green on the owner's wallpaper, hence the 45 % lean.
- **Power card, 2026-12-26 (new):** tested only with a stand-in session that writes down the key; Lock, Sleep,
  Restart, Shut down and Log out were never run for real (they would lock, suspend, reboot, power off or log the
  owner out). The commands are the pill's power menu's (hypr/scripts/lock.sh, quickshell/scripts/logout.sh,
  systemctl suspend / reboot / poweroff). The power mode rows and the battery ring were not tapped live.
- **Display and Volume cards, 2026-12-26 (new):** tested with stand-ins only (the real screen, Night light and
  sound were never changed in tests). The Volume card's buds tile shows "Bluetooth", not the buds' battery. Night
  light has no sunset schedule (hyprsunset is on or off), so the faders look offers warmth presets instead of
  "Off / Sunset / Always" from the preview. Dragging the brightness runs brightnessctl at most every 60 ms.
- **Small leftovers, 2026-12-26 (new):** the Music player switch was checked only with one player open (the pill
  hides then); two players at once were not tried. Stats' ping sends one small ping to 1.1.1.1 every 5 s while the
  network graph shows (nothing about the user; Cloudflare sees the address). The quit key quits every process of
  that name that belongs to the user (`pkill -u $USER -x`), after a second tap; the desktop, shell, sound and
  system helpers have no key (notchstats.js KEEP). Quitting and the power tile were not tapped for real in tests
  (they would quit an app or change the real power mode).
- **AI page agent row, 2026-12-26 (new):** the reader now knows Codex and Gemini too, but only whether they are
  installed or running: their session files are not read, because neither is installed here to check the format.
  The Home Claude card's Claude switch is waiting for Home's edit layout (docs/ISLAND-TODO.md); the card only opens
  the AI page on Claude for now. Agent cards on the AI page show cost only when the agent records it (Kilo,
  OpenCode, Goose).
- **Widget detail page removed, 2026-12-26 (owner):** `ShelfState.openDetail` now does nothing, so rosa's Action
  Ring entries that opened a widget (calculator, notes, focus, terminal, transcription, ring settings) do nothing
  when picked; the ring itself is rosa's and not on the owner's island by default. Rosa's system-stats activity
  used to open page 2, which the island leaves empty; it now opens Home's Stats view.
- **Extensions row, 2026-12-26 (owner):** Weather, Camera, Live and Storage icons added (pages with no tab
  and no Home card of their own), and a Stats icon that opens Home's stats view, so the row has 20 icons; the Sound icon
  came earlier.
- **Storage page, 2026-12-25 (new):** rosa's cleanup panel had "Add project…" (pick a project folder to review
  its build outputs) and "Enable weekly cleanup"; the island's Clean up panel leaves both out for now. Its
  uninstall confirm leaves out rosa's "Also move personal data to Trash" choice (personal data is always kept).
  Moving to Trash and uninstalling are not pressed by the test (they change the owner's files and apps).
- **Camera mirror, 2026-12-25 (new):** the test keeps the real camera off on purpose (it would switch on the
  owner's webcam), so the live picture, the mirror flip and Snapshot saving to ~/Pictures are not tested by
  machine. rosa's page set `mirrored: true` on VideoOutput, which Qt 6 does not have; the island flips the
  picture with a Scale instead.
- **Sound sources, 2026-12-25 (new):** rosa's page had no way in from the island's tab row, so the Extensions
  row gained a 15th icon, "Sound", that opens it (the owner's list was 14; easy to drop). Bluetooth headphones'
  battery is not shown on the device card yet. The test only reads the real Pipewire (no volume, mute or device
  changed), so dragging, muting and switching devices are not tested by machine.
- **Going live can leave the old code running, 2026-12-25 (found):** `qs -p shell.qml kill` stops the shell,
  but `yemi-shell.service` relaunched it about 3 s later, before `git merge --ff-only` had finished, so the
  live shell kept the pre-merge code (the old File tray showed) and `start-shell.sh` saw it running and did
  nothing; the kill also left a crash report. Safe order: merge first, then `systemctl --user restart
  yemi-shell.service`, then check `qs list` shows a launch time after the merge.
- **File tray, 2026-12-25 (new):** rosa's "Share with KDE Connect" opened a nearby-devices picker; the island's
  File tray sends rosa's plain share action instead (the backend's LocalSend/KDE Connect path), so the picker
  is not shown. "Show in folder" now asks the desktop's file manager (org.freedesktop.FileManager1) instead of
  rosa's `quickintosh-finder`, which is not installed. The `zip` tool is not installed either; the tray's ZIP
  key does not need it (the backend uses Python's zipfile).
- **powersaver.sh failed on main, 2026-12-25 (fixed):** it printed "safety net false with power saver false".
  The test started before PowerAlerts was ready (the service waits 3 s after start before it warns), so the
  pretend 10 % warning came too late to be checked; it only passed while the laptop was already in power
  saver. The test now waits for `ready`.
- **Low battery Saver key gave no sign, 2026-12-25 (fixed):** the key ran `powerprofilesctl set power-saver`
  and nothing on the card changed, so the owner saw "nothing happens". The command itself works from the
  shell's service (tested from a terminal and from a `systemd-run --user` unit), and power-profiles-daemon's
  state file shows power saver was set at 08:15 that morning. The key now sets and reads the mode over D-Bus
  (`Quickshell.Services.UPower` PowerProfiles): it lights up "Saver on" with a tick once the mode is really
  power saver, and a second tap goes back to balanced. Confirmed live 16:43:21: the owner's tap reached the
  key (log `[PowerAlerts] Saver tapped: power saver off`) and the mode changed. Safety net (owner, same day): a 10 % or 5 % warning
  left alone for 30 s turns power saver on (not when plugged in, already on, or the owner tapped Saver; a
  pretend battery never changes the real mode). A tap on the island while the low card shows opens Home
  (patch `rosalowtap`). In the live test the battery card went away at once but Home showed about 3 s later
  (recording frames); unclear whether that was the island's own animation or a second tap. The "would turn it on" path was only exercised in Node: the test machine is already in
  power saver. Not proven: that
  every tap reaches the key (no way to click the live island without moving the owner's cursor).
- **Two Do Not Disturb switches, 2026-12-25 (fixed):** rosa's island silences pop-ups by Quickintosh's
  `NotifService.dndEnabled`, while the Do not disturb keys on the island's Home and Extensions (and the bar)
  flip the shell's `Flags.dnd`, so those keys did not silence island pop-ups. `qi/yemi/NotchBridge.qml` now keeps
  the two the same (tested in `tests/qml/notchnotif.sh`).
- **Weather rain picture missing, 2026-12-25 (new):** rosa's weather sky (`qi/ui/widgets/types/WeatherAtmosphere.qml`)
  loads `qi/assets/weather-backgrounds/rain.webp` behind its rain drops, but that folder is not in the repo or the
  live config, so rain and storm skies show only faint drops. (The island's Weather page now draws its own
  falling rain over it, `qi/yemi/notchweather/RainStreaks.qml`; rosa's other weather cards still lack it.) Sunny has its glare without a shader file of its own.
  Found while recording the skies offscreen (they render with `QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl`;
  the plain offscreen renderer shows no sky effects at all).
- **Island Extensions page, 2026-12-25 (new):** replaces rosa's Command Center (page 8). Not done yet:
  reordering the icons on the island (the order can only be set in `Flags.islandExtensions`); Screen record,
  Colour picker and Text grab hand over to the Quickintosh capture tool (`CaptureState`), which only works
  while that layer is running (it is in the owner's setup); the calculator needs `qalc` (installed here, not
  in the installer manifest yet).
- **Island design audit, 2026-12-24 (fixed in part):** shared values now in `qi/yemi/islandstyle.js` (tested);
  the strip and Home read them (cards, keys, pills, text scale: Home 15 sizes and the strip 14 now on one
  8-step scale); Home's accent is the wallpaper's (today was fixed blue, the accent fixed purple). Still
  hard-coded: about 40 greys inside Home's columns, all of Music (42) and Stats (10), the pop-ups; they move
  to the shared values as each card is redesigned.
- **notchpower.sh depended on the laptop being plugged in (fixed 2026-12-25):** its first pretend event
  ("unplug") only fires if the real battery was plugged in when the test starts; on battery it failed. It now
  leaves that first event out of the comparison when it did not happen.
- **Island to-do list, 2026-12-24:** the owner's list of what is left on the island is `docs/ISLAND-TODO.md`.
- **Widget strip, 2026-12-24.** Built (docs/ISLAND-DASHBOARD.md, "Widget strip"). Open: the Command
  Center (rosa's widget grid, page 8) is to be switched to the owner's design later (owner: "leave that
  for now"); more cards to come in the same card language (Notifications, Audio, Files). Found while
  building: a list read back from flags.json is list-like, not a JS Array (`Array.isArray` is false), and
  quick successive writes could be undone by the file re-reading an older write (`services/WidgetStrip.qml`
  kept its own copy and saved it again; not needed since 2026-12-28, `singletons/flagsfile.js`).
  Also found: at the owner's Dashboard width (scale about 0.77) the strip's island was scaled whole,
  margins included, so the cards were taller than their space and their tops were cut flat; now only the
  cards scale (`notchhome.js` VIEWS.widgets.margin).

- **Music card finished (owner, 2026-12-23):** eases open and shut (speakers, lyrics), long titles scroll on
  hover, a volume line plus every speaker (more than four scroll), an idle face. Not seen on screen by me:
  the test copy cannot draw icons or run the hover scroll. Kept for later polish: bigger art with an
  album-colour glow, word-by-word lyrics, switching players from the card, music in the closed notch.
- **Widgets to-do (owner, 2026-12-23):** rosa's expanded island media view and the old Home music widget
  (`ShelfHome`) both hold the music card but were never checked on screen. Leave them for the new widgets
  work, not the music card. Also decided: no full Lyrics page (removed); the card's star: the
  owner removed the star (players share no common "like").
- **Lyrics never came in the Quickintosh style (fixed 2026-12-23):** the island's lyrics service
  (`modules/island/services/Lyrics.qml`) only fetched while the island bar style runs
  (`IslandState.live`), so both media cards (Quickintosh's and the NotchBar music card) showed none.
  Cards now watch through `qi/services/LyricsState.qml`, which makes it fetch. Checked with a real song
  (99 lines from lrclib); no automated test covers the watch path yet.
- **Quickintosh pages hidden behind the NotchBar Home (2026-12-23):** with `islandDashboard` on, rosa's
  floating icon bar under the island is hidden (`qi/rosa/overlays/IslandDashboard.qml`, navigation item:
  `visible: ... && !QsSingletons.Flags.islandDashboard`) and our Home links only to Stats and Calendar, so
  the media player, lyrics, sound sources, file tray, clipboard, widget library and the other shelf pages
  (1, 3-14) cannot be opened from the island. Details in `docs/ISLAND-DESIGN-REFS.md`.
- **Calendar accounts (owner confirmed, 2026-12-23):** signed in; the island reads 5 calendars. Adding to a
  synced calendar from the island is tested on the local calendar only (add, edit, delete round trip); the owner
  checks Google/iCloud from the form.
- **Settings > Weather saved a place nothing read (fixed, 2cac0e1):** the field saved rosa's `weatherPlace`, but
  the island's weather reads `Flags.islandWeatherPlace`, so a typed place never showed. It now saves the island's
  setting (rosa's copy kept in step). Empty now means automatic (ipinfo.io, every 3 hours).
- **qi-services.sh now makes one real web request** (ipinfo.io) because the test runs with no place set; its
  result is not checked, so the test still passes offline. A switch to keep tests offline would be cleaner.

- **Outage I caused, 2026-12-23 (about 1 minute, fixed):** a temporary hover trace added an `onRevealedChanged`
  that NotchHome already had ("Property value set multiple times"), so rosa's island failed to load. I had
  skipped the real-code compile check because the change was "temporary". Restored the committed file and
  restarted. Rule kept: the compile check runs before every go-live, debug changes included.
- **Rosa dashboard right buttons (fixed, a895597):** they slid out and in under a still cursor. Traced live:
  a HoverHandler's own hoveredChanged ran before the combined `cursorNear` binding updated, so it read a stale
  "not near" and started the close timer. The reveal now reacts to `cursorNear` itself. Guarded in notchhome.sh.
- [ ] **Hot-reload crashes still happen after the Qt rebuild.** 2026-12-16 15:24, merging the tray fix (4fee8eb) into the live config: crash `~/.cache/quickshell/crashes/573u455qt`, report says "Qt: 6.12.1 (built against 6.12.1)". Stack: `QQuickItemView::~QQuickItemView` → `QQmlDelegateModel::cancel` → `QQmlDelegateModelItem::destroyObjectLater` while the old shell is torn down, so a ListView/GridView in some module dies badly on reload. Not the Qt mismatch. Quickshell auto-restarted and the shell came back. Safer until fixed: stop the shell, merge, then start it (or restart right after merging)
- [x] Pill tray showed `nm-applet` and `blueman` icons that duplicate the bar's Wi-Fi/Bluetooth pill; now hidden by tray ID (`modules/pill/lib/trayfilter.js`). The applets still run (Wi-Fi password and pairing prompts)
- [ ] Both applets are started by `/etc/xdg/autostart` (`nm-applet.desktop`, `blueman.desktop`), not by the rice; a fresh install depends on the packages being present. The installer/doctor should know about them
- [x] Quickshell crashes during a live config hot-reload: twice now (A2 merge, report r9ikj60qt; A4 merge, report r9itr60qt, last log line "Tried to reinitialize QuickshellTracked"). Auto-restarts OK. Likely the Qt 6.11.2/6.12.1 mismatch; rebuild quickshell-git and retest **Rebuilt 2026-12-16:** `quickshell-git` 0.3.2.r11 built against Qt 6.12.1 and installed; no crash on restart, Alt+Tab and pill screens exercised. Keep an eye on hot reloads after merges before closing for good.
- [ ] A2 Niri event-stream refresh is UNTESTED (no Niri session available). Test on Niri: workspace switch, window open/close, monitor hotplug, and kill/restart niri to check stream recovery
- [ ] Hyprland.qml still refreshes workspaces on a 500 ms timer on top of events; remove after confirming events alone suffice
- [ ] `AppIcons.qml` sends `focus-window --id` (niri syntax) via compositor.dispatch; on Hyprland this passes through untranslated
- [x] `scripts/reload-shell.sh` created (A4); README/MAP now point to it
- [ ] Startup warning: `Mixer: ddcutil read failed, exit code: 124` (ddcutil timeout; ddcutil missing from installer packages)
- [x] Quickshell built against Qt 6.11.2 but system has Qt 6.12.1; `quickshell-git` needs a rebuild (crash risk). Installer/doctor should detect this **Rebuilt 2026-12-16:** `quickshell-git` 0.3.2.r11 built against Qt 6.12.1 and installed; no crash on restart, Alt+Tab and pill screens exercised. Keep an eye on hot reloads after merges before closing for good.
- [ ] `wallpaper random` after A1 refactor not yet tested live
- [x] `reset-app-usage.sh` uses RICE_HOME (A4)
- [x] `niri/config/70-binds.kdl.d12d` (stray backup calling a nonexistent `quickshell/shell`) deleted (A4)
- [x] `wallpaper-thumbs.sh`, `wallpaper-search.sh` and `magick-policy/` moved from `hypr/scripts/` to `quickshell/scripts/` (A4). This also fixes wallpaper search: `Wallpaper.qml` already pointed at `quickshell/scripts/wallpaper-search.sh`, which didn't exist
- [x] Wallpaper dir honours `RICE_WALLPAPERS` everywhere (Walls.qml, shell.qml, Wallpaper.qml empty-state text, thumbs/search/set-wallpaper scripts); default stays `~/Pictures/Wallpapers` (A4)
- [x] Every `RICE_HOME` read in QML now falls back to `$HOME/.config` (A4)

- [x] Niri startup now launches through `start-shell.sh` like Hyprland (A4). UNTESTED on Niri
- [x] Old `quickshell/reload-shell.sh` (pkilled every quickshell) is now a shim to `scripts/reload-shell.sh` (A4)
- [ ] `Cliphist.qml` runs `hypr/scripts/cliphist-thumbs.sh`, which has never existed: clipboard image thumbnails are never generated
- [ ] `quickshell/scripts/start-quickshell.sh` is unreferenced (runs bare `qs`, which loads the wrong config); likely dead
- [ ] First thumbnail build of a big wallpaper library is slow (cold cache: ~460 of 1500 in 2 min); the strip shows blank tiles until it finishes
- [ ] Hyprland binds/autostart and Niri binds still spell out `~/.config/...` for scripts; harmless while the rice lives in ~/.config

- [ ] 15 flags.json keys are stored but never read (see docs/FLAGS.md "Unused keys"); remove in a future schema version
- [ ] `manualHue` / `manualDark` / `manualSat` have no UI or reader; the manual-palette feature looks unfinished
- [ ] Flags values are defaults for a moment at boot (blockLoading does not block before first access); possible first-frame flash
- [x] A flags.json from a newer shell is left alone on load, but any setting change in the older shell rewrites it and drops unknown keys (fixed 2026-12-28: it keeps them)
- [x] `~/.config/skwd-wall-v2/config.json` is now tracked (the stale `skwd-wall/` allowlist entry was replaced). Templates and `.bak` stay untracked
- [ ] `~/.config/skwd-wall-v2/matugen/templates/*` look dead: theme policy is `off` and nothing in the config references them. Confirm, then drop or track
- [ ] skwd is pinned to nothing: the AUR `-bin` packages float to whatever upstream ships. The manifest should pin a tested version (currently 1.0.0_beta.17)
- [ ] `~/YEMI-SHELL/skwd-wall/` is an old v1 copy (config + reload scripts); likely obsolete

### From the island bar (2026-12-17, branch `claude/island-bar`)
- [ ] **Quickintosh desktop style (2026-12-20):** their whole desktop as `barStyle = "quickintosh"`. Not yet checked live screen by screen; the owner will adjust it. Open: their keybind editor needs their Hyprland bridge (not loaded); their global shortcuts (Spotlight, Launchpad, clipboard) need `global, quickintosh:<name>` binds in the owner's Hyprland config; their power menu calls `hyprshutdown` (falls back to systemctl); their AI window calls whatever provider is configured; their lock screen is replaced by qylock.
- [x] **Live check of the Quickintosh style (2026-12-20):** menu bar, Apple menu, control centre, notification centre, Spotlight, Launchpad (the owner's apps), dock, desktop icons and rosa's island all open and render; log clean. Fixed on the way: ControlGallery set `maximumSize` on a PanelWindow (not in this Quickshell); the temporary WidgetState bridge left their widget editor open (their real WidgetState now); the wallpaper bridge lacked calls their screens make; missing Quick Look and sharing icons; connection icons asked for `.png`.
- [x] An SVG failed to parse at start-up in the Quickintosh style (`qt.quick.vectorimage: Expected token numeric literal`). Not seen since the Apple-menu and place icons were redrawn; every SVG in `qi/` (464) loads off-screen. Which file it was is not known.
- [x] (gone with Spotlight, 2026-12-28) Spotlight looks for `/usr/share/icons/Humanity/devices/48/printer.svg` (an app's icon resolved through a theme that is not installed). A system icon-cache matter, not the shell.
- [ ] `qi-all.sh` cannot see errors inside PanelWindow files off-screen (ControlGallery's `maximumSize` slipped through); the live log is the check for those.
- [ ] `qi-deps.py` misses types from a file's own folder (lock screen `mac/`, settings `pages/`); `qi-all.sh` catches them.
- [x] Quickshell lists a folder's types for one another only when the root imports that folder; `qi/ui/settings/pages` is loaded by path, so `qi-register.py` registers it explicitly.
- [x] Their installer (installs packages with root rights) came in through the dependency rounds; removed, and its Apple-menu item opens Settings > About.
- [x] **Rosa's island (2026-12-20):** rosa's Weather and Cava ran their own work. Weather now reads the shell's (`WeatherState`: Open-Meteo, `islandWeatherPlace`; WMO codes turned into wttr.in's, `rosa/services/WeatherCodes.js`, `tests/js/rosa-weather.test.js`); Cava subscribes to the shell's one cava and folds its 50 bars into rosa's 12 (`CavaBars.js`, `tests/js/rosa-cava.test.js`).
  - Kept as is, on purpose: rosa's Network listens through islandd (D-Bus events, no polling) and only falls back to `nmcli` when islandd is down; it also gives the upload/download rates rosa shows.
  - Weather's "soon" (rain or snow in the next three hours) uses the shell's hourly codes; Open-Meteo's list has no chance figure, so a coming wet hour counts as 100 %.
- [x] Mac style menu bar (2026-12-21, seen live): Wi-Fi and Bluetooth show twice. The menu bar's own icons plus the tray icons of `nm-applet` and `blueman-applet`/`blueman-tray`, which the owner's session starts. Fix: hide those two tray items in the Mac style (their menu bar already has Wi-Fi and Bluetooth menus), or stop the applets there.
  Fixed: the menu bar's tray leaves out `nm-applet` and `blueman` (`qi/yemi/TrayFilter.js`, patched in by `qi-yemi.py`, `tests/js/qi-tray.test.js`). The applets keep running, so the pill and island styles still have them.
- [x] Rosa's island (2026-12-21, owner): once open, the dashboard could not be closed. Upstream it only closed by tapping the island again or right-clicking its body; taps outside went to the app below, and its pointer-left check is switched off (`running: false`). Now a tap anywhere outside the island and the dashboard closes it (Hyprland focus grab), and Esc closes it as a backup (the open dashboard takes the keyboard). Patched in `qi-yemi.py` (`islandwindowclose`, `dashboardesc`); `test_qi_safety.py` checks both.
- [ ] Mac style screenshot tool (2026-12-21, seen in the live log): `qi/capture/CaptureWindow.qml` cannot load `qi/capture/assets/lucide.ttf`, so its toolbar icons are missing. The font (Lucide, ISC) and its licence are in their tree (`capture/assets/`) but were never imported.
- [x] Idle life (2026-12-21, owner): Rosa's resting island was a still black pill (its clock source is off upstream). Now it has a rolling clock that turns into the date (every 5 min by default), weather and battery glances, cute eyes that look around, blink, follow the pointer over the island and change mood (happy, curious, sleepy, surprised), breathing, a light sweep, and sleep after 3 minutes (rosa's doze). Rosa's own notification comet and workspace dots are on by default now; its hover stretch (magnet) and sparkles were already on. Switches: Settings, Dynamic Island page, "Idle animations" (Flags `idle*`). Code: `qi/yemi/idle/` (logic `idlelife.js`, tests `tests/js/idle-life.test.js`, `tests/qml/idle-life.sh`); patched into rosa by `qi-yemi.py` (`islandwindowidle`, `islandconfigdefaults`, `rosapageidle`).
  - First island (`modules/island/IslandWindow.qml`): same idle life on top of its own clock and status icons. **Correction (2026-12-21):** that window was not loaded anywhere when this was written (the notch replaced it in phase 3), so it never ran then; it runs again since the first island is back (below).
  - In rosa a running timer, charging and media show rosa's own activities (they are not "at rest"), so the idle timer ring and charge bar only show in the island style. The eyes follow the pointer only while it is over the island (watching the whole screen would mean polling the cursor).
- [x] Idle life, owner's reference (2026-12-21): the resting island shows the time in bold and the date in grey beside it ("11:38 PM  Mon 7 Dec", face `datetime`, now the default; 24-hour with `idleClock24`). Rosa's workspace dots are off again; a workspace switch rolls the number into the island for 0.9 s and rolls the time back, like the first island (Hyprland's active workspace of that screen). The sleep dot stays and wakes when the pointer passes over it. Eye peeks and the date roll are not used by this face; glances, breathing and the light sweep still run (switches in Settings).
- [x] Owner (2026-12-21): the island choice in Settings is now **Island / Rosa**: "Island" is the first island again (latto's, with the media card; `modules/island/FirstIsland.qml`), in place of Quickintosh's notch, in both the island style and the Mac style (there it sits in the menu bar, no strip of its own; their notch is off). `Flags.islandKind` "island" (default) or "rosa"; the old "notch" means "island". Rosa's resting island is the pill bar's size and font now: 38 px tall, at least 160 px wide, 18 px either side of the text, the pill's font, a 16 px bold time.
  - Not seen live yet: the first island in the Mac style (the desktop runs rosa). It is 36 px tall in a 32 px menu bar.
- [x] Owner (2026-12-21, later): rosa's island stays small, its own size (26 px tall, 92 px minimum; the pill bar size is undone); the time stays bold in the pill bar's font. It is frosted glass now with the island's glass switch (`Flags.islandGlass`): 55% see-through body, no goo (its blobs threshold the alpha and made the body solid), no drop shadow, Hyprland blur rule `rosa-island-blur` (namespace `qs-island`) in `hypr/modules/shell-layers.lua`; the blur needs a Hyprland reload.
- [x] Owner (2026-12-21): no reflection on the resting island: rosa's `sheen` (the gloss on the resting pill) and `glint` default off (`qi-yemi.py` `islandconfigdefaults`). Still switchable in rosa's own config.
- [x] Owner (2026-12-21): "the animations lag behind and skip" and "behind it is still the resting pill". Recorded 25 s at 120 Hz (wf-recorder): no dropped frames (every motion at 8.3 ms per frame), so not a frame-rate problem. The frames showed the cause: rosa's own resting content (music note, its clock) stayed drawn under the idle life's eyes and time and was cut off as the pill narrowed, and rosa's dashboard (its own window) grew over the resting pill, which stayed visible through the glass. Fixed ("one body", `qi-yemi.py` `islandwindowmorph`): rosa's resting content fades out while the idle life shows; the resting pill fades out while the dashboard is open. `test_qi_safety.py` checks both.
- [x] (fixed 2026-12-28 for every window started from now on: settings it does not know stay in the file, and it writes only what changed) The Settings window and the shell both write `flags.json`. A Settings window started before an update keeps old code: on 2026-12-21 one from 10:51 had written last (it dropped `idleClock24`, which it did not know) and the owner's idle switches were back on. Not reproduced in a test (`tests/qml/flags-shared.sh` shows re-reads never write back). Reopen Settings after an update; a restart of the shell could restart an open Settings window too.
- [x] Owner (2026-12-21): recorded every style and switch live (pill; island style with the first island and with rosa; Mac style with both). Frame pacing smooth everywhere, switching clean (no doubled or left-over island). Found: the first island drew the idle life (eyes, date) over its own date and clock, showing through its glass; now its own content fades out under it (one body, like rosa). Its clock is 12-hour like the pill and rosa ("2:54 PM"; 24-hour with `idleClock24`).
- [x] Owner (2026-12-21): Quickintosh's glass tuned to the owner's reference (frosted widgets, not a concave lens): `qi/yemi/frost.js`, on with `Flags.glassFrost`. No lens (magnify 0), no colour fringes (rgb drift 0), blur radius 6 (was 1), thin bright rim; white frost in Light appearance, tinted dark in Dark. A value set for one element in Settings still wins. Settings, Appearance: "Glass" Frosted / Clear / Tinted. The island's own glass (rosa: Hyprland blur) is not this glass yet.
- [ ] **Shell crashes (2026-12-21, 18:28-18:31): cause found in Quickshell, auto-restart in place.** Quickshell died three times within ~20 s of starting. Two core dumps (18:30:08, 18:31:10, SIGSEGV); the first is inside Quickshell itself: `qs::hyprland::ipc::HyprlandIpc::refreshToplevels` -> `Qt::endPropertyUpdateGroup` (Hyprland window tracking, runs on window open/close). It also happened in a run without the island glass, so the island glass is not proven to be the cause; it is off again anyway (the two islands use their previous fill) until this is understood. `skwd-helm` (wallpaper) aborted today at 14:45, 14:56, 18:21 and 18:27. Since 18:31:30 the shell has stayed up. Next: read the core dumps with debug symbols, find which QML reacts to Hyprland's window list during an update, and supervise the shell (systemd user service, `Restart=on-failure`; needs the owner's OK).
  - Done (owner's OK): `systemd/user/yemi-shell.service` runs the shell (`quickshell/scripts/run-shell.sh`), restarts it 1 s after a crash (gives up after 5 in a minute), `KillMode=process` so apps opened from the shell survive a restart; `start-shell.sh` starts the service after its session checks (falls back to a plain launch without it). Tested in `tests/test_start_scripts.py`.
    Checked live (19:51): a forced SIGSEGV; Quickshell's own crash handler relaunched the shell inside the service within a second (the bar came back, IPC answered). It refuses to relaunch a shell that crashes within 10 s of starting; then the process exits and systemd starts it again. The relaunched shell's command line is plain `/usr/bin/quickshell` (no `-p`), so the scripts' `pgrep` checks do not see it; `qs -p ... kill` still finds it by its config.
  - Fix (owner's OK, 2026-12-21): `quickshell/tools/quickshell-pkg/` holds the AUR recipe pinned to the commit the shell runs on (9b0f339) plus `0001-hyprland-toplevel-no-property-update-group.patch`: `HyprlandToplevel::updateInitial` and `updateFromObject` set and notify each property on its own instead of in one update group (monitor and workspace code untouched). Built with `makepkg`, installed by the owner with `sudo pacman -U`. A Quickshell update from the AUR would drop the patch: rebuild from this folder (bump `_commit`, check the patch still applies) until upstream changes that code.
  - Found with gdb (Quickshell here is built with debug info): both crashes are in `HyprlandToplevel::updateFromObject` (`src/wayland/hyprland/ipc/hyprland_toplevel.cpp`): it sets a window's address, title, workspace and IPC object inside `Qt::beginPropertyUpdateGroup()`, and `Qt::endPropertyUpdateGroup()` then calls a property observer whose memory was already freed (frame `??? ()`). Seen on a Brave title change. Same code in the newest Quickshell source on disk (d4c9297). A QML binding watching a window that is destroyed while that update is being delivered is the likely partner; many qi files watch `Hyprland.toplevels`. Possible fix: patch Quickshell to set those properties without the update group and rebuild the package (needs the owner's OK).
- [ ] Rosa's voice-call view needs its Discord hook (`qi/rosa/install-clients.py`, injects `main-hook.cjs` into the Discord app). Imported, not run: the owner's step.
- [ ] islandd is built by hand (`qi/tools/build-islandd.sh`); the installer should build it, like the native plugin.
- [x] Quickintosh's shelf ran `island-shelf/ensure_ring_shortcut.py` on every Hyprland config reload, adding a SUPER+ALT+R keybind to the live session without asking. Removed (`qi-yemi.py`), and `test_qi_safety.py` keeps it out.
- [x] Rosa's island registered the IPC target `island`, which the shell's own IslandState already uses (keys, `qs ipc call island open|close`). Renamed to `rosaIsland`; `test_qi_safety.py` now fails on any duplicate IPC target.
- [x] Live in rosa mode: `GlassPrewarm` referred to `ControlCatalog` (their control centre, phase 6), a ReferenceError. That connection is out until phase 6.
- [x] In rosa mode the island keys and `qs ipc call island open|close` drove the hidden notch. `qi/yemi/RosaBridge.qml` now opens rosa's dashboard on the matching page (media, stats, clipboard, notifications, overview), the calendar panel, or the Settings window's Dynamic Island page; the same key again closes it. Tested in `qi-rosa.sh`.
- [x] `start-shell.sh` checked for a running shell with `pgrep -f "quickshell -p <config>"`, which also matched any command line that merely contained that text (it happened twice from an agent's restart command). `start-shell.sh` and `reload-shell.sh` now match the whole command line (`pgrep -xf`); `tests/test_start_scripts.py` checks.
- [x] Rosa's island showed no background live: its shaders load from `root:/rosa/...`, which the import didn't rewrite to `root:/qi/rosa/...`. `qi-import.py` now rewrites `root:/` URLs, and `test_qi_safety.py` checks them.
- [x] `qi/tools/qi-register.py` first read its own registration lines back, so a module never left the list, and then matched partial names; fixed.
- [ ] **Settings app (phase 4, 2026-12-20): pages still hidden.** Shown: Appearance, Notifications, Sound, Focus, Wi-Fi, Bluetooth, Weather, About. Dock, Control Center, Widgets and Island come with their phases; Lock Screen (qylock kept), Wallpaper (our picker kept) and Battery (power profiles) need a decision; the system pages (keybinds, Hyprland options, printers, users, updates...) need a review each. Details: `docs/QUICKINTOSH-IMPORT.md`, phase 4.
- [x] Quickintosh's Settings sidebar tiles are copies of Apple's System Settings icons, and its connection, Wi-Fi and mixer glyphs look like SF Symbols renders. Not imported; replaced by Lucide glyphs (`qi/tools/settings-icons.mjs`).
- [x] Quickintosh's `WindowManager` service installs their window manager into the live Hyprland session as soon as it loads (`hyprctl eval ... minimize.lua`). Not imported; a bridge keeps only `mode: 'tiled'`.
- [x] `test_qi_safety.py`'s system-command pattern only matched double-quoted commands and missed Python-style `['hyprctl', 'eval', ...]`. It now matches either quote and lists the files it found, each reviewed: `tahoedock/window_navigation.py` (notification click) and the settings backend modules.
- [ ] Their settings, notes, alarms and privacy services keep files in `~/.config/quickintosh/core/` (git ignores it). Upstream paths, kept for now; could move to `~/.local/state/quickshell` like `island-config.json`.
- [ ] The Settings window's yellow and green buttons do nothing (no minimize or zoom without their window manager).
- [ ] **Live check of the Settings window (2026-12-20):** opens from `qs ipc call settings open`; Wi-Fi, Bluetooth (paired devices listed), Notifications and About pages show live data. Finds:
  - [x] Wi-Fi said "No networks found" (or "Wi-Fi désactivé") for about 5 s after the page first opened, while their first `nmcli d w` ran. It says "Scanning…" until the first list arrives (`qi-yemi.py` networkmanager; checked in `qi-services.sh`).
  - [x] The window opened tiled (945×1032 on the left half). Fixed with the owner's OK: `hypr/modules/shell-layers.lua` floats and centres class `org.yemishell.Settings` at 760×680 (not `rules.lua`, which has the owner's uncommitted edits).
  - About shows an iMac picture with an Apple logo: it comes from the icon theme installed on this machine (`IconResolver.byName('computer')`), not from the repo.
  - The portal warns "App info not found for org.yemishell.Settings" (no .desktop file); harmless.
  - [x] Their notification tones (Rebound, Glass, Ping) and rosa's ringtones are Apple's system sounds, so they were never imported and the sound failed to load. They play the freedesktop sound theme now (Message, Bell, Complete; phone-incoming-call), through MediaPlayer; the import tool blocks Apple's sound folders and `test_qi_safety.py` checks none is in the repo.
- [x] **Live check (2026-12-17, Hyprland, eDP-1):** branch shell started clean; pill style looked the same as before; switched pill → island → pill → island live with no crash; the island expands on hover with our data (stats tab), one notification = one island banner and no pill toast; back in pill a notification is a normal pill toast; `qs ipc call settings toggle` opens Settings in island mode and the island hides while it is open. Fixed during the check: island text was near-invisible (Dyn.onSurface reads black at runtime, and the engine's `outline` is too dark for text)
- [ ] Live check still to do: fullscreen hide (no window had focus during the check, and focus was not taken from the owner's windows), the island's gear button and DND toggle by mouse
- [ ] `Dyn.onSurface` reads `#000000` at runtime even though its binding has a fallback (QML quirk with `on*` property names). Nothing but the island used it; the island now reads `Dyn.active.on_surface`. Rename the Dyn properties (e.g. `textOnSurface`) before anyone else uses them
- [ ] Camera-in-use indicator: the island's Privacy adapter has no camera source (the shell's `services/Privacy.qml` only knows mic and screen sharing), so the green camera dot never shows
- [ ] Wi-Fi in the island: no captive-portal "needs sign-in" detection and no 802.1X (enterprise) login; the overview's network line shows only the active Wi-Fi, never a wired connection
- [ ] Fullscreen hide is Hyprland-only (latto reads `Hyprland.monitorFor(...).activeWorkspace.hasFullscreen`); on Niri the island stays over fullscreen windows. Niri is otherwise untested for the island too
- [ ] The pill's own volume/brightness OSD is hidden in island mode (no resting pill); the island shows those through latto's Hud instead. `modules/osd/` exists but `shell.qml` never loads it
- [ ] Two pomodoros now exist (the pill's `TimerService` and the island's latto `Timers`); they are independent and can both run
- [ ] Two process samplers can run together (pill sysmon's `SystemUsage.topProcesses` and the island's latto `Processes`, which ranks per app by CPU and memory)
- [ ] Island settings are constants with latto's defaults (`modules/island/services/Settings.qml`); none are in `Flags.qml` or Settings yet (tabs, media always shown, hover to expand...)
- [ ] Agents chip and Claude/Codex hooks (latto `integrations/`) are left out; `services/Claude.qml` is an empty stub
- [ ] Island geometry scales with `Flags.uiScale` only, not with screen height like the pill; font sizes do not scale at all
- [ ] Island lyrics (latto `Lyrics.qml`, on by default) send each playing track's title and artist to lrclib.net. Decide whether to keep it on
- [ ] Island Brightness only knows the laptop backlight; DDC (external monitor) brightness is not offered there
- [x] Pre-existing: `services/Brightness.qml` used an undeclared `backlightAvailable`, so it never read the backlight and stayed at its 0.5 start value (pill and island). Fixed 2026-12-17, test `tests/qml/brightness-read.sh`
- [ ] Review minors left for later (2026-12-17): island volume can read above 100% (shell allows 200%); the lone "Bar style" row draws a hairline under it in island mode; clipboard image entries show their raw preview text; the island's notification history is only the live list, not the pill's saved history; one `closed` handler per banner is never disconnected
- [x] The reference copies `~/.config/quickshell/dynamic-island` and `dynamic-bar` were moved to the trash (2026-12-17, owner's call; the owner keeps their own copy). The island in `modules/island/` is the only copy in the repo now; `modules/island/NOTICE` names the original

### From the island launcher (2026-12-17)
- [ ] Island launcher: the wallpaper picker uses pibble's flat carousel (owner's choice); the parallax carousel and grid are there but not offered in a setting yet; video wallpapers preview in the picker (pibble's player, opened on sight and freed on close; a short pause the first time each video is reached in a visit)
- [ ] Island launcher: no touch/swipe gestures and no power/reboot pull (pibble had both); keyboard and mouse only
- [ ] Island launcher settings (grid size, style, dim) are constants in `modules/island/launcher/services/Settings.qml`, not in the island Settings tab yet

### From the B mapping (2026-12-13)
- [x] fastfetch colours stale since July: fixed by B1 (now rendered from `colors.json`)
- [x] GTK apps wallpaper-themed: `gtk` target in theme-targets.py writes `gtk-3.0/` + `gtk-4.0/yemi-colors.css` and imports it from `gtk.css`; toggle "Theme GTK apps" in Settings > Appearance (`themeGtk`). libadwaita (Nautilus) verified by screenshot; GTK3 verified by resolved colour lookup, and Thunar (GTK3) confirmed by pixel check against the palette; it reads as near-black because views use the darkest surface
- [ ] Dead files from the old pipeline in `~/.cache/yemi-shell/` (all from July, nothing reads them now): `palette.json`, `ghost.json`, `ghostty-colors`, `kitty-theme.conf`, `material_colors.scss`, plus `terminal.json` (no longer written)
- [ ] `after-wall.sh` calls its writes "atomic", but `cat tmp > target` truncates then writes, so a reader can catch a half file (small risk at ~1.6 KB)
- [ ] `after-wall.sh` exits non-zero if `qs ipc call colors reload` fails (`set -e` on the last line), e.g. when the shell is down
- [ ] `hypr-colors.lua` is written but no Hyprland config reads it; borders are off (`border_size = 0`). Wire it up or drop the target
- [ ] theme-targets.py always themes from the `dark` block (as the old fan-out did); a light mood only changes GTK/KDE scheme, not terminals/fastfetch
- [ ] Generated outputs (`kitty/theme.conf`, `ghostty/themes/yemi-auto`, `fastfetch/config.jsonc`) are tracked in git and change on every wallpaper pick; they should be untracked and produced at install/first run
- [ ] `colors.json` is written with `cat >` on purpose (keeps the inode for FileView) but that is not atomic; a reader could see a truncated file for an instant
- [ ] **Dark/light check G fails on ~1 in 5 palettes** (68 of 311 test palettes): on bright saturated hues the dark-mode container stays bright, so `on_primary_container` / `on_error_container` are the same near-black in both moods. Tracked as an expected failure in the tests. Fix: pick container lightness by luminance, not HLS lightness
- [ ] `after-wall.sh` ignores the engine's exit code (`|| true`), so a failed acceptance check (D/E/F/G) still applies the palette with no log line. Log the failed check names to a file at least
- [ ] No test covers `dominance-extract.py` (needs ImageMagick + sample images) or `theme-targets.py` output formats; add small fixture-based tests
- [ ] GTK: running apps only pick the colours up at startup; no live reload. Folder/icon colours come from the icon theme (blue folders stay blue)
- [ ] GTK: KDE's kde-gtk-config owns `gtk.css`/`colors.css`; if it rewrites `gtk.css` the `yemi-colors.css` import is dropped until the next wallpaper change re-adds it
- [ ] GTK: the colour mapping (surface -> window, lowest -> views, primary -> selection/accent) is a first pass; tune after looking at more apps (Thunar, GTK3 dialogs, Firefox/Brave GTK chrome)
- [ ] `Config.appearance` (AppearanceConfig.qml, 113 lines) is now only read by Bar.qml and the two OSD files (`QsConfig.AppearanceConfig`); the OSD module is never instantiated, so check whether Bar needs any of it
- [ ] `Theme.qml` header and comments still say "old public token names" / "iNiR": tidy when the Theme facade is simplified (about 65 files use `Theme.`)
- [x] GTK3/Thunar looked almost black: views now use `surface` (text contrast >= 4.75:1 on all 300+ test palettes) and window chrome one step lighter (`surface_container_low`); sidebars use `surface_container`. Checked with an offscreen GTK3 render, not on the real Thunar
- [ ] GTK3 apps launched while a stale background instance runs (`thunar --daemon`) keep the old CSS until `thunar -q`; no live reload for GTK
- [ ] Qt/KDE: in static palette mode `after-wall.sh` exits before the fan-out, so the KDE scheme only changes on a mood switch (via `apply-system-theme.sh`), not on wallpaper picks
- [ ] Qt/KDE: non-KDE Qt apps that ignore `QT_QPA_PLATFORMTHEME=kde` (Qt5 without the platform theme, Kvantum users) are not covered; Kvantum is not touched
- [ ] `~/.local/share/color-schemes/SkwdMatugen*.colors` are leftovers from the old skwd matugen flow and can be deleted

### From the C survey (2026-12-15)
- [x] System tray enabled: the three commented lines in `modules/pill/Tray.qml` are back on. Quickshell now owns `org.kde.StatusNotifierWatcher` and a test app (kdeconnect-indicator) registered with it. NOT verified visually: where the icons appear in the pill, and right-click menus. Check by hovering the pill with a tray app running
- [ ] Bar.qml still has a dead `systemTrayLoader` and reads `QsConfig.AppearanceConfig` (`appearance`); check whether anything uses it
- [ ] Multi-monitor behaviour of the bar and pill has never been tested (single built-in panel here)
- [ ] Tray: it only exists inside the pill's hover cluster; the bar has no tray (its `systemTrayLoader` is still empty). Every planned bar design (docs/FEATURES.md) needs one

### From the D8 keybind tests (2026-12-15), all fixed
- [x] **Hyprland: editing a bind deleted its options argument.** Rename, rebind or edit dropped `{ repeating = true }` (your 4 window-resize keys stopped repeating) and `{ mouse = true }` (mouse window drag/resize). Now carried over
- [x] **Niri: "Add keybind" appended the bind after the closing `}` of `binds { }`**, a top-level node that makes niri reject the config. Now inserted inside the block, indented
- [x] Niri: rebind / edit command / edit action deleted the line's trailing `// comment` (most binds in your file have one). Now kept
- [x] Niri: rebuilt lines lost their indentation, and renamed name-comments too. Now kept
- [x] Niri: clearing a name inserted an empty `// ` line. Now removes the comment, or does nothing if there is none
- [ ] Niri: `editName` overwrites the nearest comment above a bind even when it is a `TODO` comment that `parse` skips when reading the name (so the name can end up in the wrong place)
- [ ] Hyprland: editing a bind written with a loop variable (`mod .. " + " .. i`, 2 of 40 binds) would rewrite its combo wrongly; the UI should treat those as read-only
- [ ] Hyprland: editing expands a modifier alias to its literal value (`alt .. " + Tab"` becomes `"ALT + Tab"`); same meaning, only cosmetic
- [ ] The Keybinds screen writes straight into `hypr/modules/binds.lua` / `niri/config.d/70-binds.kdl` with no backup (D6)

### From F (2026-12-16)
- [x] **Quickshell crashed during the restart after the F merge (09:37), and nothing restarted it.** Backtrace (`~/.cache/quickshell/crashes/iykckmq4qt/report.txt`): `Qt::endPropertyUpdateGroup()` called from `qs::hyprland::ipc::HyprlandToplevel::updateFromObject` (C++, while parsing Hyprland's window list), with "Qt: 6.12.1 (built against 6.11.2)". This is the known Qt mismatch, now with proof: it is in Quickshell's own code, not in the QML. Quickshell refuses to relaunch a process that crashes within 10 s of starting, so the desktop had no bar until a second manual start. **Fix: rebuild `quickshell-git` against Qt 6.12.1 (e.g. `paru -S quickshell-git`); it changes the system, so it needs your OK.** Until then any restart or hot reload can crash it **Rebuilt 2026-12-16:** `quickshell-git` 0.3.2.r11 built against Qt 6.12.1 and installed; no crash on restart, Alt+Tab and pill screens exercised. Keep an eye on hot reloads after merges before closing for good.
- [x] Nothing supervises Quickshell: if it dies, the bar stays gone until someone runs `start-shell.sh`. A systemd user service with `Restart=on-failure` (installer / category G) would fix that **Done 2026-12-21:** `yemi-shell.service` (see the shell crashes entry above); the installer does not set it up yet
- [ ] A crash also leaves Quickshell's crash-report window (class `org.quickshell`) open on the workspace; it showed up as a 7th entry in the Alt+Tab list
- [x] **F broke Alt+Tab until a full restart, and hot reload hid it.** `AltSwitcher.qml` is loaded through a `Loader`; its new sibling files (`AltGrid` ...) were "not a type" without a `qmldir` in the folder. A hot reload (what every merge triggers) kept the old code running, so checks right after a merge looked fine. Fixed with `modules/altswitcher/qmldir`
- [ ] **Hot reload can mask load failures: after any merge that adds or moves QML files, restart with `scripts/reload-shell.sh` and check the log for `is not a type` / `ReferenceError` before trusting live checks.** Earlier steps (B3, C1, D1, D6, E) were merged under hot reload; a clean restart after the fix showed no other load errors
- [ ] Folders loaded through a `Loader` (`modules/altswitcher`, `modules/music`) need a `qmldir` for any file that uses its siblings; `modules/pill` works without one only because it is imported as a directory
- [ ] `hypr/hyprland.conf` still carries hyprlang `layerrule` lines for `quickshell:altSwitcher` that duplicate the Lua ones in `hypr/modules/rules.lua`; if only the Lua config is read, the `.conf` block is dead
- [ ] The Niri side (binds, `BackgroundEffect` blur, `focus-window --id` focusing) was not tested here (no Niri session)
- [ ] The switcher's own state machine (`next`/`previous`/`cycleNoUi`/`noteFocus` timing with `walkHoldMs`) is still QML-only and untested; only its pure pieces moved to `altwindows.js`. A scripted test would need a fake compositor
- [ ] `iconForApp` and the new `appLabel` each scan every desktop entry per call (once per tile per redraw); cache by app id if the window count ever gets large
- [ ] The overlay closes if you click anywhere while it is up (by design: click-away), which made automated screenshots flaky while someone is using the machine

### From E (2026-12-16)
- [ ] Installing skwd from its own git URL / the AUR packages is still the installer's job (category I); the banner only tells the user the command
- [ ] `wallpaper-health.sh` is not shown in the UI yet; the banner shows only the last setter outcome. The doctor (K) and a "Check setup" button should run it
- [ ] `Backdrop.qml` (Niri wallpaper layer, 238 lines) and `Background.qml` (dim/vignette settings) were not reviewed in E
- [ ] Niri animated-wallpaper path (`SKIP_PAINT`, Backdrop plays the video itself) is untested here (no Niri session)
- [ ] `wallpaper random` (IPC) was never tested live since the A1 refactor; it repaints your desktop, so it needs your OK to run
- [ ] `Walls.apply` increments `Notifs.pendingWallpaperNotifications` before painting; if the paint fails the counter stays armed (not checked what that does)
- [ ] The shell logs `playerctld ... NoActivePlayer` warnings at every start: MusicPanel runs `playerctl`, which starts `playerctld`, which Quickshell then reads as an MPRIS player
- [ ] First thumbnail build for a big library is slow and the wallpaper strip shows blank tiles meanwhile (see the earlier find)

### From D1/D3 (2026-12-16)
- [ ] `Media.qml`, `Osd.qml` and `Pill.mediaPlaying` each still carry their own copy of the player-picking rule; switch them to `Players.pick` / `Players.active` (`Osd` also keeps a "sticky" player the shared rule lacks)
- [ ] **`playerctl` is missing from `install.sh` and the README** though MusicPanel shells out to it (`playerctld` starts on demand, which is why it works for you)
- [ ] `skwd-music` (an endpoint of the old skwd v1 music daemon) is still special-cased in four places; remove once confirmed gone for good
- [ ] The pill reads the geometry of the hover cluster's items to place its glow anchor (`PillHover` exposes `ws`, `hoverRow` and 8 status icons as aliases); keep in mind for the pill redesign, the two are coupled
- [ ] No automated render test for the pill: in a standalone test window it draws an empty card (it needs the real shell around it), so UI refactors are checked by before/after screenshots of the live shell (`pill peek` pins the pill, repeatable)
- [ ] A persistent system notification ("Reboot recommended") keeps the pill in toast mode indefinitely and hides the hover cluster until dismissed or pinned
- [ ] The 17 per-surface loaders in `Pill.qml` are still 17 near-identical 14-line blocks; a shared loader was rejected because it changes when each screen receives `s`/`open`. Revisit with the redesign

### From D2/D4/D5 (2026-12-16)
- [x] Release tag `v1.0.0-beta.1` is now on origin, so Updates reports "up to date" against GitHub. Future releases: tag and push (`git tag vX.Y.Z && git push origin vX.Y.Z`); the `~/YEMI-SHELL` clone also has its own separate `v1.0.0` tag
- [ ] The Updates screen used `~/YEMI-SHELL` (a separate clone, different history from `~/.config`); it now uses `~/.config` when that is a git checkout, so the version it shows is the one you run. `~/YEMI-SHELL` is probably obsolete
- [ ] For installs from a separate clone, an update only fast-forwards that clone; applying it needs the rewritten `install.sh` (category I), the screen says so
- [ ] The old "reload" step called `qs ipc call reload`, which has never existed, so nothing restarted after an update; fixed
- [ ] `reset-app-usage.service` (reset launcher ranking on logout) is installed by `install.sh` but not on your machine, and was resetting a dead file; it now targets the real one, so a fresh install would start resetting the ranking at logout. Decide whether that service should exist at all
- [ ] `install.sh` still creates the dead `quickshell/app_usage.json` (left in place: it has uncommitted edits in `~/.config`); remove it in the installer rewrite
- [ ] Two state directories: `~/.local/state/quickshell/` (flags, backups) and `~/.local/state/yemi-shell/` (launcher usage, events, wallpaper); pick one and migrate
- [ ] D4: `nmcli` itself is never checked for (only whether NetworkManager runs); `Devices` (ddcutil, nvibrant) has no absent-tool states yet; Bluetooth "No adapter" may flash for a moment right after the shell starts

### From D6 (2026-12-16)
- [x] **Quickshell died during the hot reload after a merge** (merge 3d4034f, about 23:58), with no crash report; only `skwd-helm` core dumps at 23:56 and 23:58 remain. Restarted with `start-shell.sh`. Same family as the two earlier reload crashes; the Qt 6.11.2 vs 6.12.1 mismatch is still the prime suspect. Rebuild `quickshell-git` and retest. (Merging while the shell runs is the trigger; a restart after merging is safer) **Rebuilt 2026-12-16:** `quickshell-git` 0.3.2.r11 built against Qt 6.12.1 and installed; no crash on restart, Alt+Tab and pill screens exercised. Keep an eye on hot reloads after merges before closing for good.
- [ ] Backups are taken when a screen opens, so hand edits made in an editor are only captured the next time that screen opens
- [ ] The Look screen has its own restore-defaults (`decoration.defaults.lua`); Backups > ORIGINAL restores the file as it was before the shell first edited it, which can differ
- [ ] Niri: Backups does not reload Niri after a restore (it live-reloads its config on file change; unverified)
- [ ] No size or syntax check before a config is written; a bad write can still break the compositor until you undo

### From the A review (2026-12-13)
- [x] `skwd-wall-sync.sh` leaked on every shell restart/crash (8 orphan copies, each re-running `after-wall.sh` per pick). Fixed: `setpriv --pdeathsig TERM` + loop in the main process + EXIT trap that kills `skwd-helm watch`; orphans killed. Also reads `paletteMode` per event (was read once at start) and no longer dies under `set -u` when `XDG_CURRENT_DESKTOP` is unset
- [ ] Two notification servers inside one shell: the log says `org.freedesktop.Notifications` is "already registered" while the owner is this same quickshell process
- [ ] A2 Niri refresh can drop an update: if an event lands while the 3 snapshot queries are still running, setting `running = true` is a no-op, so the state stays stale until the next event or the 5 s safety timer
- [ ] A2 Hyprland `fullscreen <mode>` ignores its argument (`fullscreen 1`, maximise, becomes real fullscreen); `movetoworkspace <ws>` with no window sends `window = ""`

- [x] **G: the lock screen is not reproducible.** `install.sh` clones qylock unpinned (`--depth 1`), but the running copy `~/YEMI-SHELL/qylock` sits at `db61a97` with **uncommitted local patches**: `lock.sh` session-type detection, `lock_shell.qml` `isWayland`, and `numLock = false` in 39 theme files. A fresh install would get an unpatched lock screen. Plan: pin the commit and track the patches in `qylock/patches/` **Done:** `qylock/PIN`, `qylock/patches/`, `qylock/setup.sh`; verified a fresh setup reproduces the live 40 files byte for byte
- [x] **G: `hypr/scripts/lock.sh` fails silently** if `~/.local/share/quickshell-lockscreen/lock.sh` is missing: hypridle's `lock_cmd` then locks nothing and nobody is told **Done:** it now prints an error, sends a critical notification and exits 1. Its "already locked" guard also matched any process mentioning `lock_shell.qml` (an editor, a stuck `git diff`) and silently skipped the lock; it now matches only `quickshell -p ... lock_shell.qml`
- [ ] **G: four SDDM config files fight over the theme** (`/usr/lib/sddm/sddm.conf.d/general.conf` = silent, plus in `/etc/sddm.conf.d/`): `inir-theme.conf` (ii-pixel), `kde_settings.conf` (silent), `theme.conf` (pixel-night-city, written by qylock's `sddm.sh`). Last in name order wins, so the active theme is an accident of file naming. The SDDM theme dirs in `/usr/share/sddm/themes/` are owned by no package `scripts/lock-health.sh` now reports this and names the files; the fix itself needs your decision (open questions below)

- [ ] **G open questions for you:** (1) is `pixel-night-city` from the pinned qylock the SDDM theme you want, or a different third-party one? (the old "SDDM theme git URL + name" question); (2) should SDDM get wallpaper-derived colours? qylock's themes are fixed pixel art; (3) should the installer remove or ignore `kde_settings.conf` / `inir-theme.conf`?
- [ ] G: the owner's live qylock checkout (`~/YEMI-SHELL/qylock`) still carries its patches as uncommitted edits plus an extra `.gitignore` line. `setup.sh` accepts that state (the patches match byte for byte), so nothing to do unless you want it reset to a clean pin
- [ ] G: two stuck `git diff` processes (about an hour old, from an agent terminal) were still running during the review; they are what exposed the over-broad `pgrep` guard above
- [ ] G process note: the first agent attempt left uncommitted work with a corrupt patch, `install.sh` calling a function before defining it, tests that cloned the real GitHub repo and hung, and a `setup.sh` that failed on its own second run. Reworked and mutation-tested in G; keep briefs to one deliverable at a time

- [ ] **H: plaintext secrets in the owner's `~/.bashrc`**: a GitHub personal access token and a Context7 API key are exported there in clear text. They are not in the repo (a new test, `test_shell_env.py` NoSecrets, scans every tracked file for token patterns and fails if one appears) and `shell-env/setup.sh` never copies anything from the rc file. But they were printed in the output of a Claude session while reading the file, so **rotate both keys**, and move them to a private file outside the repo (`~/.config/yemi-shell/secrets.env`, mode 600) sourced from `~/.bashrc`
- [x] H: bash, zsh and fish each had their own copy of the random-picture fastfetch logic; now one script, `shell-env/yemi-fetch`, with a terminal check (no picture escape codes on terminals that cannot draw them), an ASCII-script hook and a plain fallback
- [x] H: fish plugins no longer vendored (99 tracked files -> 7); pinned in `fish/fish_plugins`, tide look kept in `fish/tide-settings.fish`
- [ ] H inputs needed from you: (1) where the custom ASCII script lives (the only ASCII files found are from someone else's repo, `~/Rice Repo Im Not In Use Of/fastfetch/ascii`, not copied); (2) OK to publish the picture pack (127 images, 79 MB) as a release asset, and whether you may redistribute those pictures; (3) the iNiR leftovers `fish/conf.d/inir-env.fish` / `inir-path.fish`: keep or delete?
- [ ] H: `shell-env/setup-fish.sh` and the zsh/bash wiring are tested against stubs only; the first real run on a fresh machine (network, fisher bootstrap) has not been done. `fish/config.fish` (your uncommitted edits) still hard-codes `/home/yemi/.opencode/bin` and calls `fnm env` twice

- [x] I: the committed installer appended a hyprlang line (`env = RICE_HOME,...`) to `hypr/modules/env.lua`, which is Lua: it made Hyprland reject its whole config. The new installer never writes it and removes it if an older run left one (the owner's uncommitted edit to `install.sh` had the same fix, with broken formatting; superseded)
- [x] I: the old installer copied only `quickshell/` into `~/.config`, so a fresh install had no hypr/niri/kitty/fish/etc. config; it now deploys every module in the manifest (merge + backup)
- [x] I: `hypr/hypridle.conf` had `/home/yemi/` hard-coded in `lock_cmd`, so the lock never ran for any other user; the installer now writes the real home. (The Settings > Idle & lock screen rewrites this file with absolute paths too, which is fine)
- [x] I: removed `app_usage.json` creation (dead), the `./setup` references in the README (it does not exist) and the duplicated README Requirements section; `wf-recorder` kept (screenshot tool still calls it) next to `gpu-screen-recorder`; `mpvpaper` is no longer used by the shell and is not installed
- [ ] I: **never run for real on a fresh Arch machine.** All installer tests use stub `pacman`/`paru`/`systemctl` and a throwaway home. Try it in a VM or container before v1.0.0 (the AUR builds, `skwd-*` package names and the repo `quickshell` version in plain Arch are the unknowns)
- [ ] I: `quickshell` is now a repo package with `quickshell-git` accepted as an alternative (the repo build is rebuilt by the distro when Qt changes, which avoids the crash we hit with the stale `-git` build). Check that the version in plain Arch `extra` is >= 0.3 (CachyOS has 0.3.2)
- [ ] I: with `--yes`, AUR packages are built without a review prompt (same as the old installer). Consider a `--review-aur` default
- [ ] I: the installer prints the compositor autostart line but does not add it (kept from before). Decide if it should offer to
- [ ] I: the README feature list may still describe things as they were before the installer rewrite; skim it in category J/K
- [x] Island/qi (2026-12-20): the notch passed every test but failed live with `module "qs.qi.services" is not installed`. Cause: Quickshell only registers a `qs.*` folder as a module when the root `shell.qml` imports it; the island style is loaded later by a Loader and cannot register new ones (the tests imported the modules in their own root file, so they passed). Fix: `shell.qml` imports every `qs.qi.*` module under a private name; `test_qi_safety.py` checks none is missing; `qi-island.sh` now loads its checks through a Loader from `modules/island`, like the live shell. The live desktop had no island, launcher or dock for a few minutes and was restored to the previous island until this fix
- [ ] Island/qi (2026-12-19): lyrics word-by-word (karaoke) timing from enhanced LRC is not carried by the shell's lyrics parser (`modules/island/services/Lyrics.qml` keeps whole lines); Quickintosh's `LyricsTiming.js` can parse it if wanted
- [ ] Island/qi (2026-12-19): Quickintosh's player shows YouTube thumbnails for browser players by reading the browser's history databases (`island-shelf/youtube_thumbnail.py`, via `browser_favicon`) and downloading from YouTube. Off in YEMI-Shell (qi-yemi.py sets `youtubeKey` to ""); make it an explicit opt-in if wanted
- [ ] Island/qi (2026-12-19): the Quickintosh layer needs the native QML plugin `Quickintosh.Render` (built on the owner's machine by `quickshell/qi/tools/build-native.sh` into `~/.local/share/yemi-shell`). The installer does not build it yet; it needs cmake, ninja and Qt 6 base/declarative/multimedia dev files, and the Quickintosh checkout for the source (or a vendored copy of `modules/quickintosh/rendering/native`, GPL-3.0)
- [x] Island (2026-12-18): lyrics still did not show for most Spotify songs: lrclib's exact lookup (`/api/get`) needs the length within ~2 s, and Spotify's length often differs ("Many Man - A COLORS SHOW" is 182.8 s on Spotify, 191 s on lrclib: 404). A miss now falls back to `/api/search` and takes the synced result closest in length, within 20 s (`lib/lyrics.js`, tested; `island-load.sh` fakes both answers)
- [x] Island (2026-12-18): lyrics never loaded for the song already playing when the shell started: `Lyrics.fetch()` ran on the title change before the island was live, was skipped, and was not retried until the next track. Now it also fetches when the island turns live; tested offline with a fake curl in `island-load.sh`
- [ ] Island (2026-12-18): applying the media card, the shell crashed twice within a second, right after start-up (crash reports `6684ofr7qt`, `6684qfr7qt`: empty stack, crash in libc). The log shows "Could not register notification server ... one is already registered", so two shells seem to have started at once. A single restart then ran cleanly and opening the media page and switching tabs did not crash. Likely the start-up race, not the new code; nothing supervises the shell, so it stayed down until restarted (same open item as above)

- [ ] **J (welcome dashboard) and K (doctor) are on hold until the owner describes the design** (2026-12-16). Original plan A to I is otherwise complete; the redesign in `docs/FEATURES.md` also waits for the owner's inputs

### Lighter at rest (2026-12-23, owner: "the shell is taking a lot of resources")
Measured at rest: the shell 2% CPU steady, 316 MB, 61 threads, ~15 helper processes; a resident Settings process (131 MB) with its own copies of two backends.
- [x] The dock polled Hyprland every 1.5 s (`sh -c hyprctl` twice, plus `finder_windows.py` in Python when a window may be hidden: 4 Python starts in 20 s). Now it refreshes on Hyprland's window events and polls every 10 s (`qi-yemi.py` `dockevents`)
- [x] Rosa's voice-call bridge (`qi/rosa/voice-bridge.py`) dies at once (`ModuleNotFoundError: avatar_cache`: the import never copied `modules/quickintosh/voice/avatar_cache.py`; the Discord hook is not installed either) and was restarted every 5 s for ever. Now it backs off to 5 min (`voicebackoff`). The feature itself does not work until both are added
- [x] Fullscreen check (`PrivacyPresentation`) polled Hyprland every 1 s and the dock's occlusion inventory every 2 s, on top of the events they already follow; both safety polls are 10 s now (`privacyslow`, `dockinventoryslow`). Nothing redraws at rest (frames monitor: 0 fps on every window)
- [ ] The Settings window process (`qi-settings.qml`) stays resident after closing (131 MB, its own island-shelf and settings backends). Upstream keeps it warm on purpose; decide whether to quit it on close
- [x] Owner (2026-12-23): Quickintosh's notch replaced by the first island (latto's, no licence file upstream; the owner took responsibility in the 2026-12-16 spec, credit in `modules/island/NOTICE`), in the Mac style (in the menu bar) and the island style. Brought back from `c994d01` without its rosa sizing and idle-life parts. Settings "Island / Rosa" (was "Notch / Rosa")
- [x] **Regression I caused (2026-12-23):** the first deploy of rosa's NotchBar home set `visible` twice on rosa's floating-buttons item; QML refused the whole dashboard ("Property value set multiple times"), and since rosa's island depends on it, the Mac style failed to load: no menu bar, dock or island for about two minutes. Fixed in the next commit (one `visible` binding). `qi-rosa.sh` would have caught it but already fails for another reason; `tests/qml/notchhome.sh` now checks this exact case. Lesson: compile-check patched qi files before going live
- [x] Found while building the Stats card (2026-12-23): `qi/services/ResourcesState.qml` started the shell's SystemUsage for the first watcher and never stopped it, so after any screen looked at CPU or memory the shell sampled every 2 s for ever. It now stops when the last watcher leaves
- [x] My own bug from dashboard steps 2-3: closing rosa's dashboard only shrinks its body and fades its content; it never hides NotchHome, so the "reset on close" (buttons tuck in, calendar back to this month) did not fire live. Rosa now passes `shown` (its open state) and the resets use that; `tests/qml/notchhome.sh` checks it

### Mac style glass (2026-12-22)
- [x] Owner's call: simple Hyprland frost. The live-rule glass (Frosted/Clear, opacity, frost strength, edge light, glass menu bar) was built and tried live, then removed (reverted). Now: Quickintosh panels use their plain mode (see-through fill, `appearance.blurSurfaceAlpha`, 0.3) and one static Hyprland rule `quickintosh-glass` in `hypr/modules/shell-layers.lua` blurs them (`ignore_alpha` 0.2). The screen-capture glass stays off
  - [x] Owner: the bar, notifications and dock still looked unblurred. The menu bar had no fill (nothing to blur): it now gets the panels' see-through fill (`qi-yemi.py` `topbarplain`). Hyprland's blur size was 2 (barely visible): now 8 in `decoration.lua` (also editable in the pill's Look screen; it blurs see-through windows too)
  - [ ] Found live while trying the other version: a live `blur = false` rule does not beat a static `blur = true` rule; a later `ignore_alpha` does

### From the full review (2026-12-22)
Tests that day: Python 234 OK (1 expected failure), Node 126 OK, QML 14 of 17 pass. Live log of the boot: about 5,800 warnings.
- [x] **Fixed 2026-12-28:** the three tests looked for the native plugin (`Quickintosh.Render`) under their own throwaway HOME, so every `qs.qi.*` type failed; they read the path first now. With that gone, `qi-all` and `qi-rosa` also lacked files newer code uses (`services/*.js`, `compositor/`, `look/`, `WifiGlyph.qml`): copied. All three pass, and end when loading ends. The old entry: **3 QML suites fail: `qi-all.sh`, `qi-rosa.sh`, `qi-settings.sh`.** All three load every `qs.qi.*` module in one root and die with "Type X unavailable" chains (`ConnectionIconContrast` -> `AlarmState` -> ... -> `BatteryHistoryState` / `EmojiState`); Quickshell cuts the chain off before the real error. They also fail at older commits (`c5409c3`, `19e3657`), so the cause is likely on the machine (the patched Quickshell build from 21 Dec, or the native plugin), not new code. `import qs.qi.services` alone loads fine. Next: import the 45 modules one at a time (a failed config keeps Quickshell running, so use a short timeout) to find the one that breaks
- [x] (2026-12-27: the line is gone; `run-shell.sh` only adds `~/.local/bin` when missing) **Apps opened from the shell got a short PATH.** `systemd/user/yemi-shell.service` sets `Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin`; the running shell's PATH is exactly that (checked in `/proc/<pid>/environ`). Launcher and dock apps lose `~/.cargo/bin`, `~/go/bin`, fnm and `/var/lib/flatpak/exports/bin`. Fix: drop the line and let the user manager's environment through
- [x] (2026-12-27: a light that is gone is left alone and the list made again, which also finds a new keyboard; `tests/qml/capslights.sh`. The parked Original Island's `CapsLock.qml` is untouched) **Caps-lock poll spams the log (~200 warnings a minute).** `qi/rosa/services/Keyboard.qml` lists `/sys/class/leds/*::capslock` once at start, then re-reads each every 300 ms; after the LED path changed (`input4::capslock` gone) every read fails. Re-list on failure, read less often, or use the island's own CapsLock source. `modules/island/services/CapsLock.qml` logs the same kind of miss (75 this boot)
- [x] (2026-12-27: `qi/yemi/fullscreenfocus.js`. Two causes reproduced: hyprctl answers in plain words when Hyprland cannot be reached, and a window title with `} [` broke the split. Which one it was that day is not known) **Fullscreen check fails about once a second, all day.** `qi/services/PrivacyPresentation.qml` joins `hyprctl -j --batch 'activewindow;monitors'` output with a regex and `JSON.parse` fails (1,123 "Fullscreen focus: SyntaxError" this boot). So the Mac style's hide-on-fullscreen probably never works, and it spawns `hyprctl` on every window event. Use `CompositorQuery`'s socket path or two separate queries
- [ ] Hyprland socket errors in bursts: about 2,200 `ServerNotFoundError` (Quickshell's Hyprland IPC plus `Socket` users in `qi/services/CompositorQuery.qml` and `qi/rosa/overlays/IslandWindow.qml`), and one "`HYPRLAND_INSTANCE_SIGNATURE` is unset" at start. The autostart imports only `WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE` into systemd (`hypr/modules/autostart.lua`), not the signature; it was set this time, but a fresh machine or a re-login could give the service a stale or missing one. Import it too
- [ ] **`/home/yemi` hard-coded in the Quickintosh code:** `qi/services/DesktopFiles.qml` (file actions), `qi/settingsapp/SettingsContent.qml` (update setup), `qi/settingsapp/cloud.py`, `qi/settingsapp/system_updates.py`, `qi/island-shelf/spotify_flatpak.py`. They call programs under `~/.cache/yemi-qi/assembled/.missing/...`, which does not exist even on the owner's machine, so those features cannot work anywhere. Hide them or point them at real tools
- [ ] **The installer cannot rebuild the desktop the owner runs** (`barStyle quickintosh`, `islandKind rosa`): `deps/manifest.toml` and `install.sh` know nothing of `islandd` (`qi/tools/build-islandd.sh`), the native plugin (`qi/tools/build-native.sh`, needs cmake, ninja, Qt dev files), the patched Quickshell package (`quickshell/tools/quickshell-pkg/`) or `yemi-shell.service`. A fresh install works in pill style only
- [ ] **Size:** `qi/` is about 111k of 166k lines and 1,848 of 2,690 tracked files. `shell.qml` imports all 45 `qs.qi.*` modules even in pill style (needed for the Loader, but every start pays for it). Decide which Quickintosh parts stay for v1
- [ ] About 147 MB of video in `screenshots/`: `hero.mp4` is byte-identical to `2026-07-23 18-33-37.mp4` (40 MB), and `2026-07-23 18-33-37.mp4` and `2026-09-16 14-38-59.mp4` (67 MB) are referenced by nothing. Every clone (and the installer) downloads them. Drop the duplicates, or move videos to release assets
- [ ] The AI window (`qi/ui/topbar/statusarea/ai/AiTools.qml`) runs shell commands from the model's reply with `sh -c`. Each needs a click (`approveCurrent`), and a short list of banned patterns blocks the worst ones; nothing else limits it. Decide whether it stays for v1
- [ ] Screenshot "Search with Google Lens" (`qi/capture/backend.py`) uploads the image to uguu.se. It asks first; just know it is there
- [ ] Still dead: 5 services with no user (ScreenTime, MemoryPressureService, SystemInfo, WallpaperListener, Logger; the other 4 from the earlier list are used now), `quickshell/config.d/50-startup.kdl`, `quickshell/scripts/start-quickshell.sh`; `hypr/scripts/cliphist-thumbs.sh` still does not exist
- [ ] `yemi-shell.service` hard-codes `%h/.config/quickshell/scripts/run-shell.sh`, so it ignores `RICE_HOME`
- [ ] Quickintosh state files missing at start (warnings, not errors): `qi/emoji/catalog.json`, `qi/tahoedock/icons.json`, `qi/layered-icons/bank.json`, plus several `~/.local/state/quickintosh/...` files. Check whether they should be generated or shipped
- [ ] A third state folder: `quickshell/state/` inside the config (`shell.qml` `statePath`, music panel position, gif index), next to `~/.local/state/quickshell/` and `~/.local/state/yemi-shell/`; and Quickintosh adds `~/.local/state/quickintosh/` and `~/.config/quickintosh/core/`
- [ ] Docs drift: `AGENTS.md` "Known open items" still says nothing supervises Quickshell, and `AGENTS.md`'s test list does not mention that the three qi suites fail

- **Folders open in a code editor on the owner's computer (2026-12-28).** The default app for `inode/directory` is
  `antigravity-ide.desktop` (`xdg-mime query default inode/directory`), so everything that opens a folder through the default app does
  that: `xdg-open` in `qi/services/DesktopFiles.qml:237,299` and `services/recentmusic.js:40`. The file manager they use (Super+E) is
  started by `~/.config/hypr/scripts/file-manager.sh`. To fix it the shell should use that script when it exists, or the owner
  picks a default file manager; ask which.

- **Fixed 2026-12-29: the Mac tile in Settings brought up the original pill.** Since the rename of 2026-12-28 (`cfe05095`) it saved the style
  as "yemi-shell"; the shell knows "mac" and falls back to the pill. `RosaPage.qml` was wrong while the patch script was right (the patch
  counted as done). A style saved that way is put right at start-up (`migrate-names.sh`). `barpage.sh` now presses all three tiles.

- **The open apps on the bar (2026-12-28), not checked:** a press on a real window (it would move the owner's windows and cursor), two
  windows of one app, several screens, Niri. The first bar's own strip now reads the same list; seen only through its load test.

- **Two files missing in the live log (2026-12-29), nothing breaks:** "Cannot open /usr/share/icons/Humanity/devices/48/printer.svg", about 100
  times at start (an app icon that is not on the computer; the launcher prepares icons in `modules/island/launcher/LauncherRoot.qml`), and the font
  `qi/capture/assets/lucide.ttf` (the folder does not exist).

- **Fixed 2026-12-30: a level could be lost.** `services/Brightness.qml` dropped a level asked while `brightnessctl` was still busy with the one before, so the
  screen could end somewhere else than the slider. Also `brightness-read.sh` was the only test of that service; `notchosd.sh` now drives it with a pretend screen.
- **Two tests fail only on a busy computer (2026-12-30):** `notchflip.sh` (rules, notch) and `notchdesk.sh` failed while several tests ran at once and passed
  again by themselves; three at once with and without the day's change passed six times of six. A battery message is only 3.3 s long, so slow pictures miss it.
- **The side bar (2026-12-30), not checked:** the owner's real screen and speaker, a second screen.
- **Volume and brightness on the island (2026-12-30), not checked:** the real keys, real levels, the real Power saver, a second screen (no test touches them).
- **Fixed 2026-12-30: the tests saw this laptop's own battery.** At 9 % five tests of the real closed island failed (its low battery message was on the island),
  perhaps also the time they failed "under load"; and `powersaver.sh`, on a nearly empty battery, could have switched on the real Power saver. Now every
  test gets a pretend battery (`YEMI_SHELL_PRETEND_BATTERY` in `throwaway-home.inc`, read by `services/PowerAlerts.qml`), which never touches the mode.
- **Music on the island (2026-12-29), not checked:** a real player (names, covers and colours came from a pretend one), two players at once, a second screen.

## Next up
- [ ] Finish the original plan: A to I are done; J and K are on hold for the owner's design. Hand-over notes for the next agent are in `AGENTS.md`
- [ ] Then your redesigns and new features: see `docs/FEATURES.md` (4 bar designs, launcher from your repos, widgets, music panel as a widget, more pill features)

- [x] Docs cleanup (2026-12-16): deleted the shell's leftover junk (old `.old`/`.save`/`.bak` copies, Niri probe output, `README.RESTRUCTURED.md`, an old log), `quickshell/MIC_FIX.md`, `docs/BLUEPRINT.md` and the finished G agent brief. `~/Rice Repo Im Not In Use Of` is kept on purpose as the owner's reference library
