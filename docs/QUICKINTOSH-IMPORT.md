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

### Phase 3: the island (started 2026-12-19)

- **Two islands in Quickintosh:**
  - **Rosa's island**, their default: 218 files, ~66,000 lines, about 49 services of its own, and the Rust
    program `islandd`.
  - **Their own notch** (`ui/topbar/notch`): 28 files, ~2,600 lines, running on the phase 2 services.
- **Owner's decision:** both, **their notch first**. Rosa's island follows later as its own step, with
  `islandd` compiled and its services bridged.
- **Their notch is in** (`qi/ui/topbar/notch`: pill, live activities, dashboard), plus what it needs: NotchState,
  alarm, stopwatch, notes, tasks, focus, their notification service, camera and mic, and a few rosa services
  their notification service reads.
  - **Hosted by `qi/yemi/NotchHost.qml`** (YEMI-written), one top strip per screen, until their menu bar
    comes in phase 6. It follows their TopBar notch block (26 px at rest, peek, expanded, dashboard) with
    their motion curves.
    - The dashboard is up to **1400 px** wide (theirs: 1200), because the media card is wider than their
      media module.
    - It keeps 32 px clear at the top, and clicking outside closes it.
  - **`qi/yemi/NotchBridge.qml`:**
    - Notifications: our one server (`Notifs`, which gained a `received` signal) forwards each kept
      notification to their NotifService and the notch. There is never a second notification server.
    - Keys and IPC: `IslandState` toggle, open and close drive the notch, and so does the media card's
      collapse button.
  - **Media card:** the owner's card (`modules/island/components/tabs/MediaTab.qml`) takes their dashboard's
    media slot.
  - **Settings tab:** added to their tab bar: the island settings page (Bar style, so the way back to the
    pill; glass, lyrics, dock). It stays until their Settings app arrives in phase 4.
  - **Island style:** `modules/island/IslandRoot.qml` now loads the notch instead of the old floating island.
    The launcher, wallpaper picker and dock are unchanged.
  - **Icons:** the MacTahoe icon theme isn't shipped or installed.
    - Game mode's glyph is a bundled Lucide gamepad (`qi/assets/icons/yemi/gamepad.svg`).
    - The file-type icon fallback returns nothing.
- **Import tool fixes:**
  - The dependency finder asks only for the types a file uses from a folder (it had copied 411 files, Apple
    fonts included, before this fix).
  - Folders built at run time are listed for a person to choose, not copied.
  - The import tool refuses Apple fonts and MacTahoe icon trees, and `test_qi_safety.py` fails if any
    appears.
- **Tests:** `tests/qml/qi-island.sh` (mutation-checked).
  - The host window itself can't be created off-screen ("no PanelWindow backend"), so it's checked live.
- **Live failure, then fixed (2026-12-20):**
  - The first apply failed. Quickshell only registers `qs.qi.*` modules that the root `shell.qml` imports,
    and the island style is loaded later by a Loader.
  - The island was restored to the old one, then fixed: `shell.qml` registers every `qs.qi.*` module
    (`import ... as QiModuleN`), guarded by `test_qi_safety.py`.
  - `qi-island.sh` now loads the way the live shell does.
  - **Rule for later phases:** every new `qs.qi.*` folder must be added to that block in `shell.qml`. The
    test says which one is missing.

### Phase 4: the Settings app (started 2026-12-20)

- **Owner's choice:** "shell pages first". Their app has 51 pages; many change the system directly.
- **How it runs:** as its own Quickshell instance, `quickshell/qi-settings.qml`, so a failing page never touches
  the running shell. Their `settings.qml` is `qi/settingsapp/SettingsWindow.qml` here. It quits five seconds
  after its window closes.
  - Open it: `qs ipc call settings open [page]`, the "Settings" button in the island's Settings tab, or
    `scripts/open-settings.sh [page]`.
  - `qi-settings.qml` registers the same `qs.qi.*` modules as `shell.qml`; `test_qi_safety.py` checks both.
- **Pages shown (9):** Appearance, Notifications, Sound (and Advanced Sound), Focus, Wi-Fi, Bluetooth,
  Weather, About. The list is `SETTINGS_PAGES` in `qi/tools/qi-yemi.py`.
