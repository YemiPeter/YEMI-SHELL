# YEMI-Shell — Work Map by Category

Version plan
- **v1.0.0-beta.1** — *this* codebase: feature-complete beta. Works on the author's machine; installer exists but is partial.
- **v1.0.0** — the release: one command installs *everything* (including the third-party pieces, each cloned from its own git URL), a first-run Welcome Dashboard teaches the shell, nothing in the repo is dead or hand-copied.

Status legend: ✅ done in beta · 🟡 works, needs hardening · 🔴 missing/broken for v1

---

> Planned redesigns and new features (after this plan): see `docs/FEATURES.md`.

## A. Core platform (everything else sits on this)

| Part | Files | Beta | Work for v1 |
|---|---|---|---|
| Entry & IPC | `quickshell/shell.qml` | 🟡 | Remove dead `settings` IPC (missing `SettingsWindow.qml`); delete duplicated wallpaper list/thumb processes (now in `Walls.qml`); split IPC handlers into one `Ipc.qml` |
| Compositor layer | `compositor/*` | ✅ | Extend Hyprland Lua-dispatch translation beyond 4 commands; event-driven Niri state instead of 500 ms polling |
| State | `singletons/Flags.qml`, `PillState`, `Metrics`, `WallpaperState` | ✅ | Add `schemaVersion` to flags.json + migration; document every key |
| Launcher/boot | `scripts/start-shell.sh`, `scripts/reload-shell.sh` | ✅ | Replace hardcoded `$HOME/.config/quickshell` in scripts with `RICE_HOME` everywhere |

## B. Theme & color engine

| Part | Files | Beta | Work for v1 |
|---|---|---|---|
| Palette contract | `singletons/Dyn.qml`, `Theme.qml`, `config/Appearance*.qml`, `moods/` | ✅ | Remove legacy iNiR-compat maps once unused |
| Color generation | `scripts/dominance-*.py`, `after-wall.sh` | ✅ | ~~Drop legacy `wallcolors.py` path~~ (B2 done); ~~unit tests for the contrast rules~~ (B4 done: `quickshell/tests/`) |
| Fan-out to apps | `scripts/theme-targets.py` (registry: kitty, ghostty, fastfetch, hypr borders) | 🟡 | ~~One registry~~ (B1 done); still to add: GTK `colors.css`, zsh/fish prompt colors, SDDM theme colors |

## C. Top Bar (`modules/bar/`)

Workspaces, app-icon dock, network, bluetooth, brightness, volume, battery, status indicators.
Beta ✅. ~~popup windows duplicate pill surfaces~~ (C1: pill is canonical, 4 dead popup windows removed); ~~tray~~ (enabled in the pill; bar tray still to do with the new bar designs); multi-monitor QA.

## D. Center Pill (`modules/pill/`) — the core UX

Split further, since it is 56 files:

| Sub-category | Surfaces | Beta | v1 work |
|---|---|---|---|
| D1 Morph engine | `Pill.qml`, `PillOverlay.qml`, `PillSurface.qml`, `Ame.qml`, `Motion`, `HeatHold` | ✅ | ~~Break up the 1980-line `Pill.qml`~~ (D1 done: 1,311 lines; the hover cluster, quick chooser and countdown are their own files). The 17 per-surface loaders stay: they are uniform and a shared loader would change when each screen receives `s`/`open` |
| D2 Quick actions | launcher, clipboard, power, calendar+weather+events | ✅ | ~~Launcher usage file path cleanup~~ (D2 done: stale `app_usage.json` removed, reset script fixed) |
| D3 Media & audio | media, mixer, master audio, cava visualizers, MusicPanel | ✅ | ~~Merge MusicPanel + pill Media card or document the split~~ (D3 done: kept separate, documented in `docs/FEATURES.md`; one shared active-player rule in `services/Players.qml`) |
| D4 Connectivity | Link (wifi), LinkBt, Devices (ddcutil/nvibrant) | ✅ | ~~Error states when NetworkManager/BlueZ absent~~ (done; `Devices` ddcutil states still to check) |
| D5 System | sysmon, battery, recorder (gpu-screen-recorder), updates | ✅ | ~~Updates tied to git tags~~ (done: tag-based check/apply scripts) |
| D6 Settings | settings index, appearance, panels, barpills, display, input, look, idlelock, fontpicker, background, **backups** | ✅ | ~~backup-before-write + restore~~ (done: Settings > Backups) |
| D7 Notifications | `Notifs`, `Toast`, `Osd` | ✅ | Notification history/DND center |
| D8 Keybind editor | `Keybinds`, `lib/binds*.js`, `ConflictKiller` | ✅ | ~~Tests for the Lua/KDL parsers~~ (done, 40 tests, found 5 bugs) |

