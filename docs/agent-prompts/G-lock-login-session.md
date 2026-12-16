# Task for the agent: category G, lock screen, login screen and session

You are continuing the YEMI-Shell project (Quickshell/QML rice for Hyprland and Niri on Arch).
**First read `AGENTS.md` at the repo root completely, then `docs/MAP.md` section G.** They define the
working rules (small commits, tests before every commit, log new finds in `docs/NOT-DONE.md`, ask before
anything system-changing). A reviewer (Claude) will check your work against this brief afterwards, so
follow it literally and report honestly.

## Goal

After this task, a **fresh install gets exactly the lock screen and login screen the owner has today**,
reproducibly: a pinned upstream plus the owner's tracked patches, with a read-only checker that says what
is wrong and how to fix it. Today it is not reproducible (facts below).

## Facts already verified (do not re-derive, but do check them against reality before relying on them)

1. The lock screen is **qylock** (`https://github.com/Darkkal44/qylock`). The running copy is a clone at
   `~/YEMI-SHELL/qylock`, HEAD `db61a972b4b23728d9944a906e70029ca8a5899d` (no tags exist upstream).
   `~/.local/share/quickshell-lockscreen` is a symlink to `~/YEMI-SHELL/qylock/quickshell-lockscreen`.
   The chosen theme is the one-line file `~/.config/qylock/theme` (tracked in this repo as `qylock/theme`,
   value `pixel-rainyroom`).
2. `install.sh` function `install_qylock()` (around line 394) does an **unpinned** `git clone --depth 1`
   of upstream, so a fresh install would get a different, unpatched lock screen.
