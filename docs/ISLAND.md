# Dynamic island: the owner's list of changes

Started 2026-12-17. This is the to-do list for the island bar style (`barStyle = "island"`, code in
`quickshell/modules/island/`). **Nothing here is built yet.** The owner is still giving the list; build only once
it is complete and agreed.

How to read it: each item says what the owner asked, how I read it, and any open question. Open questions are
answered by the owner before that item is built.

## Order of work

1. **First major step: item 1, the island's own bar strip** (it sits over the apps today with no reserved space).
2. Then the rest of the list, one item at a time.

## Rule for the whole island: the pill is the pill

The island must not use anything from the pill: no pill screens, no pill settings, no pill launcher. The pill stays
exactly as it is, where it is. The island is its own thing.

What that changes from today:
- Today, in island mode, the pill's windows keep running hidden and the island opens them (the gear opens the
  pill's Settings; the launcher, clipboard and other keybinds still open pill screens).
- After this change, island mode runs **no pill windows at all**. Anything the island needs (its settings, and
  anything else on the list) is built inside the island.

## 1. The island gets its own bar strip

- **Asked:** the island overlaps the top of the windows under it, like an overlay. Apps cannot use their own
  header (title bar, tabs) under it. Make the island its own bar section that windows do not go under.
- **Seen by the owner (2026-12-17):** the island sits on top of the window layer, over the apps, so there is no
  space for a bar section at all. Confirmed: this item stays.
- **How I read it:** the island reserves a strip at the top of the screen, the same way the pill bar does today,
  so tiled windows start below it. The strip is as tall as the small island plus its gap (about 44 px at UI scale
  1).
- **Decided by the owner (2026-12-17): option A.** The strip fits the **small** island only (about 44 px at UI
  scale 1); windows start below it, so their title bars and tabs are free. When the island opens (hover, a
  notification), the big panel grows **over** the top of the app for that moment and shrinks back when you leave,
  like macOS. Windows never get resized by the island opening (option B, a strip as tall as the open island
  (~290 px), was turned down: it wastes the screen).

- **Status: done 2026-12-17** (`IslandWindow.exclusiveZone`, `lib/style.js` `islandReserve`, tested). Live on
  Hyprland, eDP-1: 44 px reserved at the top, windows start at y=52 (strip + the normal 8 px gap), browser tabs
  fully visible under the island.

## 2. The island has its own settings

- **Asked:** the island should have its own settings, not the pill's.
- **How I read it:** a Settings screen inside the island (for example a tab or the gear button opening an
  island settings page), with the island's own options. It must include **Bar style** (Pill / Island), so the
  island can switch back to the pill without the pill's Settings.
- **Building now (first part):** an island **Settings** tab (gear button and `settings toggle`) with **Bar style**
  (Pill / Island) and **Glass** (on / off, saved as `islandGlass` in `flags.json`). The pill's settings sections come
  later, once the question below is answered.
- **Open question:** you said to "use our already existing sections of our own settings from the pills" inside
  the island. I read that as: **the same settings options the pill has today** (Appearance, Look, Keybinds,
  Idle/Lock, Backups, Updates...), **shown in the island's own design**, without opening the pill. Is that right,
  and which of those sections do you want in the island?

- **Changed by the owner (2026-12-17): settings move out into their own window, for both styles.**
  - Neither the island nor the pill shows settings inside itself any more. Instead, each style gets its **own
    dedicated settings window**, opened from the settings button/tab or a keybind (the same Settings key in both
    styles, each opening its own window).
  - **Island settings window:** designed on the **macOS philosophy** (System Settings), plus features the owner
    picks from designs seen on Reddit. The owner will give a **reference** and the list of settings; the design is
    then customised to the owner's choices.
  - **Pill settings window:** also its own window (the owner's settings card remake, `docs/FEATURES.md` section 5).
  - **Not started.** Waiting for the owner's reference and settings list. The current island Settings tab (Bar style,
    Glass) stays until the window replaces it; the open question above is replaced by this.

## 3. Strict mode: island on means pill off