## E. Wallpaper & backdrop

`Walls`, `Wallpaper.qml`, `Backdrop.qml`, `WallpaperCrossfader`, `set-wallpaper.sh`, `skwd-wall-sync.sh`, skwd daemon (external).
Beta 🟡: depends on external **skwd** stack. v1: install skwd from its own git URL (currently AUR `skwd-deck-bin`) [installer, category I]; ~~health-check on first run~~ (E done: `scripts/wallpaper-health.sh`); ~~clear failure UI instead of notify-send~~ (E done: status file + banner on the Wallpaper screen).

## F. Window switching

`modules/altswitcher/` (was one 1,379-line file). Beta ✅. ~~Split layouts (grid/list/compact) into components~~ (F done: AltGrid/AltList/AltStrip, 1,380 -> 989 lines, pure logic in `altwindows.js` with 16 tests); ~~document the Hyprland/Niri bind lines~~ (F done: `docs/ALT-SWITCHER.md`).

## G. Lock, login & session

| Part | Beta | v1 |
|---|---|---|
| Lockscreen (qylock theme `pixel-rainyroom`, `hypr/scripts/lock.sh`) | ✅ | Pinned to a commit with tracked patches (`qylock/PIN`, `qylock/setup.sh`), `lock.sh` fails loudly, `scripts/lock-health.sh` checks it. See `docs/LOCK-AND-LOGIN.md` |
| **SDDM theme (custom third-party)** | 🟡 diagnosed, not in repo | The theme is qylock's own (`pixel-night-city`), written by qylock's `sddm.sh`; three config files clash and `lock-health.sh` reports it. Still needs: your decision on the official theme, installer step, colours from engine (needs root, so left for you) |
| Idle (`hypridle.conf`, IdleLock surface) | ✅ | — |
| Logout/power (`scripts/logout.sh`) | ✅ | — |

## H. Terminal & shell environment

| Part | In repo today | v1 |
|---|---|---|
| fish | ✅ plugins (fisher, nvm.fish, tide) now come from `fish/fish_plugins` with pinned versions, not copies; tide look kept in `fish/tide-settings.fish` | `shell-env/setup-fish.sh` installs them. See `docs/SHELL-ENV.md` |
| **zsh** | ✅ `shell-env/zsh.zsh` + `shell-env/p10k.zsh`, wired in by `shell-env/setup.sh` (one marked block, your rc untouched) | Plugins come from distro packages, not git clones |
| **bash** | ✅ `shell-env/bash.sh`, same wiring | — |
| Custom ASCII script | 🔴 not found on this machine | Hook ready (`~/.config/yemi-shell/ascii.sh`); needs its location from you |
| fastfetch | ✅ one picker for all shells: `shell-env/yemi-fetch` (replaces `pick-image.fish`); image dir `~/Pictures/fastfetch` | Picture pack (127 images, 79 MB) as a release asset: needs your OK on hosting and redistribution rights |
| kitty / ghostty | ✅ themed | — |
| btop, cava (shaders/themes), gtk3/4, fontconfig | ✅ | — |

## I. Installer & distribution

**Done (v1 plan, see `docs/INSTALL.md`):** `deps/manifest.toml` is the single dependency list (57 packages in three tiers, 16 config folders, 10 services, 3 finishing steps, pinned git projects); `deps/manifest.py` validates and queries it; `install.sh` is rewritten to read it: Arch-first with a clear message elsewhere, `--dry-run`, idempotent, merges config folders with backups instead of replacing them, repo-or-AUR resolved at run time, log in `~/.cache/yemi-shell/install.log`. It now deploys the whole rice (hypr, niri, kitty, fish, ...), not just `quickshell/`.

Still open: a full run on a fresh machine (tests use stubs), SDDM, the picture pack, autostart lines (the installer prints them but does not edit the compositor config).

## J. Welcome dashboard (new, v1)

