# YEMI-Shell — Project Blueprint

A Quickshell (QML) desktop shell for **Hyprland** and **Niri**, shipped inside a full dotfiles repo.
~42k lines under `quickshell/`, ~711 tracked files, 394 commits. License GPL-3.0.

> Coverage note: `shell.qml`, `singletons/`, `config/`, `compositor/`, `PillOverlay.qml`, the startup/wallpaper/color scripts and the headers/structure of every service, pill singleton, surface and lib file were read. The very large UI files (Pill.qml 1980 lines, Calendar, LinkWifi, Recorder, AltSwitcher, MusicPanel, Keybinds) were read for structure and contracts, not line by line.

---

## 1. Repo layout

```
/ (dotfiles root, mirrors ~/.config)
├── quickshell/        THE SHELL (everything below §2–§8)
├── hypr/              Hyprland config in Lua (hyprland.lua + modules/*.lua), hypridle.conf, scripts/
├── niri/              Niri KDL config split into config.d/10..90-*.kdl
├── systemd/user/      skwd-walld, cliphist-wipe, pipewire/wireplumber/hypridle wants
├── qylock/theme       lockscreen theme pointer (pixel-rainyroom)
├── kitty/ ghostty/ fastfetch/ btop/ cava/ gtk-3.0/ gtk-4.0/ fontconfig/ fish/   themed dotfiles
├── install.sh         Arch-only installer (pacman + yay + pip + npm, 12 steps, --dry-run/--no-services)
├── README.md  LICENSE  screenshots/
```

Terminal/GTK/fastfetch theme files are **generated outputs** of the color pipeline (§6), not hand-edited.

## 2. Process model

One `quickshell -p ~/.config/quickshell/shell.qml` process, launched by:

- Hyprland: `hypr/modules/autostart.lua` → `scripts/start-shell.sh`
- Niri: `niri/config.d/50-startup.kdl` → `spawn-at-startup quickshell -p …`

`start-shell.sh` is the guarded launcher: restarts a stale `skwd-walld` (older than the compositor), waits for the Wayland socket, waits up to ~90 s for the skwd helm socket (`$XDG_RUNTIME_DIR/skwd-wall-v2/wall.sock`), then `setsid` launches with one retry and `--no-duplicate`-style pgrep guard. `reload-shell.sh` kills and relaunches for development.

External daemons it leans on: **skwd-walld / skwd-helm / skwd-wall-still / skwd-wall-vk** (wallpaper engine, the only paint path), PipeWire/WirePlumber, NetworkManager, BlueZ, UPower, `cliphist`, `cava`, `gpu-screen-recorder`, `hypridle`, `ddcutil`, `nvibrant`, `brightnessctl`.

Env pragmas in `shell.qml`: `QS_NO_RELOAD_POPUP=1`, `QSG_RENDER_LOOP=threaded`.

## 3. Runtime architecture

```
shell.qml (ShellRoot)
│  eager singletons: Audio, Brightness, ConflictKiller, FirstRunExperience, Walls
│  IpcHandlers: wallpaper, music, colors, altSwitcher, settings*, pill, audio, brightness, mpris
│
├─ Loader  modules/bar/BarWrapper.qml     per-screen PanelWindow (top, bar.height=60) → Bar.qml
├─ Variants<screens> modules/pill/PillOverlay.qml
│     ├─ PanelWindow "reserve"  (Layer.Top, zero mask, claims top strip)
│     └─ PanelWindow "overlay"  (Layer.Overlay, full-screen, dynamic input mask)
│           └─ Pill.qml  (the morphing pill + all surfaces)
├─ Variants<screens> modules/background/Backdrop.qml   (Niri only; Layer.Background)
├─ Loader  modules/music/MusicPanel.qml   (detached, draggable, slides from top)
└─ Loader  modules/altswitcher/AltSwitcher.qml   (Alt+Tab overview; niri + hyprland)
```

\* The `settings` IPC target tries to load `modules/settings/SettingsWindow.qml`, which does **not exist** in the repo (dead handler; real settings live in the pill).

### Compositor abstraction (`compositor/`)
`Compositor.qml` (singleton) detects via `XDG_CURRENT_DESKTOP`/`DESKTOP_SESSION`, exposes `isNiri`, `isHyprland`, `qmlShadows` (= Niri only), and a normalised API: `toplevels`, `workspaces`, `monitors`, `activeToplevel`, `focusedWorkspace`, `focusedMonitor`, `activeWsId`, `dispatch()`, `monitorFor()`, `getOccupiedWorkspaces()`, `rawEvent` signal. Backends are Loader-gated so only the active one is instantiated.
- `Hyprland.qml` — wraps `Quickshell.Hyprland`; translates dispatch strings to `hl.dsp.*` Lua calls when `Hyprland.usingLua`.
- `Niri.qml` (379 lines) — polls `niri msg --json workspaces|windows|outputs` (~500 ms) and rebuilds normalised objects.

