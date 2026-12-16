# YEMI-Shell

<div align="center">
  <img src="https://img.shields.io/badge/framework-Quickshell-6C5CE7?style=for-the-badge" alt="Quickshell" />
  <img src="https://img.shields.io/badge/compositor-Hyprland-00E676?style=for-the-badge" alt="Hyprland" />
  <img src="https://img.shields.io/badge/compositor-Niri-00B0FF?style=for-the-badge" alt="Niri" />
  <img src="https://img.shields.io/badge/language-QML-41CD52?style=for-the-badge" alt="QML" />
  <img src="https://img.shields.io/badge/license-GPL--3.0-blue?style=for-the-badge" alt="GPL-3.0" />
</div>

<p align="center">
  <strong>A complete desktop shell for Hyprland and Niri, built on Quickshell.</strong>
</p>

<p align="center">
  <a href="#quick-start">Quick Start</a> •
  <a href="#screenshots">Screenshots</a> •
  <a href="#features">Features</a> •
  <a href="#installation">Installation</a> •
  <a href="#requirements">Requirements</a> •
  <a href="#configuration">Configuration</a> •
  <a href="#architecture">Architecture</a>
</p>

<p align="center">
  <a href="https://github.com/YemiPeter/YEMI-SHELL/blob/main/screenshots/2026-09-16%2014-38-59.mp4">
    <img src="https://github.com/YemiPeter/YEMI-SHELL/raw/refs/heads/main/screenshots/yemi-demo.gif" alt="YEMI-Shell demo" width="100%" />
  </a>
</p>

---

## Overview

YEMI-Shell is a layered desktop shell experience built around Quickshell, tuned for smooth interaction, rich system integration, and a polished Material-inspired visual language.

It blends a morphing pill UI, dynamic wallpaper theming, compositor-aware behavior, and a modular QML architecture that is easy to extend.

- Per-monitor pill surfaces for launchers, media controls, weather, calendar, settings, and quick actions
- Wallpaper pipeline powered by `skwd` with live dynamic color generation
- Hyprland and Niri support with a shared backend abstraction
- Modular services for audio, network, brightness, power, updates, and media controls

---

---

## Quick Start

> This configuration expects to live at `~/.config/quickshell` (or under the directory named by `RICE_HOME`).

From the configuration directory, the direct launch is:

```bash
quickshell -p "$HOME/.config/quickshell/shell.qml"
```

For a session-safe startup, run the guarded launcher with Bash rather than relying on the shell's default syntax:

```bash
bash "$HOME/.config/quickshell/scripts/start-shell.sh"
```

This waits for the Wayland socket and the `skwd-walld` wallpaper backend before launching Quickshell, and exits cleanly if an instance is already running. To reload while developing, run:

```bash
bash "${RICE_HOME:-$HOME/.config}/quickshell/scripts/reload-shell.sh"
```

### Verify the stack is live

```bash
systemctl --user status skwd-walld.service
skwd-helm current
pgrep -af "quickshell -p .*shell.qml"
```

If the wallpaper backend is active, `skwd-helm current` should print the current wallpaper path and the quickshell process should be running.

---

---

## Screenshots

<div align="center">
  <table>
    <tr>
      <td align="center"><img src="screenshots/pill-idle.png" alt="Home screen" width="400" /></td>
      <td align="center"><img src="screenshots/launcher.png" alt="Launcher with fuzzy search" width="400" /></td>
    </tr>
    <tr>
      <td align="center"><img src="screenshots/mixer.png" alt="Audio mixer with PipeWire faders" width="400" /></td>
      <td align="center"><img src="screenshots/calendar.png" alt="Calendar and weather" width="400" /></td>
    </tr>
    <tr>
      <td align="center"><img src="screenshots/wallpaper-picker.png" alt="Wallpaper picker" width="400" /></td>
      <td align="center"><img src="screenshots/power-menu.png" alt="Settings index" width="400" /></td>
    </tr>
    <tr>
      <td align="center"><img src="screenshots/notifications.png" alt="Notification dashboard" width="400" /></td>
      <td align="center"><img src="screenshots/desktop-overview.png" alt="Desktop overview" width="400" /></td>
    </tr>
  </table>
</div>

---

## Features