- **Asked:** even in island mode, the keybinds still open and toggle the pill. The two designs are different, so
  when the island is switched on, the pill design must be turned off completely. Nothing of the pill works.
- **How I read it:** `barStyle = "island"` loads only the island. No pill bar, no pill windows, no pill screens,
  no pill toasts or popups. Switching back to Pill loads the pill and unloads the island the same way. This
  replaces today's "surfaces-only" pill in island mode.

- **Building now (2026-12-17), my calls:** in island style `shell.qml` loads no pill windows at all (no
  `PillOverlay`, no bar); the pill's "surfaces-only" mode is removed again, so the pill's code is back to exactly
  what it was. The music panel (`Super+M`) and Alt+Tab are not part of the pill and keep working.

- **Status: done 2026-12-17**, seen live: in island style only the island, the music panel and the wallpaper run
  (no pill layer); no pill flash at start-up either (test `tests/qml/bar-style-startup.sh`).

## 4. All keybinds work for the island

- **Asked:** every keybind works for the dynamic island when it is on.
- **How I read it:** the same keys you press today (launcher, clipboard, calendar, settings, media, power,
  wallpaper, mixer, recorder, notifications...) open the island's own version of that thing when the island is on,
  and the pill's when the pill is on. The compositor binds stay the same; the shell decides which design answers.
- **Open question:** some pill screens have no island version yet (for example launcher, power menu, wallpaper
  picker, mixer, recorder, keybinds editor). For each one: build an island version, or leave that key doing
  nothing in island mode until it is built? I will list them all with what exists today before anything is
  built.

- **Building now, my calls** (every pill screen request goes through one place, `Ipc.qml` `toggleSurface`):

  | Key or command | Pill style | Island style |
  |---|---|---|
  | `Super+C`, `pill clipboard` | pill clipboard | island **Clipboard** tab |
  | `pill calendar` | pill calendar | island **Calendar** tab |
  | `pill media` | pill media | island **Media** tab |
  | `pill sysmon` / `system` | pill system monitor | island **Stats** tab |
  | `settings toggle`, `pill settings` | pill Settings | island **Settings** tab (item 2) |
  | `pill link`, `bluetooth`, `battery` | pill screens | island **Overview** tab (Wi-Fi, Bluetooth, battery) |
  | `Super+Space` launcher, `Super+W` wallpaper | pill screens | **nothing yet** (item 5 builds them) |
  | power, mixer, recorder, keybinds, backups, updates, panels... | pill screens | **nothing yet** |
  | quick record (`pill quickRecord`) | pill chooser | stops or cancels a recording already running; opens nothing |

  The island opens on the tab; pressing the same key again closes it.

- **Status: done 2026-12-17**, seen live: the clipboard key opens the island on its Clipboard tab, a second press
  closes it; the launcher key does nothing until item 5.

## 5. Launcher and wallpaper picker from the owner's reference repo

**Since 2026-12-28 the launcher looks different and is the Mac style's too: `docs/LAUNCHER.md`.** What follows is its history, and the
wallpaper picker as it still is.

- **Asked:** the pill has things that make the desktop complete that the island does not: a launcher, a wallpaper
  section and a settings card. The island's launcher will be **different** from the pill's. The owner has another
  repo to use as the reference, and takes **exactly two things** from it: the **launcher** and the **wallpaper
  section**.
- **Reference:** pibble, `~/Rice Repo Im Not In Use Of/pibble/` (github.com/kianblakley/pibble, commit `378f540`).
  Same approach as latto: copy only what we need into this repo, change it to use our services, leave the rest.
- **Licence:** GPL-3.0, the same licence as YEMI-Shell, so copying is allowed. We keep pibble's copyright notice
  and a `NOTICE` file naming the source and commit, like `modules/island/NOTICE`.
- **What pibble's launcher is:** one full-screen window with pages you swipe or Tab between: clock, **apps**,
  **wallpapers**, clipboard, plus a power/reboot pull, an in-launcher settings pane and custom pages. Two files hold
  most of it: `launcher/LauncherWindow.qml` (1,481 lines) and `launcher/LauncherState.qml` (1,002 lines).

