# Installing YEMI-Shell

The short version is in the README. This page is the detail: what the installer does, what it will never do, how to
undo it, and how to add a dependency.

## The pieces

| File | Job |
|---|---|
| `install.sh` | the installer (bash). Reads the manifest, never hard-codes a package list |
| `deps/manifest.toml` | **the single list of everything the shell needs**: packages, config folders, services, finishing scripts, pinned git projects |
| `deps/manifest.py` | reads and validates the manifest (Python standard library). The installer and the doctor (category K) both use it |

`./install.sh --print-deps` prints every package with its tier and reason. It works on any distro, so it doubles as
the checklist for installing by hand on a non-Arch system (the installer itself needs `pacman`).

## What a run does

1. **Checks the system:** not root, `pacman` present (otherwise it says so and stops; nothing is changed), `sudo` works.
2. **Prerequisites:** python, git, rsync, base-devel (needed before the manifest can be read).
3. **Packages:** for every manifest package of the chosen tiers that is not installed (a package named in `alt` counts as
   installed), it asks pacman whether the package is in the repositories. Those go through `sudo pacman -S`; the rest
   go through `paru` or `yay` (it offers to build `yay` if you have neither). Packages are listed with their reason first.
4. **Config folders:** each `[[module]]` is copied into `~/.config` (skipped when the clone *is* `~/.config`).
   An existing folder is merged, never emptied; files the repo does not have stay; every file that is replaced is
   first saved in `~/.config/yemi-shell-backup/<date>/<module>/`; `keep` files (for example your chosen lock theme)
   are not overwritten; a symlinked folder is left alone; dev-only files (`quickshell/tests`) and runtime state
   (`quickshell/state`) are not copied.
5. **`RICE_HOME`** is set in `~/.config/environment.d/rice.conf`. (Older installers appended a hyprlang line to
   `hypr/modules/env.lua`, which is Lua, so Hyprland could not load any config; the installer removes that line.)
6. **Services:** the manifest's system services with `sudo systemctl`, user services with `systemctl --user`; unit files
   that ship in the repo are installed into `~/.config/systemd/user` first.
7. **Pinned git projects** (none yet) and **finishing scripts:** lock screen (`qylock/setup.sh`), shell wiring
   (`shell-env/setup.sh`, asks first), fish plugins (`shell-env/setup-fish.sh`, only if fish is installed).
8. **Folders:** `~/Pictures/Wallpapers`, `~/Pictures/Screenshots`, the shell's state folders.

It never edits your compositor config (you add one startup line, see the README), never deletes anything of yours,
and never needs a network connection except for the package downloads, `qylock/setup.sh` and `setup-fish.sh`.

Output is also written to `~/.cache/yemi-shell/install.log`. Run it again at any time: it only does what is left.

## Options

`./install.sh --help` is the reference. The ones you will use: `--dry-run`, `--yes`, `--compositor hyprland|niri|both`,
`--with-optional`, `--minimal`, `--only A,B` / `--skip A,B` (config folder names), `--no-packages`, `--no-config`,
`--no-services`, `--no-steps`.

Without `--yes` and without a terminal (for example in a script) it cannot ask, so it skips the parts that need a yes
(installing packages, updating existing config folders, editing your rc files); each warning says to add `--yes`.

**AUR note:** AUR packages are built from source on your machine from a build script anyone can edit. Without `--yes`
your AUR helper shows its usual prompts; with `--yes` it does not. The AUR packages in the manifest are the quickshell
fallback, the `skwd-*-bin` wallpaper stack, `ttf-zen-kakugothic-new` and a font pack.

## Undoing it

- Config: copy back from `~/.config/yemi-shell-backup/<date>/`.
- Shell wiring: `bash ~/.config/shell-env/setup.sh --remove` (and `~/.bashrc.yemi-bak` has the file as it was).
- Packages and services: remove them with pacman / `systemctl disable` as usual; the installer keeps no other state.

## Adding a dependency

Edit `deps/manifest.toml`; do not edit `install.sh`. Then `python3 deps/manifest.py validate` (the tests run it too).

- A package: add a `[[package]]` with `name`, `tier` (`core` / `recommended` / `optional`), `why`; `group = "hyprland"`
  or `"niri"` if only one compositor needs it; `alt = [...]` for packages that also satisfy it.
- A third-party project from git: add a `[[git]]` with `url` and a **pinned** `ref` (a full commit or a version tag; the
  validator rejects branch names), optionally `build`, `link` (`"file -> ~/where"`) and `check`. It is cloned into
  `~/.local/share/yemi-shell/vendor/<name>`.
- A config folder, a service or a finishing script: `[[module]]`, `[[service]]`, `[[step]]` (the comments at the top of
  the manifest list every field).

## Troubleshooting

- **"This is not an Arch-based system":** use `./install.sh --print-deps` as a checklist.
- **An AUR package fails to build:** the rest still installs; the error names the package. Fix it (or install it by
  hand) and run `./install.sh` again.
- **A config folder was skipped as a symlink:** that is your dotfiles setup; the installer leaves it alone on purpose.
- **Hyprland shows an error about `env.lua` after an old install:** run the installer again; it removes the stray line.

## What is not covered yet

The tests run the installer against stub `pacman`/`paru`/`systemctl` in a throwaway home, so the logic is verified, but a
full run on a brand-new Arch machine has not been done. The SDDM login theme, the picture pack for the greeting and
the doctor (`yemi doctor`) are separate items in `docs/NOT-DONE.md`.