- **Pages waiting for their phase,** because what they configure isn't running yet:
  - Desktop & Dock (phase 7), Control Center (phase 6), Widgets (phase 5), Dynamic Island (rosa's island).
  - Lock Screen and Automatic Locking: qylock is kept, so these may never come.
  - Wallpaper: your own picker stays; theirs would be a second one.
  - Battery: it sets power profiles and pulls in rosa's shelf backend. To review.
- **System pages hidden until reviewed one by one:** network, VPN, keyboard, mouse, trackpad, shortcuts,
  printers, users, passwords, sharing, updates, storage, login items, default apps, file servers,
  privacy/Flatpak permissions, windows & effects, Intelligence, Game Mode, General.
- **Their backend** (`settingsapp/backend.py`) answers only four read-only queries (`system`, `apps`, `audio`,
  `audio-advanced`) and five audio actions. Everything else is refused before it runs.
  - Upstream it refuses changes unless Quickintosh is the active desktop; YEMI-Shell replaces that check
    with the allow-list.
  - Its other modules (compositor rules, cursor, glass, printing, cloud) are kept, but nothing reaches them.
  - `test_qi_safety.py` checks the allow-list and that both functions refuse first.
- **Not imported:**
  - Their `WindowManager` installs their window manager into live Hyprland when it loads. YEMI-Shell has a
    bridge that only says windows are tiled.
  - Their `WindowControls` (minimize and zoom through that window manager). Ours keeps the traffic lights:
    red closes, yellow and green are inactive.
  - Their `SettingsRuntime`, which applies input overrides and auto-lock in the main shell.
  - The audio-sharing page, which routes the microphone.
- **Pictures:**
  - Their sidebar tiles are copies of Apple's System Settings icons.
  - Their connection, Wi-Fi and mixer glyphs look like SF Symbols renders.
  - Both are replaced by Lucide glyphs (ISC), drawn by `qi/tools/settings-icons.mjs`, which needs a
    `lucide-react` checkout.
- **Tests:**
  - `tests/qml/qi-settings.sh` opens the window off-screen, visits every page over IPC, checks the backend
    refuses a Hyprland change, and fails on any missing type, file or picture.
  - Mutation-checked: an extra page, a broken icon path, and a missing module registration all fail it.
  - The backend allow-list check is static only: running a mutated backend would send a real Hyprland
    change.

### Rosa's island (started 2026-12-20)

- **Owner's choices:**
  - The two islands **switch**, one at a time: `Flags.islandKind` `"notch"` (default) or `"rosa"`.
    Switch from the island's Settings tab (Notch / Rosa), the Settings window's Dynamic Island page,
    or `qs ipc call islandKind set rosa|notch`.
  - **islandd built**: `qi/tools/build-islandd.sh` compiles rosa's `src/islandd` (pinned 1944500) with
    Quickintosh's two patches, default features (no Jarvis), into `~/.local/share/yemi-shell/bin/islandd`.
    Only its `watch`, `sys` and `net` modes are called; they read D-Bus, `/proc` and a runtime folder.
  - **Extras in:** the voice-call view, the public IP / VPN check (asks ifconfig.co), the market and
    sales tickers. **Out:** Jarvis (always-listening voice assistant), stubbed as always off.
  - The voice-call view needs a hook installed into Discord (`rosa/install-clients.py`). It is
    imported but **not run**: that is the owner's step.
- **What came in:** `qi/RosaIntegration.qml`, `qi/rosa/` (overlays, cards, design, panels, services,
  helpers) and `qi/island-shelf/` (Quickintosh's shelf for the island). About 320 files.
  - The shelf's unused `icons/ai/` (19 MB) was left out.
- **Keys and IPC** in rosa mode: `qi/yemi/RosaBridge.qml` maps the island tabs to rosa's dashboard pages (media 3, stats 2, clipboard 7, notifications 4, overview 0), calendar to rosa's calendar panel and settings to the Settings window; the same key closes it. The notch bridge ignores keys in rosa mode.
- **Host:** `qi/yemi/RosaHost.qml` runs their integration and keeps the island's reserved 32 px strip
  per screen (rosa's own window floats over apps). `NotchBridge` runs in both modes; it feeds the
  notification service rosa reads.
- **Bridges:** `BrightnessController` reads and sets `services/Brightness`. Most rosa services were
  already rewired by Quickintosh onto its own services, which phase 2 bridged to ours (media, Do Not
  Disturb, privacy, timers).
  - **Still their own (to bridge):** rosa's Network (nmcli + islandd), Weather (wttr.in, ignores
    `islandWeatherPlace`), Cava (a second cava process while the island shows music).
- **Fonts:** rosa's dashboard loaded Apple's SF fonts by file; it uses Inter now.
- **Safety review** (`test_qi_safety.py`): every new file with a system-changing command is listed with
  why it is safe. One was removed: the shelf ran `ensure_ring_shortcut.py` on every Hyprland reload,
  which adds a SUPER+ALT+R bind to the live session on its own; a test keeps it out.
- **Tools:** `qi/tools/qi-register.py` rewrites the `qs.qi` registration block in both root files.
- **Tests:** `tests/qml/qi-rosa.sh` compiles every rosa and shelf file on its own (off-screen only
  "No PanelWindow backend" is allowed) and checks the brightness bridge and Jarvis. Mutation-checked.

### The Quickintosh desktop style: everything (2026-12-20)

- **Owner's request:** "complete it, add everything", "just as Quickintosh's". So their whole desktop is
  a third bar style, **`Flags.barStyle = "quickintosh"`**, beside Pill and Island:
  `qs ipc call barStyle set quickintosh|island|pill`, the island's Settings tab ("Mac"), or the Settings
  window's Dynamic Island page ("Desktop style").
- **`qi/yemi/QuickintoshRoot.qml`** is their `shell.qml`, built by `qi/tools/qi-root.py` with only these
  changes (each marked YEMI-Shell):
  - no NotificationServer: the shell's one server feeds theirs through `NotchBridge`;
  - locking runs the owner's lock (`hypr/scripts/lock.sh`, qylock), never at start-up;
  - off: `SettingsRuntime` (applies Hyprland input settings, its own auto-lock), `WallpaperTheming`
    (pushes colours into Hyprland and GTK), the audio-share router (reroutes the microphone);
  - rosa's island or the notch follows `Flags.islandKind`.
- **Everything else is theirs:** menu bar with the notch, Apple menu, control centre, notification centre,
  Spotlight, Launchpad (`LauncherState` opens the shell's launcher only in the island style), AI window,
  desktop with icons and widgets, widget gallery, dock, OSDs, window switcher, Mission Control, Stage
  Manager, hot corners, Quick Look, emoji picker, capture, selection actions, the shelf.
  - Their installer is not imported (it installs packages as root); its menu item opens Settings > About.
- **Settings window:** in the Quickintosh style all their pages show and their backend allows every change,
  exactly like upstream when Quickintosh is the active desktop (`yemi_full()` reads `flags.json`). In the
  pill and island styles the earlier 10 pages and sound changes only.
  - Their keybinds go to `~/.config/quickintosh/core/shortcuts.tsv` and need their Hyprland bridge, which
    YEMI-Shell's Hyprland does not load, so saving reports the shortcut service as unavailable.
- **Pictures:** much of their `assets/icons` is Apple artwork (the Apple logo, System Settings tiles, SF
  Symbols renders, Finder, App Store, Mac and AirPods pictures, Launchpad, Apple Intelligence-style logo).
  None is imported. `qi/tools/qi-icons.mjs` draws a Lucide stand-in at every path they ship
  (`qi/assets/icons/yemi-generated.txt`); the import tool blocks those paths; `test_qi_safety.py` fails on
  any icon that is neither drawn by us nor in a reviewed open set (Feather, Material, plain media glyphs).
  Their wallpapers and cursor theme are not imported either.
- **Tests:** `tests/qml/qi-all.sh` compiles every QML file in `qi/` (615) on its own; `qi-settings.sh`
  checks the backend both ways; `test_qi_safety.py` reviews every new system-changing command.