**What we take (and roughly how big):**

| Part | pibble files | Size |
|---|---|---|
| App drawer | `launcher/AppsPage.qml`, `services/Apps.qml` (app list, launch counts), `services/Icons.qml` | ~460 lines |
| Wallpaper section | `launcher/WallpapersPage.qml`, `WallpaperCarousel.qml`, `WallpaperGrid.qml`, `WallpaperVideoPool.qml`, `services/Wallpapers.qml` | ~1,730 lines |
| The window and state that hold them | the apps and wallpaper parts of `LauncherWindow.qml` and `LauncherState.qml` (search, keyboard and gesture moves, open/close animation) | to be cut down from ~2,480 lines |
| Motion | `services/Anim.qml` | 83 lines |

**What we leave:** the clock page, clipboard page, power/reboot overlay, the launcher's own settings pane, custom
pages, notification and volume flyouts, weather, battery, matugen theming, `pibble` CLI, its settings store.

**How it fits our shell:**

| pibble does | Ours instead |
|---|---|
| Sets the wallpaper with its own command (`awww img ...`) | our one wallpaper setter, `scripts/set-wallpaper.sh set <path>` (skwd), so the theme pipeline runs as today |
| Colours from matugen | the wallpaper theme (`Dyn`), like the island |
| Wallpaper folder `~/Pictures/wallpapers` | ours: `$RICE_WALLPAPERS` or `~/Pictures/Wallpapers` |
| Its own settings file | island settings (item 2) |
| Opened by `pibble toggle` | the island's launcher and wallpaper keybinds (item 4) |
| Live (video) wallpapers need qtmultimedia and ffmpeg | keep only if you use video wallpapers; otherwise drop `WallpaperVideoPool.qml` |

- **Decided by the owner (2026-12-17):**
  1. **Look:** a full-screen window like pibble's, in the spirit of macOS (Launchpad), with our own added features.
     The island stays as it is while the launcher is open.
  2. **Two separate things:** the **launcher** (app drawer) and the **wallpaper picker** are separate screens, each
     opened by **its own keybind**. Not two pages of one window.
  3. **Live (video) wallpapers:** later, a minor item. The first version shows still images only, so
     `WallpaperVideoPool.qml`, qtmultimedia and ffmpeg are left out for now.
- **Settings card:** the island's settings are item 2. (The pill's own settings card is being remade by the owner
  separately; that is pill work, see `docs/FEATURES.md` section 5.)

- **Status: built 2026-12-17** (`modules/island/launcher/`, plan `docs/superpowers/plans/2026-12-17-island-launcher.md`),
  seen live 2026-12-17 (app grid and wallpaper grid on screen, closed cleanly). Super+Space opens the app launcher, Super+W the wallpaper picker, each full
  screen with a search field; arrows move, Enter launches or applies, Escape or a click outside closes; the same key
  again closes, the other key switches. Wallpapers come from the shell's list and are applied through
  `set-wallpaper.sh`. pibble's grid style only for now (the carousel style and video previews come with live
  wallpapers); no gestures yet.

- **Owner's changes after trying it (2026-12-17):** the wallpaper picker uses pibble's **carousel** (the sliding
  strip; pibble's flat "carousel", not the "parallax carousel" or grid), and both full-screen windows **grow out of
  the island** at the top centre on open and shrink back into it on close.
  Seen live 2026-12-17: the carousel shows the wallpapers as a sliding strip; the grow from the island is quick
  (most of it in the first ~100 ms), to be tuned by the owner's eye.
- **Owner's fixes after more use (2026-12-17):** the picker opens on the wallpaper in use (it started at the first
  one); the mouse wheel moves the selection in both windows (only arrow keys worked); and instead of a zoom, the
  **island itself morphs**: its rounded box stretches from the island to the full screen, revealing the launcher or
  picker, and shrinks back into the island on close.
  Seen live 2026-12-17: the picker opened centred on the wallpaper in use, and the box visibly grows from the
  island to the full screen.
