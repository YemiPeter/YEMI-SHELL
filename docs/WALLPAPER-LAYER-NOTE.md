# Wallpaper layers on Hyprland and Niri (note, 2027-01-01)

What was changed, why, and what is still waiting to be checked live. The code change is
`1fac4600` on `main` (not pushed).

## The problem

On Hyprland the same wallpaper was painted by two full-screen layers on eDP-1:

- `skwd-paper`, PID 1126 (`skwd-wall-still`), the skwd stack's own renderer.
- `quickshell:wallpaper`, PID 1186 (`WallpaperLayer.qml`), the Mac style's desktop layer.

Both were showing `/home/yemi/Pictures/Wallpapers/wallhaven-xew6xd.png` at the time of the audit.
`quickshell:desktop` was also present but is a transparent bottom layer and was left alone.

## What should happen

- **Hyprland:** only one painter, skwd. The shell's wallpaper layer must not load.
- **Niri:** keep both wallpaper layers because the wallpaper overview / `Backdrop` needs them
  (`quickshell:yBackdrop` and `quickshell:wallpaper`).

## What changed

- `quickshell/qi/yemi/YemiShellRoot.qml`
  - imports `qs.compositor`;
  - `YemiDesktop.WallpaperLayer {}` is now
    `Loader { active: Compositor.isNiri; sourceComponent: YemiDesktop.WallpaperLayer {} }`.
  - On Hyprland the loader is inactive; on Niri it loads `WallpaperLayer` as before.
- `quickshell/qi/tools/qi-yemi.py`
  - added the idempotent `wallpaperlayer` patch with the marker
    `YEMI-Shell: WallpaperLayer is Niri-only`, so a later re-import keeps the gate.
- `quickshell/qi/yemi/desktop/WallpaperLayer.qml`
  - updated the header comment to say it is the Niri wallpaper layer.
- `docs/NOT-DONE.md`
  - marked the double-painting find resolved and linked this note.
- `quickshell/tests/test_desktop_wallpaper.py` (new)
  - checks that `YemiShellRoot.qml` loads `WallpaperLayer` only through the `Compositor.isNiri`
    loader;
  - checks that Niri still keeps both `Backdrop` and `WallpaperLayer`;
  - checks that the `qi-yemi.py` re-import patch and marker are present.

## GIF and animated wallpaper engine

This was checked while auditing the layers; no code was changed for it.

- **Hyprland:** skwd handles animated wallpapers, including GIFs, through its video renderer
  (`skwd-wall-vk`) via `skwd-walld` / `skwd-helm apply`. `quickshell/scripts/set-wallpaper.sh`
  treats `.gif` as animated and passes it to skwd. The Quickintosh `WallpaperEngine` /
  `linux-wallpaperengine` path was disabled and is now removed (2027-01-01); it was not the GIF
  engine.
- **Niri:** `quickshell/modules/background/Backdrop.qml` plays GIFs with Qt's `AnimatedImage` and
  videos with `Video`. For animated Niri picks `set-wallpaper.sh` sets `SKIP_PAINT=1` and
  `skwd-wall-sync.sh` drops stray skwd renderers, so the shell's layer paints instead of skwd.

## Checks run (in the worktree, before merging)

- `python3 -m unittest discover -s quickshell/tests -v` — 364 tests OK, 1 skipped, 1 expected
  failure (the known dark-vs-light check).
- `bash quickshell/tests/qml/qi-all.sh` — `DONE bad=0`.
- `bash quickshell/tests/qml/desktopparts.sh` — `PASS desktop parts`.
- `bash quickshell/tests/qml/notifpop.sh` — `PASS notifpop`.
- `bash quickshell/tests/qml/bartime.sh` — `bartime: ok`.
- `python3 quickshell/qi/tools/qi-yemi.py` — exited 0 and left the generated file unchanged
  (idempotent).

## Live state when this note was written

The branch was fast-forwarded into `main` as `1fac4600`, but the running shell was still the old
process (PID 1186, launch time 2027-01-01 17:21:13). `hyprctl layers` still showed both
`skwd-paper` and `quickshell:wallpaper`.

**Still to do after the owner's OK:** restart the live shell with
`systemctl --user restart yemi-shell.service`, then check that `hyprctl layers` on Hyprland shows
`skwd-paper` and no `quickshell:wallpaper`, and that the wallpaper still paints correctly.

## Open points

- Niri was not tested live on this machine (the current session is Hyprland). The Niri side is
  covered by the static tests and by keeping `Backdrop` and `WallpaperLayer` unchanged behind the
  gate.
- On Niri static picks, skwd may still spawn `skwd-wall-still` in addition to the shell's layers;
  `SKIP_PAINT=1` currently applies only to animated picks. This is separate from the Hyprland
  duplicate and remains open.