> **On hold (owner's call, 2026-12-16):** J is personalized, so it waits until the owner describes the design. Do not start it before then.

Extend the existing `WelcomeDialog.qml` + `FirstRunExperience` service into a multi-page tour: keybind cheatsheet (reuse `Keybinds` parser), pill surfaces demo, wallpaper→theme demo, settings map, health check page (dependency doctor, §K), "re-run tour" IPC `qs ipc call welcome open`.

## K. Doctor / health & updates (new, v1)

> **On hold (owner's call, 2026-12-16):** K is personalized too and waits for the owner's design. What exists to build on: `deps/manifest.toml` (every dependency with a `check`), `quickshell/scripts/wallpaper-health.sh` and `lock-health.sh` (read-only checkers with `--json`), and the update scripts.

`yemi doctor`: checks every manifest item (binary present, version, service running, config linked) and prints a fix command. Powers both the dashboard's health page and CI.

## Redesign 1. Island bar style (started 2026-12-17)

A second bar style, `barStyle = "island"`: one floating dynamic island per monitor, ported from latto into
`quickshell/modules/island/` and wired to the shell's own services through adapter singletons. The pill style is
unchanged and stays the default. Switch: Settings → Appearance → Bar → Bar style. Design:
`docs/superpowers/specs/2026-12-16-island-bar-design.md`, plan: `docs/superpowers/plans/2026-12-17-island-bar.md`.
Branch `claude/island-bar` (not merged, not pushed). Status: built and tested offscreen; **not yet run on the live
desktop** (plan Task 8 waits for the owner's OK).

---

# Dependency manifest design (the "everything is a git URL" plan)

One file `deps/manifest.toml` is the single source of truth; `install.sh` only reads it.

```toml
[[dep]]
name   = "qylock"
kind   = "git"                       # git | pacman | aur | fisher | zsh-plugin | asset
url    = "https://github.com/Darkkal44/qylock"
ref    = "<pin tag or commit>"       # v1 REQUIRES a pin for every git dep
dest   = "~/.local/share/yemi-shell/vendor/qylock"
build  = ""                          # optional build/install command
link   = ["quickshell-lockscreen -> ~/.config/quickshell-lockscreen"]
check  = "test -x ~/.local/share/yemi-shell/vendor/qylock/quickshell-lockscreen/lock.sh"
```

Installer behaviour: clone into `~/.local/share/yemi-shell/vendor/<name>` (never into the config dir), checkout pinned `ref`, run `build`, symlink, run `check`; idempotent; `--dry-run`; log to `~/.cache/yemi-shell/install.log`; distro detection with Arch as first-class and a clear "unsupported" message otherwise.

### Entries to fill in

| Item | Kind | URL / source | Status |
|---|---|---|---|
| quickshell | aur/git | https://git.outfoxxed.me/quickshell/quickshell (AUR `quickshell-git` today) | known |
| Hyprland, Niri, PipeWire, NetworkManager, BlueZ, UPower, power-profiles-daemon, grim, slurp, wl-clipboard, imagemagick, jq, brightnessctl, hypridle, hyprsunset | pacman | official repos | in `install.sh` (hypridle missing from list) |
| cava | pacman | https://github.com/karlstav/cava | in list |
| cliphist | pacman | https://github.com/sentriz/cliphist | in list |
| fastfetch | pacman | https://github.com/fastfetch-cli/fastfetch | **not in install.sh** |
| gpu-screen-recorder | aur/git | https://git.dec05eba.com/gpu-screen-recorder | **not in install.sh** (README says wf-recorder) |
| ddcutil, nvibrant | pacman / git | https://github.com/Tremeschin/nvibrant | **not in install.sh** |
| mpvpaper (if kept) | aur | https://github.com/GhostNaN/mpvpaper | check whether still needed |
| fish plugins: tide, fisher, nvm.fish | fisher | IlanCosman/tide, jorgebucaran/fisher, jorgebucaran/nvm.fish | currently vendored |
| qylock | git | https://github.com/Darkkal44/qylock | in `install.sh`, unpinned |
| **skwd** (walld, helm, wall-still, wall-vk) | git | **YOU: give me the repo URL** (AUR `skwd-deck-bin` today) | 🔴 |
| **SDDM custom theme** | git | **YOU: URL + theme name** | 🔴 |
| **Your ASCII script** | git or in-repo | **YOU: where is it?** | 🔴 |
| **fastfetch image pack** | asset/git | **YOU: where do the images live?** | 🔴 |
| Fonts: JetBrains Mono Nerd, Inter, Material Icons/Symbols, Zen Kaku Gothic New | pacman/aur | Zen Kaku Gothic New is used by `Theme.fontJp` but not installed by `install.sh` | gap |
| zsh plugins | git | pick the set | 🔴 |

---

# Suggested order of work (so each category can be worked independently)

1. **Cut the beta**: commit these two docs, tag `v1.0.0-beta.1` on `main`, create a `v1` working branch and one GitHub issue/milestone per category (A–K).
2. **I** — manifest + installer rewrite (unblocks everything; every other category just adds manifest lines).
3. **K** — doctor script (lets you verify each category as you finish it).
4. **G/H/E** — the third-party pieces (SDDM, shell env, skwd) moved onto the manifest.
5. **A–F** — cleanup/dead-code/hardening per category, in parallel.
6. **J** — welcome dashboard last, since it documents the finished mechanics.
7. Fresh-VM install test (Arch VM, both Hyprland and Niri) → tag `v1.0.0`.
