# Planned features and redesigns

Your plans for after the v1 fix list. **Nothing here is started.** The order
is: finish the original plan (categories A to K in `docs/MAP.md`), then come
back to this file.

Written from your notes on 2026-12-15. Some words were unclear, so here is how
I read them. Correct me if any is wrong:

| You said | I read it as |
|---|---|
| "peel", "pure", "P design", "Pew" | the **pill** (the current floating bar and centre pill) |
| "Rising shell" | this shell (YEMI-Shell) |
| "tax bar" | **top bar** |
| "MD5" | a Markdown (`.md`) file |

## 1. Selectable bar designs

The bar becomes a choice you can switch in Settings. One shell, several bar
designs, all themed from the wallpaper palette.

| # | Design | What you said |
|---|---|---|
| 1 | **Pill** (today's design) | The original. You love it. It stays, and it gets new features (sections 3 to 5). |
| 2 | **Windows-style taskbar** | Sits at the **bottom** by default and can be **moved to the top**. |
| 3 | **macOS-style bar** | A bar in the style of macOS. |
| 4 | **Custom design** | You will give me a reference (picture or design) or real source code, probably from someone else's bar design that you love. |

You wrote "two or three designs" and then listed four, so I have kept all
four. Tell me if macOS and custom are meant to be the same thing.

Switching must be live: Pill, Windows-style, macOS-style, Custom, from Settings.

### Notes for when we build it (my proposal, not decided)

- Every design offers the same pieces: workspaces, app icons, clock, status
  icons (network, Bluetooth, volume, brightness, battery), **system tray**,
  and a launcher button. A design can lay them out however it likes.
- Two new settings: one for which design, one for where the bar sits (top or
  bottom). They go in `flags.json` (documented in `docs/FLAGS.md`).
- The bar code in `modules/bar/` is already split into small parts
  (`Workspaces`, `AppIcons`, `Network`, ...), so each design can reuse them.
- The system tray (category C) must work first, because a Windows-style
  taskbar and a macOS-style bar both expect one.
- Reserved space (the strip other windows avoid) has to follow the bar when it
  moves between top and bottom.

## 2. Launcher from your own projects

You have repos on your computer with a launcher you like. The plan is to copy
it into this shell and tweak it.

- The current launcher is `modules/pill/Launcher.qml`.
- **I need from you:** which repos, and the path to each.
- If any of that code is someone else's, I will check its licence first.

## 3. Widgets

- **2026-12-17:** a widget platform for both bar styles, the same widgets in each (see `docs/ISLAND.md` item 8).

You have widget designs and want widgets on the shell.

- **I need from you:** the designs (pictures or source).
- Open question: where do widgets live (on the desktop background, inside the
  pill, or both)?

## 4. Music panel becomes a widget

Today the music panel (`modules/music/MusicPanel.qml`, the one with the
animated GIF, toggled with `qs ipc call music toggle`) is a bar-style panel.
You want it to be a **widget** instead.

What exists today (D3 survey, 2026-12-16), so the conversion starts from facts:

| | Music panel (`modules/music/MusicPanel.qml`, 934 lines) | Pill Media card (`modules/pill/Media.qml`, 546 lines) |
|---|---|---|
| What it is | Its own top-level window that slides down from the top edge (400 px wide, 188 px tall, 460 px with the GIF picker) | A surface of the pill, morphing out of it |
| Opened by | `qs ipc call music toggle` (Mod+M on Niri), `shell.qml` keeps `musicVisible` | `qs ipc call pill media`, clicking the media icon |
| Playback data | Runs `playerctl --player=playerctld ...` (status, title, artist, position, length, play-pause, seek) | The Quickshell MPRIS API directly |
| Look | Animated GIF "dancer" with a GIF picker (`assets/gifs`, `current.gif`), progress bar, wave/bar visualizer band | Album art, title and artist, a brush-stroke progress line, optional visualizer |
| Saved state | `state/gif-index` and `state/music-pos` (window position) | none |
| Needs | `playerctl` installed (the installer does not list it) | nothing extra |

**Decision (D3): they stay separate, not merged.** They are different products (a floating window with a dancing GIF versus a pill card), and merging would undo this widget plan. When you turn the panel into a widget, build it on `services/Players.qml` (`Players.active`) like the rest of the shell, so it no longer needs `playerctl`, and keep the GIF picker and its saved state.

## 5. More pill features

You will add features to the pill yourself over time. They are not listed yet.
This file is where they go.

- **Settings card remake (2026-12-17):** the owner is redoing the pill's settings card. Pill only; the island gets
  its own settings (`docs/ISLAND.md` item 2).
- **Settings in its own window (2026-12-17):** the pill's settings leave the pill and open in a dedicated settings
  window (settings button or keybind), like the island's (`docs/ISLAND.md` item 2). Waiting for the owner's
  reference.

## 6. Still to come

You said more designs will come up when you are ready. Add them here as they
appear.

## What I need from you (when we get here)

- [ ] Confirm the four bar designs (and whether macOS and custom are separate)
- [ ] The reference or source for the custom bar
- [ ] Paths to the repos with the launcher you like
- [ ] The widget designs
- [ ] Any pill features you already know you want

## 7. Dynamic-island bar style (decided 2026-12-16)

**Built on branch `claude/island-bar` (2026-12-17), not merged yet.** It is the single floating island (no wings,
no notch); see `docs/MAP.md` "Redesign 1".

A second bar style next to the pill, switchable in Settings (`barStyle`: `pill` | `island`). The pill (design 1) stays
exactly as it is.

- **Base:** latto, a Quickshell dynamic island (original: github.com/Fadilix/latto, no licence file). The owner forked it as
  `github.com/YemiPeter/latto-repurpose-` (a public fork, same commit `9defc1e`). It is **copied into this repo and
  modified** (decision 2026-12-16, owner's responsibility), not vendored. Full design:
  `docs/superpowers/specs/2026-12-16-island-bar-design.md`.
- **What latto brings:** island window with floating or attached-notch presentation, 7 tabs (media with lyrics,
  notifications, stats, timers, clipboard, calendar, overview), popups, privacy indicators, agent (Claude/Codex) hooks.
- **Glue to write:** load the island only when `barStyle = island`; map its colours to the wallpaper theme (`Dyn`);
  only one notification server can run, so each style owns it exclusively and switching hands it over; its own
  `~/.config/latto/config.json`; later swap its services (media, network, audio) for ours.
- **Phase 2 (after it runs):** features from PixelPerch (github.com/Rover1218/PixelPerch, MIT, Windows/Rust, so only
  design values and pictures carry over): file shelf, screen time, idle modes (clock / thin line / hidden for OLED),
  hide under fullscreen, equaliser bars, quick controls tab.
- **Open choice:** floating island (8 px below the top edge) or attached notch (flush, curved shoulders, like PixelPerch).

## 8. The very last extras (owner, 2026-12-28)

Only when the polishing, the bug fixing, the review and the testing are all done: "when we just want to add extra features, then we had
this". Not before, and the owner gives the design first.

- [ ] **Action ring:** the circle of shortcuts around the mouse. Kept in `quickshell/attic/old-action-ring/`.
- [ ] **Text-selection menu:** Copy, Translate and Search next to selected text. Kept in `quickshell/attic/old-selection-menu/`.
- [ ] **Stage Manager:** the window in use in the middle, the others as small pictures down the left side. Packed in
  `quickshell/attic/stage-manager/` (its README says how to bring it back).
- [ ] **Hot corners:** push the mouse into a corner of the screen to do something. Packed in `quickshell/attic/hot-corners/` (same).

## 9. More for the Wi-Fi and Bluetooth cards (owner, 2026-12-29: "for later after we're done with almost everything")

- Joining networks that also ask for a user name (offices, schools).
- Joining a hidden network by typing its name.
- Pairing a Bluetooth device that shows or asks for a code.
- Sharing the Wi-Fi in use as a QR code.