Compositor-specific behaviour is the main source of branching: Hyprland gets compositor blur via layerrules + "aurora" glass + Look surface; Niri gets QML shadows, the QML Backdrop, `ScreenTime` polling and its own KDL editors.

## 4. State & theming layer

| Singleton | Role |
|---|---|
| `singletons/Flags.qml` | **Single persisted settings store**: `~/.local/state/quickshell/flags.json` via `FileView` + `JsonAdapter` (watched, auto-written). ~70 keys: palette/mood, scale, reduceMotion, clock, pill opacity, idle timeouts, recorder opts, alt-switcher opts, audio safeguard, bar visibility, backdrop/wallpaper effects, cava style. Also `debug` from `QS_DEBUG`. |
| `singletons/Dyn.qml` | Watches `~/.cache/yemi-shell/colors.json` (v2 contract: `dark{24 M3 tokens}`, `light{24}`); `active` follows `Flags.systemMood`; hard-coded warm fallback palette; `revision` counter forces rebinding. |
| `config/Appearance.qml` (+`AppearanceConfig`, `moods/Dark|LightMood`, `functions/ColorUtils`) | Theme adapter: resolves dynamic vs static, dark vs light, "aurora" glass (Hyprland only), emits `yemi*` tokens, `pillAlpha`, `m3`, iNiR-compat `colors`/`fontSize` maps. |
| `singletons/Theme.qml` | Public facade (`cream`, `onGlow`, `verm*`, `cardTop/Bot`, `pillSurface`, flame hex strings, alphas, fonts Inter / Zen Kaku Gothic New). All UI reads this. |
| `singletons/PillState.qml` | `openMon`/`openSurface`/`peekMon`; `toggleSurface(mon, name)`, `close()`, `peek()`. The one switch that drives which pill morphs where. |
| `singletons/WallpaperState.qml` | Reads `~/.local/state/quickshell-wallpaper` (current wallpaper path). Read-only. |
| `singletons/Metrics.qml` | `restHBase = 38` (single source for pill rest height). |
| `config/Config.qml` + `BarConfig.qml` | Static bar geometry (height 60, island radii), notification/popup/dashboard constants. |
| `pill/Singletons/Motion.qml` | Durations/easings (`fast 140`, `morph 420`, `shapeshift 820`, `heat 1100`), scaled 0.4× when `reduceMotion`. |

Scale: every surface multiplies by `s = screen.height/1080 × Flags.uiScale`.

## 5. UI modules

### 5.1 Pill (`modules/pill/`, ~56 files — the core)
One `Pill` per screen, a single morphing shape. `Pill.qml` holds:
- `surface` string → per-surface open flags (`mixerOpen`, `launcherOpen`, …, 26 surfaces).
- `surfaces` map: `{ size: () => Size, ame: item }` — **the one registry** for target geometry; `mode` is derived (surface → quickChoose → quickCount → osd → toast → hover → rest).
- Loader-gated heavy surfaces that stay alive through a `closingGraceSurface` fade.
- Navigation helpers invoked from keyboard (`mixerStep`, `settingsMove/Adjust/Activate`, `keybindsMove`, `wallpaperMove`, `surfaceBack`…).
- `Ame.qml` — the glowing "shapeshifter" bead animation (scripted travel between forms).
- `PillOverlay.qml` — fullscreen detection (Niri: poll `niri msg -j windows` @500 ms; Hyprland: `hyprctl activeworkspace -j` @2 s + raw events), slides/fades pill away, closes any surface, and switches input mask: hidden / full (modal) / pill-only.

Surface catalogue (IPC `qs ipc call pill <name> [monitor]`):

| Group | Surfaces (file) |
|---|---|
| Core | launcher (`Launcher`), clipboard (`Clipboard`), calendar+weather+events (`Calendar`), media (`Media`), mixer (`Mixer`), power (`Power`), wallpaper strip (`Wallpaper`), recorder (`Recorder`), sysmon (`SysmonSurface`), battery (`BatterySurface`), keybinds editor (`Keybinds`) |
| Connectivity | link/Wi-Fi (`Link`, `LinkWifi`, `WifiGlyph`), bluetooth (`LinkBt`) |
| Settings index (`Settings`) | appearance, panels (→ alttab, masteraudio), barpills, display (`Display`/`DisplayPicker`), input, background, look (Hyprland only), idlelock, fontpicker, updates; helpers `SettingsRow/Seg/Header/Surface` |
| Transient | `Osd` (volume/brightness/record), `Toast` (notifications), quickChoose/quickCount (SUPER+D recording flow) |
| Hover cluster | `BarPills`, `Workspaces`, `Tray`, `MinimizedTray`, `Tooltip`, `Marquee`, `HFader/VFader`, `Filament`, `HeatHold` (hold-to-confirm), `GlyphIcon`, `KanjiSkip`, `SearchField`, `WheelScroller`, `WelcomeDialog`, `ConflictKillDialog` |

