# Bringing Quickintosh into YEMI-Shell (plan, not started)

Asked by the owner on 2026-12-18: take **all of Quickintosh** into YEMI-Shell's island style, and merge it
with the services we already have.

Status: **phase 1 (foundation) done, 2026-12-18.** No screen uses it yet (see "Progress" at the end). Each
phase below is approved, built, tested and applied one at a time.

## The owner's rules for this work

1. **Keep what we built:**
   - the **media card** (it gets small touches only, to match Quickintosh's look);
   - the **launcher** (Super+Space);
   - the **wallpaper picker** (Super+W).
2. **One set of services for both styles.** The pill and the island read the same services. Where Quickintosh
   has a service we already have, it uses **ours**: we copy over only the parts ours lacks. Where Quickintosh has
   something we don't have, it comes in as a new **shared** service in `quickshell/services/`, not an island-only
   copy.
3. **Quickintosh's look and animations** (its motion, glass and island behaviour) become the island style's.
4. **The pill stays the pill.** None of this changes the pill style.

## The source

<https://github.com/Quickintosh/quickintosh>, cloned at `~/Rice Repo Im Not In Use Of/quickintosh`.

- **Licence:** GPL-3.0-or-later. YEMI-Shell is also GPL-3.0, so we may copy it; we keep its notices and add a
  NOTICE, as for latto and pibble.
- **Where the code is:**
  - The shell itself is `upstream/quickintosh/` (Lickintosh, by kelian-4).
  - Quickintosh's add-ons are in `modules/quickintosh/`. Many of them are Python scripts that patch the shell
    while Nix builds it.
- **Size:**

  | Part | Lines |
  | --- | --- |
  | services | ~5,800 |
  | top bar, island and control centre | ~18,500 |
  | Settings app | ~7,100 |
  | widgets | ~4,500 |
  | lock screen | ~3,200 |
  | components | ~2,900 |
  | dock | ~1,700 |
  | desktop | ~800 |
  | OSD | ~1,000 |
  | add-ons | 325 more files |

- **The glass is portable.** It is QML shaders (`components/glass`, `assets/shaders/*.qsb`), so it does not
  need their patched Hyprland.

## Services: theirs against ours

"**Ours**" means: keep our service; island code reads it through an adapter; copy over only the missing parts.
"**New**" means: bring it in as a shared service.

| Quickintosh | YEMI-Shell today | Plan |
| --- | --- | --- |
| MprisState | services/Players (one player-pick rule) | Ours |
| BluetoothState | services/Bluetooth | Ours |
| NetworkManager | services/Network | Ours |
| NightShift | services/Hyprsunset | Ours |
| KeepAwake | services/IdleInhibitor | Ours |
| PowerState, BatteryHealthState, BatteryHistoryState | PowerProfiles, UPower | Ours, plus battery health and history (new) |
| ResourcesState | services/SystemUsage | Ours |
| LyricsState | island Lyrics (lrclib, with the search fallback) | Ours |
| WeatherState, CalendarState | island Weather, island Calendar | Ours; compare features |
| TimerState, StopwatchState, AlarmState, PomodoroState | TimerService, island Timers | Ours for timer and pomodoro; stopwatch and alarm new |
| MediaCaptureState | Privacy, ScreenRec | Ours |
| LauncherState | island launcher (pibble) | **Ours, kept** |
| Theme | Dyn (wallpaper colours) | Their look, our colours |
| ShellConfig (their settings file) | Flags (`flags.json`) | Ours: every setting of theirs becomes a declared Flag |
| ShellMotion, NotchState, WidgetState, WidgetRegistry, ControlCatalog | none | New (motion, island state, widgets) |
| NotesState, TasksState, QuoteState, RecentFiles, DesktopFiles | none | New |
| GameMode, MonitorState, WorkspaceWatcher, GeneralState, IconResolver, I18n, TranslationState | partly (ScreenTime, Compositor) | Decide one by one |
| SettingsLauncher, InstallerLauncher, InstallerState | our installer (category I) | Ours for the installer; their Settings app (see below) |

## Screens: what comes over

| Quickintosh | Plan |
| --- | --- |
| Island (`ui/topbar/notch`: NotchPill, activities, dashboard) | Replaces our island. Our **media card** goes inside its dashboard. |
| Activities (timer, alarm, stopwatch, battery, Bluetooth, capture, game mode, notification) | New island live activities |
| Dashboard (calendar, focus, notes, tasks, performance, profile photo) | New island pages |
| Top bar: menu bar, Apple-style menu, status area, control centre, notification centre, Spotlight | **Take it** (owner, 2026-12-18) |
| Settings app (`settings.qml`, 15 pages) | Fits the owner's plan for a **dedicated macOS-style settings window**; backed by Flags |
| Widgets (desktop widgets and editor) | Fits island list item 8 (a widget platform for both styles) |
| Dock | **Take theirs** (owner), with our auto-hide and wave toggles |
| OSD (volume and brightness pop-ups) | Island handles them today; compare |
| Lock screen | **Keep qylock** (owner) |
| Window switcher | Ours (Alt+Tab, category F) |
| Installer | Ours (category I) |
| Launcher, wallpaper picker | **Ours, kept** |

## What cannot come over as it is

- **Apple's San Francisco fonts** (104 MB in `assets/fonts`) belong to Apple and cannot be published in our repo.
  The installer can use an open font instead, or the owner can install SF themselves.
- **Apple artwork:** the MacTahoe desktop icons (222 MB), the cursor (24 MB) and the App Store icon. These are
  installed as theme packages where they are open (MacTahoe icon and GTK themes come from vinceliuice); none are
  copied into the repo.
- **Nix-only parts:** the patched Hyprland ("hyprglass"), Darling (macOS apps) and the Nix installer.
  Our installer stays.
- **Changes inside other apps:**
  - the Discord companion, which writes into Discord;
  - the Spotify queue, which needs the Spotify Flatpak and a Spicetify add-on;
  - the App Store, which is a separate app (Bazaar);
  - Finder, which is a customised Nautilus.

  Each one would be a separate, opt-in step.
- **Translations:** their texts are French-keyed (`I18n`, fr/en/es). We keep English.

## Phases (each one approved, built, tested and applied separately)

1. **Foundation:** their motion (ShellMotion), glass components and shaders, and their Theme reading our Dyn
   colours. Their settings become Flags (only the ones each phase needs).
2. **Shared services:** the new ones from the table, adapters for the ones we have, with tests.
3. **The island:** their notch pill, live activities and dashboard replace ours. Our media card goes inside,
   restyled lightly.
4. **Settings app:** their Settings window, its pages backed by our Flags (the owner's settings-window item).
5. **Widgets:** desktop widgets and the editor (island list item 8).
6. **Top bar, control centre, notification centre, Spotlight** (owner: yes).
7. **Dock** (theirs, with our toggles) and **OSD**. Lock screen stays qylock.

## Owner's decisions (2026-12-18)

- **Top bar:** take Quickintosh's menu bar. The island style gets their top bar with the island in its middle,
  plus control centre, notification centre and Spotlight. (This replaces the "floating, no bar" island from
  `docs/ISLAND.md` item 1.)
- **Dock:** take theirs. It replaces the dock we built, keeping the owner's auto-hide/always-show and wave
  toggles.
- **Lock screen:** keep qylock.
- **Fonts:** an open lookalike of SF (e.g. Inter) that the installer can install for everyone.

## Progress

### Phase 1: foundation (done 2026-12-18)

- **Where it lives:** `quickshell/qi/`, a folder of its own: `qi/services`, `qi/components`, `qi/assets`.
  - Their imports are rewritten from `qs.services` to `qs.qi.services`, and the same for components and ui.
  - This avoids clashing with our names (both have a `Theme`). One singleton each is still shared by both styles.
  - Copying is done with `qi/tools/qi-import.py`. It never overwrites a file we changed, and it records the
    upstream revision in `qi/SOURCES.txt`. Credit is in `qi/NOTICE`.
- **Brought in:** ShellMotion, GameMode, Theme, ShellConfig, IconResolver, the glass components
  (`qi/components/glass`) and all their shaders.
- **Changed for YEMI-Shell:**
  - **Theme** never touches Hyprland or system settings (`applyToCompositor` is off). Its accent comes from
    our wallpaper colours (Dyn).
  - **Settings file:** `~/.local/state/quickshell/island-config.json`. It keeps their nested layout; each
    phase bridges the settings it uses to our Flags, instead of turning all ~90 into Flags up front.
    The wallpaper already comes from our WallpaperState.
  - **Process sampler removed:** their sampler ran a script we don't ship, every 3 seconds. Our process
    service takes over in phase 2.
  - **Desktop behind the glass** waits for phase 5.
- **Tests:**
  - `tests/qml/qi-foundation.sh` loads everything against fakes with a throwaway state folder. It checks the
    accent, the wallpaper bridge, where the settings file goes, and the motion timings.
  - `tests/test_qi_safety.py` checks by reading the files, never by running them, that Theme can't reach
    Hyprland and that the sampler is gone.
- **Found:**
  - upstream ShellConfig calls `seedWallpaper()`, which doesn't exist in the shell (an add-on probably
    provides it);
  - the glass backdrop needs widget and desktop-file services, which belong to phase 5.

### Phase 2: shared services (in progress)

- **Found:** the real Quickintosh shell isn't `upstream/quickintosh` alone.
  - Its Nix build (`modules/rice.nix`, quickintoshRoot) applies 5 patches and about 110 steps, ~60 of them
    Python patch scripts from `modules/quickintosh`.
  - It copies in its Dynamic Island from **rosa** (<https://github.com/fedyaqq34356/rosa>, GPL-3.0, pinned
    `1944500`) and parts of **Noctalia** (pinned `a08ff36`).
  - Their screens use service features (e.g. `MprisState.selectPlayer`, `applicationArtFor`) that only exist
    after those patches.
  - Rosa's island also uses a small Rust background program, `islandd`.
- **Tools written to rebuild it without Nix** (`qi/tools/`):
  - `qi-assemble.py` reads that build section and runs it as bash with local paths, into a folder outside
    the repo.
  - Nix-only inputs become placeholders under `<out>/.missing/`.
  - `qi-subst.py` stands in for Nix's `substituteInPlace`; `qi-shellqml.py` does the `shell.qml` step.
- **Inputs fetched** to `~/Rice Repo Im Not In Use Of/quickintosh-inputs/` (rosa, noctalia-legacy).
- **Assembled (owner's OK, 2026-12-18)** into `~/.cache/yemi-qi/assembled` (473 MB):
  - It runs through space-free links in `~/.cache/yemi-qi`, because their build steps assume paths without
    spaces.
  - 3 of ~110 steps fail, none that matters: GTK window-button styling, a test-mode replacement, and a
    shader check that scans our temporary copy.
  - Nix-only placeholders: rosa's `islandd` (Rust), the Spotify queue tool (spicetify), cloud drives,
    `quickintosh-query`, the icon bank, the MacTahoe GTK theme, workspace capture, the wallpaper engine,
    and file actions.
  - The finished shell has **103 services** (the base had 41).
- `qi/tools/qi-yemi.py` holds YEMI-Shell's changes to imported files as a script. Rerun it after any
  re-import; running it twice changes nothing.
- **Re-import from the finished shell started, then held back.** The finished glass needs:
  - **`Quickintosh.Render`**, a native C++ QML plugin (frame pacing, window geometry, video frames).
    Nix compiles it from `modules/quickintosh/rendering/native`.
  - their wallpaper services (`WallpaperSettings`, `GlassWallpaper`, `WallpaperFiles`), which overlap ours;
  - `RenderingState`, `SettingsPreferences` and `NativeGlassState`.

  The `qi/` files stay at the tested phase 1 version until the owner decides how to handle the native plugin.


- **Owner's decisions (2026-12-19):**
  - Compile the C++ plugin now.
  - Import services per phase, each one reviewed as it lands.
- **Native plugin built:** `qi/tools/build-native.sh` compiles `Quickintosh.Render` (CMake + Qt) into
  `~/.local/share/yemi-shell/lib/qt-6/qml`. `scripts/start-shell.sh` adds that folder to `QML_IMPORT_PATH`.
  Nothing is system-wide and nothing needs sudo.
- **Glass re-imported from the finished shell.** 38 files now; `qi/tools/qi-deps.py` lists what imported
  files still need.
  - Also brought in: CompositorQuery, NativeGlassState, PrivacyPresentation, RenderingState,
    SettingsPreferences, AppRegistry, AppearanceState, LayeredIcons, I18n, WallpaperFiles (an icon-override
    list, off unless its file exists), `startup/`, `layered-icons/IconAliases.js`.
  - Bridges written for YEMI-Shell:
    - WallpaperSettings (our WallpaperState; no video or engine wallpapers behind the glass yet);
    - WidgetState (only `widgetStyle`, until phase 5);
    - WeatherState ("no weather" until weather is merged later in phase 2).
- **Safety:** `tests/test_qi_safety.py` fails on any imported file with a command that changes Hyprland or
  system settings, unless it is on its reviewed list:
  - Theme: behind a switch that is off;
  - GameMode: runs only on the user's toggle;
  - ShellConfig `setPowerProfile`: runs only on the user's choice; to be bridged to our PowerProfiles.
- **Next in phase 2:** the service bridges (player, Bluetooth, network, night light, keep-awake, power,
  system usage, lyrics, weather, calendar, timers, launcher), then the new services the island needs.

#### Service bridges, part 1 (2026-12-19)

- **Player (`MprisState`):** theirs is imported, because it adds picking a player and app artwork.
  - When you haven't picked one, it follows our `Players` rule, and skwd's and playerctld's endpoints are
    filtered out.
  - The YouTube artwork lookup is **off**: it reads the browser's history databases, so it would be an opt-in.
- **Night light (`NightShift`):** a bridge on our `Hyprsunset`.
  - Their adjustable warmth was the unique part, so it moved into **our** `services/Hyprsunset.qml`
    (`temperature`, `setTemperature`; 4500 K by default, so the pill is unchanged).
- **Keep awake (`KeepAwake`):** a bridge on our `IdleInhibitor`. Their timed mode lives in the bridge.
  - Their Python sleep-inhibit helper is not used.
- **Bluetooth (`BluetoothState`), `PowerState`:** imported as they are. They read Quickshell's built-in
  Bluetooth or hold one value, and run no programs.
- `Quickshell.shellPath("...")` in their files now points into `qi/`.
- ShellConfig's `profileBusy` warned at start-up (read before its processes exist); our copy guards it.
- **Test:** `tests/qml/qi-services.sh`. Mutation-checked.
- **Next:**
  - network (theirs is richer and runs its own `nmcli` monitor, so it needs a careful merge with ours);
  - system usage, lyrics, weather, calendar, timers, pomodoro, launcher.

#### Service bridges, part 2 (2026-12-19)

- **Network (`NetworkManager`):** theirs is imported as it is.
  - Both it and ours read NetworkManager itself, so they can't disagree. Theirs reacts to `nmcli monitor`
    events and doesn't poll.
  - It adds failure reasons, password prompts, saved networks, connection details, forget and DHCP renew.
  - It brings `Wired` (wired links; a `wired.py` check every 30 s) and `lock-network-status.py`
    (read-only: which link carries traffic).
  - Rewriting it as a bridge would redo ~600 lines of their connection handling for no gain.
- **System usage (`ResourcesState`):** a bridge on our `SystemUsage` (CPU 0–1 to percent, bytes to GB).
  - Their unique parts stay in the bridge and run only while watched: CPU name (read once), session network
    totals, storage and battery history, top apps by memory.
- **Lyrics (`LyricsState`):** a bridge on the island's Lyrics (lrclib with the search fallback; the Settings
  switch), in their `{ t, text }` shape.
  - Word-by-word timing isn't carried, so `wordMarkup` highlights whole lines.
- **Weather (`WeatherState`):** **theirs is imported** (fuller: forecast, hourly, sunrise/sunset), replacing
  the temporary stub.
  - The place comes from a new setting, `Flags.islandWeatherPlace` (a city or "lat,lon"; empty = off, as
    today, since our coordinates were 0,0).
  - The place is sent to Open-Meteo.
- **Calendar (`CalendarState`):** a bridge on the pill's Events, so khal isn't needed: today plus 2 days,
  with "start–end" times.
- **Pomodoro (`PomodoroState`):** a bridge on our `TimerService`.
  - Their unique "skip to the next phase" moved into **our** TimerService (`skip()`).
- **Countdown timer (`TimerState`):** imported. No shared counterpart; it plays a sound when done.
- **Launcher (`LauncherState`):** opens **our** launcher (pibble's, kept).
- **Tests:** `qi-services.sh` covers all of these (each mutation-checked), using fakes for `TimerService` and
  the pill's Events.
- **Phase 2 status:** every overlapping service is bridged or reviewed. The new services each phase needs
  come with that phase.

## Owner's note: compare the launchers (2026-12-19)

- **Theirs:** a glass "Applications" window with category chips (All, Social media, Internet, Development,
  Graphics, Audio, Video, Games, System) over an icon grid. It is part of their Spotlight
  (`ui/topbar/statusarea/spotlight`: `SpotlightCategoryGrid.qml`, `SpotlightSearch.qml`, `ApplicationSearch.js`).
- **Screenshots:** `~/Pictures/notch-references/quickintosh/31-applications.webp` (app grid) and
  `27-spotlight.webp` (Spotlight).
- **Today:** their "open applications" opens ours (pibble's Launchpad).
- **Later:** check theirs out, then add a Settings toggle to switch between the two launchers.
