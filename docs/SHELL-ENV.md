# Terminal and shell setup (bash, zsh, fish)

What the rice adds to your shells, how it gets there, and what it never touches. Code: `shell-env/` and `fish/`.

## The idea

- **One greeting script for all three shells:** `shell-env/yemi-fetch`. It runs `fastfetch` with a random picture
  from `~/Pictures/fastfetch` (change the folder with `YEMI_FETCH_IMAGES`). Before this, bash, zsh and fish each
  carried their own copy of that logic.
- **Your rc files stay yours.** `shell-env/setup.sh` adds *one* marked block to `~/.bashrc` and `~/.zshrc` that only
  sources a snippet from this repo. Nothing else in those files is read, copied or changed.
- **Plugins are downloaded, not copied.** fish's fisher, tide and nvm.fish used to sit in the repo as ~100 copied
  files. Now `fish/fish_plugins` lists them with pinned versions and `shell-env/setup-fish.sh` fetches exactly those.

## What the greeting does

`yemi-fetch` picks the first thing that works:

1. a random picture (jpg, jpeg, png, gif, webp) from the image folder, **only in a terminal that can draw images**
   (kitty, ghostty, wezterm); anywhere else it skips pictures, so you never get a screenful of escape codes;
2. the output of an ASCII-art script, if `~/.config/yemi-shell/ascii.sh` (or `$YEMI_ASCII_SCRIPT`) is executable;
3. plain `fastfetch`.

It runs once per terminal window (not in nested shells, not without a display). Type `fetch` any time to run it
again. `yemi-fetch --dry-run` prints the command instead of running it.

## Installing the wiring

```bash
bash ~/.config/shell-env/setup.sh --dry-run    # see what it would change
bash ~/.config/shell-env/setup.sh              # add the block to ~/.bashrc and ~/.zshrc
bash ~/.config/shell-env/setup.sh --remove     # take it out again
bash ~/.config/shell-env/setup-fish.sh         # fish: install the plugins, apply the tide prompt look
```

- Safe to run again; it refreshes the block in place. The first change to a file keeps a copy next to it
  (`~/.bashrc.yemi-bak`).
- `~/.zshrc` is only touched if zsh is installed or the file exists. `~/.p10k.zsh` is created from
  `shell-env/p10k.zsh` only if you have none.
- **zsh:** `shell-env/zsh.zsh` loads powerlevel10k, zsh-autosuggestions and zsh-syntax-highlighting from the distro
  packages, but only if something else (CachyOS's zsh config, your own rc) has not already loaded them. Packages
  (Arch): `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zsh-theme-powerlevel10k`.
- **bash:** `shell-env/bash.sh` adds `RICE_HOME`, the `fetch` command and the greeting. No prompt changes.

## fish

- `fish/config.fish`, `fish/conf.d/fastfetch.fish`, `fish/auto-Niri.fish` and your own functions are the tracked
  part. `fish/functions/`, `fish/completions/` and two `conf.d` files that fisher installs are **ignored by git**
  (see the block in `.gitignore`); your own functions in `fish/functions/` can still be tracked.
- `fish/fish_plugins` pins `jorgebucaran/fisher@4.4.8`, `jorgebucaran/nvm.fish@3.1.0`, `IlanCosman/tide@v6.2.1`.
  To upgrade, change the version there and run `setup-fish.sh`.
- **The prompt look.** tide keeps its settings in fish "universal variables" (`fish_variables`, not tracked).
  `fish/tide-settings.fish` is a snapshot of the current look as `set -U` lines. `setup-fish.sh` applies it the first
  time only (so your own `tide configure` is never overwritten); `--reset-prompt` applies it again. After changing the
  prompt, refresh the snapshot: `fish shell-env/dump-tide.fish > fish/tide-settings.fish`.
- First run needs git and a network connection (it clones fisher at the pinned tag, then fisher downloads the rest).

## Secrets: keep them out of the rice

Never put API keys or tokens in `shell-env/` or any tracked file. A test (`test_shell_env.py`, "NoSecrets") scans
everything git would add for GitHub, OpenAI-style, Context7, AWS, Slack tokens and private keys, and fails if it finds
one. Keep your own keys in a private file that is not in the repo, for example `~/.config/yemi-shell/secrets.env`
(mode 600) and `source` it from your own `~/.bashrc`.

## Not done yet

- **Custom ASCII script:** not found on this machine. The hook above is ready; tell me where it lives (or drop it at
  `~/.config/yemi-shell/ascii.sh`). The `ascii/*.txt` files in `~/Rice Repo Im Not In Use Of/fastfetch` come from
  someone else's repo (harilvfs/fastfetch) and were not copied.
- **Picture pack:** `~/Pictures/fastfetch` is 127 images, 79 MB, so it does not belong in git. Plan: a release asset
  the installer downloads. Needs your OK on hosting, and a check that you may redistribute the pictures.
- **Maybe-leftovers from the iNiR rice** in `fish/conf.d`: `inir-env.fish` sets `INIR_VENV` (also referenced by `niri/config.d/40-environment.kdl`, so check before removing), `inir-path.fish` adds `~/.local/bin`; `config.fish.old` (untracked).
