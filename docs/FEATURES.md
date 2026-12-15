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

You have widget designs and want widgets on the shell.

- **I need from you:** the designs (pictures or source).
- Open question: where do widgets live (on the desktop background, inside the
  pill, or both)?

## 4. Music panel becomes a widget

Today the music panel (`modules/music/MusicPanel.qml`, the one with the
animated GIF, toggled with `qs ipc call music toggle`) is a bar-style panel.
You want it to be a **widget** instead.

## 5. More pill features

You will add features to the pill yourself over time. They are not listed yet.
This file is where they go.

## 6. Still to come

You said more designs will come up when you are ready. Add them here as they
appear.

## What I need from you (when we get here)

- [ ] Confirm the four bar designs (and whether macOS and custom are separate)
- [ ] The reference or source for the custom bar
- [ ] Paths to the repos with the launcher you like
- [ ] The widget designs
- [ ] Any pill features you already know you want