- **Video wallpapers (2026-12-17):** the picker now lists your video wallpapers and plays the selected one as a
  preview (pibble's player). To keep memory down, a video opens only when you land on it and every player closes
  with the picker (pibble kept all of them open, ~150 MiB each).

- **Animation and 3D strip (2026-12-17, owner):** the morph felt slow and Hyprland's own bounce+slide layer
  animation wobbled the top of the window. Now: **macOS Launchpad style** (about a quarter second: backdrop darkens
  and blurs in while the content fades in and settles from 6% bigger; closing reverses it quicker), and Hyprland's
  layer animation for this window is a plain fade (`hypr/modules/shell-layers.lua`, namespace
  `quickshell:launcher`). The wallpaper strip is pibble's **parallax carousel** (pictures pan inside their frames as
  the strip moves, the 3D "spatial" feel).
  Applied 2026-12-17 (Hyprland reloaded, no config errors): launcher fades and settles in with no slide; parallax
  strip opens on the wallpaper in use. Timing to be judged by the owner.

- **Wallpaper strip, more polish (2026-12-17, owner):** one click on any wallpaper slides it to the centre and
  applies it (the picker stays open; Enter applies and closes, Escape closes). Scrolling no longer stutters past
  video wallpapers: a video only loads once the strip has rested on it for a quarter second. Each slide step is
  0.3 s (was 0.42 s).

## 6. A dock

- **Asked:** add a dock, so the island style looks more like macOS overall, but with added features.
- **Decided by the owner (2026-12-17):** the **macOS dock philosophy**, including its hover animation: as the
  cursor moves along the dock, the icons swell in a wave around it (macOS "magnification"). A **toggle** turns that
  effect on and off.