`modules/pill/lib/` — pure JS helpers: `binds.js` (parse/edit Hyprland Lua binds), `binds-niri.js` (KDL binds), `setDeco.js` / `setInput.js` / `setInputNiri.js` (edit Lua/KDL config in place), `monitors.js`, `fuzzy.js`, `keychord.js`.

Pill singletons (`modules/pill/Singletons/`): `Notifs` (notification server + popup queue), `Cliphist`, `Walls` (wallpaper list/thumbs + startup restore, force-instantiated at boot), `Devices` (nvibrant + ddcutil), `Battery` (UPower), `ScreenRec` (gpu-screen-recorder), `Sysmon` (CPU/GPU/mem/net/disk, polls only while open), `Weather` (Open-Meteo), `Events` (calendar JSON), `Workspacerules`, `Motion`; plus re-exports of Theme/Flags/Dyn.

### 5.2 Bar (`modules/bar/`)
`BarWrapper` → per-screen `PanelWindow`; `Bar.qml` is a floating 3-zone strip (left: workspaces + app icons; centre spacer for the pill; right: Network+Bluetooth pill, Brightness+Volume pill, Battery, status/tray). Components in `bar/components/*` are glyphs only; clicking one opens the matching pill surface via `PillState.toggleSurface` (network → link/wifi, bluetooth, brightness → mixer, volume → masteraudio, battery). The old per-icon popup windows were removed in C1. Side pills toggleable via `Flags.barLeftVisible/RightVisible`.