3. The owner's checkout has **uncommitted local patches on top of that commit** (`git -C ~/YEMI-SHELL/qylock
   diff`): (a) `quickshell-lockscreen/lock.sh` rewrites the session-type detection (Wayland first, then
   loginctl fallback); (b) `quickshell-lockscreen/lock_shell.qml` makes `isWayland` also true when
   `WAYLAND_DISPLAY` is set; (c) 39 `themes/*/Main.qml` files change `keyboard.numLock = true` to `false`
   (the owner does not want NumLock forced on). It also adds `quickshell-lockscreen/themes_link` to the
   checkout's `.gitignore`, which is only needed because `install.sh` creates that symlink; do not put that
   in a patch, use `.git/info/exclude` instead.
4. `hypr/scripts/lock.sh` is a 4-line wrapper that `exec`s `~/.local/share/quickshell-lockscreen/lock.sh`.
   `hypr/hypridle.conf` uses it as `lock_cmd`. **If the target is missing the lock silently does not
   happen**, which is a security problem.
5. SDDM (login screen) is configured on this machine by three files in `/etc/sddm.conf.d/` that all set
   `[Theme] Current`: `inir-theme.conf` = `ii-pixel`, `kde_settings.conf` = `silent`, `theme.conf` =
   `pixel-night-city`. SDDM reads them in name order and the last wins, so `pixel-night-city` is active only
   because `theme.conf` sorts last. `theme.conf` is written by qylock's own `sddm.sh`; the theme directories in
   `/usr/share/sddm/themes/` are owned by no package (copied there by qylock's script). So the SDDM theme is
   **also from the qylock repo** (`themes/pixel-night-city`). Nothing about SDDM is tracked in this repo.

## Where to work

Create your own worktree and branch from `main` and work only there:

```bash
git -C ~/.config worktree add ~/.config/quickshell/.claude/worktrees/G-lock -b agent/G-lock main
```

Never edit `~/.config` itself (the owner's live config, with uncommitted edits to `install.sh` and others),
and **never modify `~/YEMI-SHELL/qylock`** (the owner's live lock screen): you may only read it
(`git -C ~/YEMI-SHELL/qylock diff`, `git ... show`, `git clone` from it into a temp dir).

## Deliverables (do them in this order, one commit each, message style `type(area): summary (G)`)

### G1. Pin qylock and track the owner's patches
- Add `qylock/PIN` (plain text, shell-sourceable `KEY=value` lines): `QYLOCK_URL=...`, `QYLOCK_COMMIT=<full sha>`.
- Add `qylock/patches/0001-session-type.patch` (the `lock.sh` + `lock_shell.qml` changes) and
  `qylock/patches/0002-numlock-off.patch` (the 39 theme files). Generate them from
  `git -C ~/YEMI-SHELL/qylock diff -- <paths>` (read-only), so they apply to the pinned commit with
  `git apply`. Exclude the `.gitignore` change.
- Add `qylock/setup.sh`, an **idempotent** script that: clones or fetches the checkout to the dir given by
  `$QYLOCK_DIR` (default `~/YEMI-SHELL/qylock` if it already is a qylock checkout, else `~/.local/share/yemi-shell/vendor/qylock`),
  checks out exactly `QYLOCK_COMMIT`, applies the patches **only if not already applied**
  (`git apply --check` / `--reverse --check` to detect), creates the `quickshell-lockscreen` symlink and
  `themes_link` as `install.sh` does today, writes the default theme file only if missing, supports
  `--dry-run`, and **refuses to overwrite a dirty checkout** (prints what is dirty and stops with a clear
  message, exit non-zero). It must work offline if the commit is already present.
- Change `install_qylock()` in `install.sh` to call `qylock/setup.sh`. **Keep the `install.sh` diff to that
  one function body, as small as possible**: the file is being rewritten in category I, and the owner has
  uncommitted edits to it in the main checkout that we must not collide with.

### G2. A lock that cannot silently fail
- `hypr/scripts/lock.sh`: if `~/.local/share/quickshell-lockscreen/lock.sh` is missing or not executable,
  send a clear `notify-send` message (if available) and a message to stderr, and exit non-zero. Keep the
  existing `pgrep -f lock_shell.qml` guard and the `WAYLAND_DISPLAY` handling exactly as they are.
- Do not add a fallback locker that is not installed, and do not call `loginctl lock-session` from the
  script (hypridle's `lock_cmd` runs this script, that would loop).

### G3. A read-only checker for the lock and login screens
- `scripts/lock-health.sh` (same style as `scripts/wallpaper-health.sh`: `ok|warn|fail` lines with a fix
  hint, `--json` option, exit 1 if any `fail`). It never needs root and **never runs sudo**; fix hints that
  need root are printed as text for the owner to run. Checks: quickshell present; the symlink resolves to a
  real `lock.sh`; the checkout is at `QYLOCK_COMMIT` and the patches are applied (warn if the checkout has
  other local changes); the theme file names a theme that exists under `themes/`; hypridle's `lock_cmd`
  points at `hypr/scripts/lock.sh`; SDDM: list every `[Theme] Current` found in `/etc/sddm.conf.d/*.conf`
  and `/etc/sddm.conf` in read order, report the effective one (last wins), **warn when more than one file
  sets it** (name the files), and warn if the effective theme directory is missing from
  `/usr/share/sddm/themes/`. Make the config roots overridable by environment variables
  (`SDDM_CONF_ROOT`, `SDDM_THEME_DIR`, `QYLOCK_DIR`, `LOCKSCREEN_LINK`) so tests can point at a fake tree.

### G4. Tests
- `quickshell/tests/test_lock_health.py` and `quickshell/tests/test_qylock_setup.py` (Python `unittest`, stdlib
  only, same stub-and-throwaway-HOME style as `test_wallpaper_health.py` / `wallpaper_env.py`; reuse that
  fixture style, do not rewrite it). Cover: healthy tree; missing symlink; wrong commit; patches not applied;
  bad theme name; two SDDM files conflicting (effective theme is the last in name order); `setup.sh`
  idempotent (run twice, second run changes nothing), refuses a dirty checkout, `--dry-run` changes nothing,
  lock.sh wrapper exits non-zero and notifies when the target is missing. For `setup.sh`, build a small fake
  "upstream" git repo in a temp dir with the same relative paths and pre-patch lines the patches expect, or
  skip with a clear message when `~/YEMI-SHELL/qylock` does not exist; do not hit the network.
- Add them to `quickshell/tests/README.md`.
- **Mutation-check every new test**: temporarily break the code, confirm the test fails, restore. Say which
  mutations you tried in your report.

### G5. Docs
- `docs/LOCK-AND-LOGIN.md`: how the lock screen works end to end (hypridle -> `hypr/scripts/lock.sh` ->
  qylock `lock.sh` -> `lock_shell.qml`, theme from `~/.config/qylock/theme`), how to change the theme, what
  the pin and patches are and how to update the pin, how SDDM is configured here and the conf.d ordering
  trap, how to run `scripts/lock-health.sh`. Plain language.
- Update `docs/MAP.md` section G (statuses) and add every new find to `docs/NOT-DONE.md` (New finds), plus
  tick what you finish. Add the open questions below to "Inputs needed" there.

## Open questions: do NOT guess, record them in `docs/NOT-DONE.md`

1. Should the SDDM theme be exactly `pixel-night-city` from the pinned qylock, or a different third-party
   theme? (The earlier note "SDDM theme git URL + name" is still unanswered.)
2. "SDDM colours from the engine": qylock themes are fixed pixel-art with their own colours; generating them
   from the wallpaper palette may not make sense. Needs the owner's decision.
3. Should `kde_settings.conf` / `inir-theme.conf` (left by other setups) be removed or ignored by the installer?

## Hard limits

- No `sudo`, no `pacman`/`paru`, no writes under `/etc`, `/usr`, no systemd changes, no network access, no
  `git push`, no tags. If something needs root, print the command for the owner and stop.
- Do not touch `~/.config` (main checkout), `~/YEMI-SHELL/qylock`, or the user's flags/state files.
- Do not restart or reload the running desktop shell, do not lock the screen for real (it would lock the
  owner out of their live session). Test everything against stubs and temp trees. If you believe a live test
  is needed, write down exactly what and why instead of doing it.
- Do not widen scope: no `install.sh` rewrite, no manifest, no zsh/bash/fish work, no theme engine changes.

## Before you say you are done

```bash
python3 -m unittest discover -s quickshell/tests -v   # all pass; 1 expected failure is the known dark/light check
node --test 'quickshell/tests/js/*.test.js'           # 56 pass
shellcheck qylock/setup.sh scripts/lock-health.sh hypr/scripts/lock.sh   # if shellcheck is installed
bash -n qylock/setup.sh scripts/lock-health.sh hypr/scripts/lock.sh
git diff main --stat                                  # only the files listed above
```

## Report format (reply with exactly this)

1. One paragraph: what now works that did not before, in plain language.
2. Commits: hash, message, files.
3. Test output summary (counts) and the mutations you tried.
4. Anything you could not do, anything you are unsure about, and any new finds you logged.
5. The exact line(s) you changed in `install.sh`.

Do not merge into `main` yourself. The reviewer will.