- **Belongs to the island style only** (the pill style has no dock).
- **Decided (2026-12-17): both modes, with a toggle.** *Auto-hide* (the owner's default: a clean desktop) slides
  the dock up when the pointer touches the bottom edge and away when it leaves; *Always show* keeps it up and
  windows keep clear of it (reserved space, like the island's strip).
- **Design (agreed 2026-12-17):** bottom centre, a frosted glass shelf in the wallpaper colours. Pinned apps first,
  then open apps that are not pinned after a thin divider, a dot under each open app. Click focuses an open app
  (again cycles its windows) or starts a pinned one; right-click pins or unpins. The wave: the icon under the cursor
  grows most and its neighbours less, smoothly; off with the toggle. Settings `islandDockMode`
  (`autohide`|`always`), `islandDockMagnify`, `islandDockPinned` in `flags.json`; toggles in the island Settings
  tab until the island settings window replaces it. Code in `quickshell/modules/island/dock/`, logic in
  `dock/lib/dock.js` (tested); open windows from the shared `Compositor` service.
- **Status: built 2026-12-17** (`modules/island/dock/`), tested offscreen (logic and the shelf's wave); the dock
  window itself is checked live. Hyprland rules for `quickshell:dock` in `hypr/modules/shell-layers.lua`.
  Seen live 2026-12-17 (always-show checked briefly, then back to auto-hide): frosted shelf at the bottom centre
  with kitty, Brave, VS Code and Claude and their dots; windows keep clear in always-show. Fixed live: icons that
  were looked up before the app list loaded stayed blank.
- **Later:** the owner's other added dock features.

## 7. Glass look

- **Asked (2026-12-17):** give the island a glass look. Keep it simple for now: Hyprland's normal layer blur.
  Later, a real **liquid glass** effect written in C++ (refraction, light edges, like macOS).
- **Built now:** the island's fill is see-through (`Settings.glass`, 55% opacity) and the island uses the
  `quickshell` layer name, so the existing Hyprland blur rule in `hypr/modules/rules.lua` frosts what is behind it,
  the same way it does for the pill. The drop shadow is off with glass (Hyprland would blur it into a halo).
- **Seen live 2026-12-17 (Hyprland):** the wallpaper shows frosted through the island; text stays readable.
- **Later:** the C++ liquid glass. Not started; it needs its own plan (a Quickshell plugin or a Hyprland plugin).
- **Niri:** no layer blur rule there yet, so the island is only see-through on Niri.

## 8. Widgets platform (both styles)

- **Asked (2026-12-17):** a widget platform for **both** bar styles: widgets on the desktop.
- **Design:** the same widgets in both styles. They may be styled per style (the island's after macOS), but the
  owner said they can simply be the same for both sides.
- **Not started.** Comes after the dock; the owner will say which widgets. (Earlier notes in `docs/FEATURES.md`
  section 3, "Widgets", and the music panel becoming a widget, section 4.)

## 9. More items

The owner will add the rest of the list here.

### 9.1 Workspace switch: no more long morph (2026-12-18)

- **Asked:** switching workspace made the island morph long and wide with wasted space; "something simple".
- **Was:** the switch was an alert, so the island sprang from 210 to 340 px wide (spring, 480 ms each way)
  and held for 1.5 s, holding only a grid icon and a number.
- **Now:** the island keeps its size. The clock rolls up and the grid icon and workspace number roll in, a
  160 ms tick; after 0.9 s the clock rolls back (`lib/workspace.js`). Shown in the idle look; while the media
  look is on screen nothing changes. Tested in `island-workspace.test.js` and `island-load.sh`.

### 9.2 Tab row like the references (2026-12-18)

- **Asked:** the expanded island's tab icons (media, notifications, ... settings) exactly like the reference
  shots (`~/Pictures/notch-references/screenshots/17-19`, OpenPixel and PixelPerch).
- **Now:** thin outline icons (Lucide shapes, ISC, credited in `modules/island/NOTICE`) in a centred row, the
  active one bright with a small dot under it, the others dim; no capsule or sliding highlight behind them.
  The separate gear button is gone: Settings is the last icon of the row, as in the references.

### 9.3 Media card, built from picks (2026-12-18)

- **Sheet:** `~/Pictures/notch-references/media-cards.jpg`, the nine media cards from the references, numbered.
- **Owner's picks:** card **7** (Vorssaint "Now Playing") is the base; the progress line is the **wave** of
  cards 5 and 6 (PixelPerch, phone island). Lyrics left out for now; they come later.
- **Now:** big art left; title, artist and live bars; elapsed, wave, remaining; shuffle, previous,
  play/pause, next; a full-width volume row with mute and the player's name. The wave travels while playing
  and settles flat when paused; click or drag it to seek (`lib/wave.js`, `components/WaveBar.qml`).
  Card 7's own header (pin, settings, collapse) is left out: the tab row is the header.
- **Round 2 (owner, same day):** card 7's header is back: grid icon and "Now Playing" on the left; pin,
  settings and collapse stay hidden and slide out from the right while the pointer is over the card (pin keeps
  the island open until it is closed). The open island shrinks to a card on the media page, 440 x 248
  (`lib/mode.js expandedSize`; other pages keep 600 x 276), springing between sizes on a tab switch. The wave
  now follows card 6: longer, softer waves ending in a round dot.
- **Lyrics (round 3):** card 7's volume spot is the lyric spot. At rest the bottom row shows the line being sung
  (a note in intros and instrumental parts); while the pointer is over the card, or when the song has no synced
  lyrics, it shows a Mac-style volume bar: quiet speaker (click mutes), slider, loud speaker (`lib/media.js`).
  Lyrics come from lrclib.net (track details are sent there; see `docs/NOT-DONE.md`).
- **Round 4:** card 7's speech-bubble button right of the volume bar turns lyrics on/off (`Flags.islandLyrics`,
  saved; off stops the fetching). The queue button is left out by the owner's choice: Spotify reports no track
  list over MPRIS and Quickshell has no queue API, so there is no real queue to show.
- **Round 5:** the lyrics button now switches the card to a **lyric card** and back: album cover left, the song's
  lyrics right, the line being sung bright and held in the middle, the rest dim, scrolling with the song; the
  header reads "Lyrics" and the bottom row keeps the volume bar. Lyrics on/off moved to the Settings tab (Look
  card, "Lyrics").

## Things to decide that follow from the rule

- **Keybinds that open pill screens:** now item 4.
- **Notifications** already go through the shell's notification service and show only on the island; that stays.
- **Volume and brightness popups** already come from the island; that stays.