### 5.3 Others
- **Backdrop** (`modules/background/Backdrop.qml`): Niri-only Layer.Background window; image (via `WallpaperCrossfader`) with dim/vignette/blur. Animated picks are owned by skwd; QML hides itself for them.
- **AltSwitcher** (1379 lines): Alt+Tab overview, MRU ordering, grid/list/compact layouts, driven by `qs ipc call altSwitcher next|previous|releaseCommit`; keyboard not grabbed.
- **MusicPanel**: draggable MPRIS panel with GIF selector (`assets/gifs`), position persisted in `quickshell/state/music-pos`.
- **OSD** (`modules/osd/`): `VolumeOSD`, `BrightnessOSD`, `Wrapper` — **not instantiated by shell.qml** (superseded by pill `Osd.qml`).
- **common**: `Glass.qml` (aurora tint overlay; blur is the compositor's), `widgets/` (`WaveVisualizer`, `CavaVisualizer`, `MediaVisualizer`, `CavaProcess`, `WallpaperCrossfader`), `components/effects/Material3Anim`.

## 6. Services (`services/`, qmldir-registered singletons)

Wired in: `Audio` (PipeWire sink/source, per-app nodes, safeguard cap/ramp/jump-guard, BT auto-switch, wpctl fallback), `Brightness` (sysfs/brightnessctl + DDC), `Network` (native `Quickshell.Networking`), `Bluetooth` (bluetoothctl poll), `Players` (MPRIS), `PowerProfiles`, `VolumeMonitor` (wpctl poll), `SystemUsage`, `CavaService` (one shared cava process, subscribe/unsubscribe), `ConflictKiller` (duplicate Hyprland binds; shared-surface claims; IPC), `FirstRunExperience`, `Logger`.

Defined but with **no consumer found** by grep (candidates for dead code or future wiring): `ScreenTime`, `TimerService`, `MemoryPressureService`, `Hyprsunset`, `IdleInhibitor`, `Privacy`, `Screenshot`, `SystemInfo`, `Updates` (service; the Updates *surface* uses its own script), `VolumeMonitor` partially. `WallpaperListener` reads `Config.options.*`, which `config/Config.qml` doesn't define — it would fail if imported.

## 7. Scripts & data pipelines (`quickshell/scripts/`)

**Wallpaper → colors (the central pipeline):**
```
pill Wallpaper / `qs ipc call wallpaper random` / Walls.apply
  → set-wallpaper.sh <compositor> init|set|restore [path]
       state: ~/.local/state/quickshell-wallpaper, shuffle bag, flock
       paint: skwd-helm apply  (only paint engine; awww retired; notify-send on failure)
       renderer-liveness guard, ~90 s helm wait
  → after-wall.sh <mood> <path>
       paletteMode=static → skip
       dominance-engine.py (+ dominance-extract.py via ImageMagick) → v2 colors.json (dark+light)
       writes ~/.cache/yemi-shell/colors.json
       theme-targets.py (the registry) → kitty, ghostty, fastfetch, hypr-colors.lua
       qs ipc call wallpaper reload ; qs ipc call colors reload   → Dyn re-reads → whole UI recolors
```
Dominance engine rule: 8 dominant colors → fixed role map (1 surface, 2 primary, 3 secondary, 4 tertiary, 8 error), hue/sat held constant, only lightness shifted to hit WCAG 4.5 (text) / 3.0 (accent).

Others: `start-shell.sh`, `skwd-wall-sync.sh`, `logout.sh`, `check-update.sh` (Updates surface), `apply-system-theme.sh`, `reset-app-usage.sh` + `quickshell-reset-app-usage.service`, `cava/{generate_config.sh, resolve_audio_source.py, extract_cover_colors.py}`.
`config.d/50-startup.kdl` in `quickshell/` is intentionally dead (documented).

## 8. Persistence map

| Path | Owner |
|---|---|
| `~/.local/state/quickshell/flags.json` | `Flags` |
| `~/.local/state/quickshell-wallpaper` (+`-bag`) | set-wallpaper.sh / `WallpaperState` / `Walls` |
| `~/.local/state/quickshell/firstrun.json` | `FirstRunExperience` |
| `~/.local/state/yemi-shell/{events.json, nvibrant-value}` | `Events`, `Devices` |
| `~/.cache/yemi-shell/{colors,terminal}.json, hypr-colors.lua` | color pipeline / `Dyn` |
| `~/.cache/wallpaper-thumbs/`, `~/.cache/quickshell/screenTime` | thumbnails, ScreenTime |
| `quickshell/state/{gif-index,music-pos}`, `~/.local/state/yemi-shell/launcher-usage.json` | MusicPanel state, launcher usage (not in git) |
| `hypr/modules/*.lua`, `hypridle.conf`, `niri/config.d/*.kdl` | **edited at runtime** by Keybinds / Look / Input / IdleLock / Display surfaces |

## 9. IPC surface (`qs ipc call <target> <fn>`)

`pill.*` (launcher, mixer, calendar, clipboard, power, settings, keybinds, wallpaper, link, bluetooth, battery, media, sysmon/system, panels, alttab, masteraudio, recorder/screenrec/record, quickRecord, peek, hide), `wallpaper.{random,toggle,reload}`, `music.toggle`, `colors.reload`, `altSwitcher.{toggle,open,close,next,previous,releaseCommit}`, `audio.{volumeUp,volumeDown,mute,micMute}`, `brightness.{increment,decrement}`, `mpris.{playPause,next,previous}`, `settings.toggle` (broken), plus `ConflictKiller` / `FirstRunExperience` handlers. Compositor binds (Hyprland `binds.lua`, Niri `70-binds.kdl`) call these.

## 10. Design principles visible in the code

1. **One writer, many readers** — scripts write files; `FileView`-watched singletons read them.
2. **Surfaces are data** — add a pill surface = one entry in `Pill.surfaces` + one child/Loader.
3. **Compositor gating by Loader**, never by runtime null checks on foreign APIs.
4. **Lazy cost** — heavy surfaces Loader-gated; Sysmon/Cava poll only while consumed.
5. **Fail open** — fullscreen detection, color fallback, and wallpaper errors prefer visible degradation over stuck state.
6. **Config as code** — the shell edits the compositor's own Lua/KDL files rather than keeping a shadow config.

## 11. Observations worth acting on

- Dead/unwired: `settings` IPC → missing `SettingsWindow.qml`; `modules/osd/*`; ~9 unconsumed services; `WallpaperListener` depends on a nonexistent `Config.options`; `quickshell/config.d/50-startup.kdl`; `hypr/scripts/retired/`.
- `README.md` mentions `./setup install`, but no `setup` file is tracked (only `install.sh`).
- `shell.qml` still carries legacy wallpaper-list/thumb `Process` blocks (`wallpaperListProc`, `thumbGenProc`, `hashAllProc`, `applyWallProc`) largely duplicated by `Walls.qml`.
- Fixed-paths: `set-wallpaper.sh` hardcodes `$HOME/.config/quickshell` and `~/Pictures/Wallpapers` despite `RICE_HOME`/`wallpapersDirectory` flags.
- `Hyprland.qml` Lua-dispatch translation covers only workspace/focuswindow/movetoworkspace/quit.
- `install.sh` is Arch-only (pacman/yay).
