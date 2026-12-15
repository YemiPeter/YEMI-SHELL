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

The keybind tests also run against the repo's real `hypr/modules/binds.lua` and
`niri/config.d/70-binds.kdl`, so a change to either file that the parser can no
longer round-trip shows up as a failure.
