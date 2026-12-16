# Lock screen and login screen

Two different screens, both from the **qylock** project (`https://github.com/Darkkal44/qylock`):

| | Lock screen | Login screen |
|---|---|---|
| What | Shown when you lock a running session | Shown at boot, before you log in (SDDM) |
| Runs as | A Quickshell process (`lock_shell.qml`) | SDDM's greeter |
| Theme chosen by | `~/.config/qylock/theme` (tracked as `qylock/theme`, value `pixel-rainyroom`) | `[Theme] Current=` in `/etc/sddm.conf.d/*.conf` (today `pixel-night-city`) |

## How locking works

1. `hypridle` (`hypr/hypridle.conf`) decides when to lock: after the idle time set in Settings > Idle & lock,
   before sleep, or when something runs `loginctl lock-session`. Its `lock_cmd` is `hypr/scripts/lock.sh`.
2. `hypr/scripts/lock.sh` does nothing if a lock screen is already up, otherwise runs
   `~/.local/share/quickshell-lockscreen/lock.sh`. **If that file is missing it prints an error and sends a
   critical notification and exits 1**, so a broken install cannot silently leave you unlocked.
3. `~/.local/share/quickshell-lockscreen` is a symlink to `quickshell-lockscreen/` inside the qylock checkout.
   Its `lock.sh` starts `quickshell -p lock_shell.qml`, which reads the theme name and draws it.

To change the lock theme: write another name from `<qylock checkout>/themes/` into `~/.config/qylock/theme`.

## The pin and our patches (why a fresh install looks like yours)

qylock has no release tags, so the exact upstream commit is pinned in **`qylock/PIN`** (full SHA). On top of it we
keep three small changes as patch files in **`qylock/patches/`**:

| Patch | What it changes |
|---|---|
| `0001-session-type.patch` | `lock.sh` detects Wayland first (then falls back to `loginctl`); `lock_shell.qml` treats the session as Wayland when `WAYLAND_DISPLAY` is set |
| `0002-numlock-off.patch` | 38 themes no longer force NumLock on (`keyboard.numLock = false`) |

`qylock/setup.sh` puts everything in place and is safe to run again and again:

```bash
bash ~/.config/qylock/setup.sh --dry-run   # show what it would do
bash ~/.config/qylock/setup.sh             # fetch the pinned commit, apply the patches, link, seed the theme
bash ~/.config/qylock/setup.sh --check     # change nothing; exit 0 if everything is as pinned
```

- It fetches only the pinned commit (small), applies each patch only if it is not already applied, links
  `~/.local/share/quickshell-lockscreen`, and writes the default theme only if you have not chosen one.
- It **stops** if the checkout has local changes in files the patches do not touch (it lists them). Patched files
  do not count as changes.
- `install.sh` calls it (`install_qylock`). Where the checkout goes: `~/YEMI-SHELL/qylock` if that already exists,
  else `~/.local/share/yemi-shell/vendor/qylock`. Override with `QYLOCK_DIR`.

**Updating qylock:** change `QYLOCK_COMMIT` in `qylock/PIN`, run `setup.sh`. If a patch no longer applies it says
which one; regenerate that patch from your edited checkout (`git diff -- <files> > qylock/patches/NNNN-name.patch`).
The tests apply the shipped patches to the pinned commit, so a broken patch fails `python3 -m unittest`.

## The checker

```bash
bash ~/.config/quickshell/scripts/lock-health.sh          # human-readable
bash ~/.config/quickshell/scripts/lock-health.sh --json   # for the doctor / dashboard
```

Read-only, never needs root, never runs `sudo` (fixes that need root are printed for you to run). It checks:
quickshell installed; the lock-screen symlink and `lock.sh`; the checkout is at the pinned commit; each patch is
applied; nothing else in the checkout changed; the chosen theme exists; hypridle's `lock_cmd`; and the SDDM
setup below. Exit status 1 only for real failures (warnings are exit 0).

## Login screen (SDDM)

SDDM reads `/usr/lib/sddm/sddm.conf.d/`, then `/etc/sddm.conf.d/`, then `/etc/sddm.conf` (`man sddm.conf`); **when several set `[Theme] Current`, the last
one in name order wins**. On this machine four files do:

| File | Theme | Left by |
|---|---|---|
| `/usr/lib/sddm/sddm.conf.d/general.conf` | `silent` | the system default folder |
| `/etc/sddm.conf.d/inir-theme.conf` | `ii-pixel` | another rice |
| `/etc/sddm.conf.d/kde_settings.conf` | `silent` | KDE |
| `/etc/sddm.conf.d/theme.conf` | `pixel-night-city` | qylock's `sddm.sh` |

`pixel-night-city` is active only because `theme.conf` sorts last. The theme folders in `/usr/share/sddm/themes/`
are owned by no package; qylock's `sddm.sh` copied them there. `lock-health.sh` warns about the clash and names
the files. Not done yet (needs your decisions, see `docs/NOT-DONE.md`): which SDDM theme is the official one, whether
the installer should remove the other two files, and whether SDDM should get wallpaper-derived colours.

Because `/etc` needs root, nothing in this repo writes there. To switch the login theme by hand, run qylock's own
`sudo bash <qylock checkout>/sddm.sh` and pick a theme.