- A per-monitor morphing pill with launcher, calendar and weather, clipboard history, media controls, PipeWire mixer, Wi-Fi and Bluetooth controls, battery details, system monitor, recorder, wallpaper picker, power menu, and settings surfaces.
- A side bar with workspaces, active-app icons, network, Bluetooth, volume, brightness, battery, tray, and pop-up controls.
- A compositor abstraction for Hyprland and Niri. Hyprland uses Quickshell's native integration; Niri state is refreshed through its JSON IPC interface.
- A wallpaper pipeline powered by `skwd-wall`: static images, GIFs, and video files can be selected from the shell.
- Dynamic Material-style color schemes generated from the current wallpaper, with a warm fallback palette when no generated scheme is available.
- Media integration through MPRIS, PipeWire-aware audio controls, Cava visualizers, screenshot/recording helpers, idle controls, update checks, and an Alt+Tab overview.

## Requirements

A Wayland session running **Hyprland** or **Niri**, on an **Arch-based** distribution (Arch, CachyOS, EndeavourOS, ...).
The installer needs `pacman`. Everything the shell uses, and why, is listed in one file,
[`deps/manifest.toml`](deps/manifest.toml); `./install.sh --print-deps` prints it as a table (it works on any distro, so
you can install by hand elsewhere).

| Tier | Meaning | Examples |
|:--|:--|:--|
| core | the shell does not work without it | `quickshell`, PipeWire, NetworkManager, BlueZ, `jq`, ImageMagick, the wallpaper stack `skwd-*`, fonts |
| recommended | a feature is missing without it (installed by default) | `playerctl` (music), `ddcutil` (external monitors), `gpu-screen-recorder`, `fastfetch`, `kitty`, `ghostty`, `fish` |
| optional | nice to have (`--with-optional`) | zsh and its plugins, `btop`, `zenity` |

`scripts/set-wallpaper.sh` looks for wallpapers in `~/Pictures/Wallpapers`. The current selection is stored in
`~/.local/state/quickshell-wallpaper`; generated palettes are written to `~/.cache/yemi-shell/`.

## Installation

```bash
git clone https://github.com/YemiPeter/YEMI-SHELL.git
cd YEMI-SHELL

./install.sh --dry-run     # show everything it would do; changes nothing, needs no sudo
./install.sh               # install (asks before it installs packages or replaces a config)
```

What it does, in order: checks the system, installs missing packages (repository packages with `pacman`, AUR packages
with `paru` or `yay`, which it builds from source), copies the config folders into `~/.config`, enables the services,
and runs the finishing scripts (lock screen, shell wiring, fish plugins). It is safe to run again; it only does what is
left. **Your files are not deleted**: when a config folder already exists it is merged, and every file that gets
replaced is first saved in `~/.config/yemi-shell-backup/<date>/`. Symlinked folders (your own dotfiles setup) are left
alone. Everything it prints is also written to `~/.cache/yemi-shell/install.log`.

Useful options (`./install.sh --help` has them all):

| Option | Effect |
|:--|:--|
| `--yes` | do not ask; AUR packages are built without a review prompt |
| `--compositor hyprland\|niri\|both` | which compositor's packages and config to install (default: what is installed, else both) |
| `--with-optional` / `--minimal` | also the optional packages / only the core ones |
| `--no-packages`, `--no-config`, `--no-services`, `--no-steps` | skip that part |
| `--only A,B` / `--skip A,B` | deploy only / everything except these config folders |

The installer does not edit your compositor config. Add one line yourself so the shell starts at login:

```
Hyprland:  exec-once = ~/.config/quickshell/scripts/start-shell.sh
Niri:      spawn-at-startup "bash" "-lc" "~/.config/quickshell/scripts/start-shell.sh"
```

Details, troubleshooting and how to add a dependency: [`docs/INSTALL.md`](docs/INSTALL.md).

## Configuration

Persistent preferences live in `~/.local/state/quickshell/flags.json` and are managed by [`singletons/Flags.qml`](quickshell/singletons/Flags.qml). The file is created with defaults on first run and watched for changes, so it is safe to edit while the shell is running.

Useful settings include:

