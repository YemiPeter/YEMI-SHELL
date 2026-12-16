# Tests

Developer tests, not needed to run the shell.

```bash
# Colour engine (Python, stdlib only): contrast and hue rules
python3 -m unittest discover -s quickshell/tests -v

# Keybind parsers and helpers (Node 20+, built-in test runner)
node --test 'quickshell/tests/js/*.test.js'
```

- `test_dominance_engine.py`: `scripts/dominance-engine.py` (palette generation).
- `js/binds.test.js`: `modules/pill/lib/binds.js` (Hyprland Lua keybinds).
- `js/binds-niri.test.js`: `modules/pill/lib/binds-niri.js` (Niri KDL keybinds).
- `js/helpers.test.js`: `keychord.js` and `fuzzy.js`.
- `test_config_backup.py`: `scripts/config-backup.sh` (settings backups).
- `test_update_scripts.py`: `scripts/check-update.sh` and `apply-update.sh` (tag-based updates).
- `test_wallpaper_health.py` and `test_set_wallpaper.py` (with the shared `wallpaper_env.py`): the wallpaper
  health check and setter, against stub skwd/systemctl in a throwaway HOME.
- `test_lock_health.py`: `quickshell/scripts/lock-health.sh` (lock/login health check) and the
  `hypr/scripts/lock.sh` wrapper (fails loudly when the lock screen is missing).
- `test_qylock_setup.py`: `qylock/setup.sh` (pin, patches, links; idempotent; refuses stray local changes),
  plus checks on the shipped pin, patches (applied to the pinned upstream files) and `install.sh`.
  Both use `qylock_env.py`, a fake upstream git repo and throwaway HOME; no network.
- `test_shell_env.py`: category H: `shell-env/yemi-fetch` (picture/ASCII/plain choice), `shell-env/setup.sh` (the
  marked block in `~/.bashrc` / `~/.zshrc`: idempotent, removable, keeps your text and file mode), the bash/zsh/fish
  snippets, the pinned fish plugins and the list of tracked fish files, `setup-fish.sh` (stub fish), and a **secret
  scan** of every file git would add. Throwaway HOME, stub programs, no network.
- `qml/players-pick.sh`: the active-player rule in `services/Players.qml`, run in a real
  Quickshell instance with fake players: `bash quickshell/tests/qml/players-pick.sh`.

The keybind tests also run against the repo's real `hypr/modules/binds.lua` and
`niri/config.d/70-binds.kdl`, so a change to either file that the parser can no
longer round-trip shows up as a failure.