| Setting | Default | What it controls |
|:--|:--|:--|
| `paletteMode` | `"dynamic"` | Wallpaper-derived or static palette mode |
| `systemMood` | `"dark"` | Active generated scheme: `"dark"` or `"light"` |
| `uiScale` | `1.0` | Interface scaling |
| `reduceMotion` | `false` | Reduced animations |
| `time12h` / `clockSeconds` | `false` / `false` | Clock display |
| `pillOpacity` | `0.55` | Resting pill opacity |
| `weatherCity` | `""` | Optional weather-location override |
| `wallpapersDirectory` | `""` | Optional wallpaper-directory override |
| `altSwitcherLayout` | `"grid"` | Alt+Tab layout: `grid`, `list`, or `compact` |

Set `QS_DEBUG=1` before launching Quickshell to enable debug logging from the configuration.

## Wallpaper and Colors

`scripts/set-wallpaper.sh` is the single wallpaper setter. It records the selected path, applies it through `skwd-helm`, and invokes `scripts/after-wall.sh`.

`after-wall.sh` runs `scripts/dominance-engine.py` and writes a versioned dark-and-light color contract to `~/.cache/yemi-shell/colors.json`. [`singletons/Dyn.qml`](quickshell/singletons/Dyn.qml) watches that file and exposes the active scheme to the UI. The same pipeline also produces terminal colors and Hyprland border colors.

## IPC

The root [`shell.qml`](quickshell/shell.qml) registers Quickshell IPC targets for the pill, wallpaper, media, audio, brightness, MPRIS, colors, settings, and Alt+Tab switcher. Examples:

```bash
# Toggle a pill surface on the focused monitor
qs ipc call pill launcher
qs ipc call pill clipboard

# Drive common controls
qs ipc call audio volumeUp
qs ipc call brightness increment
qs ipc call mpris playPause

# Choose another wallpaper or reload its palette
qs ipc call wallpaper random
qs ipc call colors reload
```

Run `qs ipc call pill <surface> <monitor>` when a compositor keybind should target a specific output.

## Architecture

```text
shell.qml
├── modules/bar/BarWrapper.qml       side bar and status controls
├── modules/pill/PillOverlay.qml     one overlay per screen
│   └── modules/pill/Pill.qml        morphing pill and surfaces
├── modules/background/Backdrop.qml  per-screen background layer
├── modules/music/MusicPanel.qml     detached music panel
├── modules/altswitcher/             Alt+Tab overview
├── services/                        audio, network, power, recording, updates …
├── singletons/                      preferences, palette, metrics, pill state
└── compositor/                      Hyprland and Niri backends
```

`compositor/Compositor.qml` chooses a backend from `XDG_CURRENT_DESKTOP` or `DESKTOP_SESSION`. The Niri backend polls `niri msg --json` every 500 ms for outputs, workspaces, and windows; Hyprland uses its native Quickshell integration.

## Project Layout

The repository is a whole `~/.config`: the shell plus the configs that go with it.

| Folder | Purpose |
|:--|:--|
| `quickshell/` | the shell (details below) |
| `hypr/`, `niri/` | compositor configs |
| `kitty/`, `ghostty/`, `fish/`, `btop/`, `cava/`, `fastfetch/`, `gtk-3.0/`, `gtk-4.0/`, `fontconfig/` | app configs, themed from the wallpaper |
| `shell-env/` | bash / zsh / fish additions and the picture greeting ([`docs/SHELL-ENV.md`](docs/SHELL-ENV.md)) |
| `qylock/` | lock-screen pin, patches and setup ([`docs/LOCK-AND-LOGIN.md`](docs/LOCK-AND-LOGIN.md)) |
| `deps/` | the dependency manifest the installer and doctor read |
| `docs/` | notes, plans and reference |

Inside `quickshell/`:

| Path | Purpose |
|:--|:--|
| `shell.qml` | Entry point and IPC handlers |
| `modules/` | Pill, bar, background, music, OSD, and window-switcher UI |
| `services/` | Integrations with system services and command-line tools |
| `singletons/` | Shared session state, theme, dynamic colors, and metrics |
| `compositor/` | Normalized Hyprland and Niri API |
| `scripts/` | Startup, wallpaper, color, terminal-theme, and maintenance scripts |
| `config.d/` | Niri startup configuration |

## License

This project is licensed under the GNU General Public License v3.0 (GPL-3.0). See [`LICENSE`](LICENSE).
