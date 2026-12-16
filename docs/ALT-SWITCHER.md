# Alt+Tab window overview (AltSwitcher)

A full-screen overlay (Hyprland and Niri) that lists every open window and lets
you cycle through them with Alt+Tab. Code: `quickshell/modules/altswitcher/`.
Settings: Settings → Panels → Alt Tab (`modules/pill/AltTab.qml`).

## How it is wired

The shell never grabs Alt+Tab itself. **The compositor binds the keys and calls
the shell over IPC**, so tapping Tab cannot fight the overlay for focus.

### Hyprland (`hypr/modules/binds.lua`)

```lua
hl.bind(alt .. " + Tab",  hl.dsp.exec_cmd("qs ipc call altSwitcher next"))
hl.bind(altS .. " + Tab", hl.dsp.exec_cmd("qs ipc call altSwitcher previous"))
-- release-triggered: commits and closes when "Advance on tap" is on
hl.bind(alt .. " + Alt_L", hl.dsp.exec_cmd("qs ipc call altSwitcher releaseCommit"),
        { release = true })
```

`alt` and `altS` are the file's `ALT` and `ALT + SHIFT` aliases. The overlay's
frosted look comes from two layer rules on the namespace `quickshell:altSwitcher`
(`blur`, `ignore_alpha 0`, and `animation fade`), in `hypr/modules/rules.lua`.
Without them the card is not frosted and the layer animates with a bounce.

### Niri (`niri/config.d/70-binds.kdl`)

```kdl
Alt+Tab repeat=false { spawn "qs" "ipc" "call" "altSwitcher" "next"; }
Alt+Shift+Tab repeat=false { spawn "qs" "ipc" "call" "altSwitcher" "previous"; }
```

Niri has no release-triggered bind here, so "Advance on tap" relies on the
overlay's own timer (below). Mod+Tab stays Niri's own overview. Niri rejects the
**whole config** if one key combination is bound twice, so do not add a second
`Alt+Tab`.

## IPC functions (`quickshell/Ipc.qml`, target `altSwitcher`)

| Call | What it does |
|---|---|
| `qs ipc call altSwitcher next` | Open (first press) or step forward |
| `qs ipc call altSwitcher previous` | Open or step backward (the least recently used window first) |
| `qs ipc call altSwitcher toggle` / `open` / `close` | Show or hide the overlay |
| `qs ipc call altSwitcher releaseCommit` | Alt released: focus the highlighted window and hide (only when "Advance on tap" is on) |

All of them do nothing when `altSwitcherEnabled` is off.

## Settings (`flags.json`, see `docs/FLAGS.md`)

| Key | Default | Meaning |
|---|---|---|
| `altSwitcherEnabled` | `true` | Master switch |
| `altSwitcherLayout` | `"grid"` | `grid` (tiles), `list` (rows with icon, name, title; can sit at the right edge), `compact` (icon strip) |
| `altSwitcherAdvanceOnTap` | `false` | Each tap focuses the highlighted window at once; the overlay hides 0.6 s after the last tap |
| `altSwitcherNoVisualUi` | `false` | Never draw the overlay: each tap just focuses the next window (implies advance on tap) |
| `altSwitcherBackgroundOpacity` | `0.72` | Card fill; on Hyprland it only applies while Look → blur is on (otherwise the card is solid) |
| `altSwitcherPanelAlignment` | `"center"` | `center` or `right` (list layout only) |
| `altSwitcherMonochromeIcons` | `false` | Tint app icons to one colour |

## How it behaves

- **Order is most recently used first.** The first window is the one you are on,
  so the first press lands on the window you came from.
- **A walk freezes the list.** Consecutive presses step through a snapshot taken
  on the first press, so the list cannot reshuffle under you. The walk ends after
  6 s with no press, when you focus a window it did not choose, or when you press
  Esc or click away.
- **Dead windows are skipped (Hyprland).** The shell's window list can keep
  windows Hyprland has already closed; the switcher asks `hyprctl -j clients` and
  hides those, so a tap never lands on a ghost.
- Keys inside the overlay: arrows move, Enter focuses, Esc closes. Moving the
  mouse onto a tile selects it; a cursor that is merely parked there does not.
- Names come from the app's desktop entry when there is one, otherwise from its
  app id (`com.anthropic.Claude` → "Claude").

## Files

| File | Role |
|---|---|
| `AltSwitcher.qml` | State, the walk, focusing, the overlay window |
| `AltGrid.qml`, `AltList.qml`, `AltStrip.qml` | The three layouts |
| `AltHoverSelect.qml` | Shared "select on real pointer movement" handler |
| `altwindows.js` | Pure logic: window rows, recency order, walk steps, labels |
| `qmldir` | Lists the types above. **Required:** `AltSwitcher.qml` is loaded through a `Loader`, and without this file Quickshell cannot see its sibling files ("AltGrid is not a type") and Alt+Tab silently stops working |

Tests: `node --test 'quickshell/tests/js/*.test.js'` covers `altwindows.js`.

## Troubleshooting

- **Nothing happens on Alt+Tab:** run `qs ipc call altSwitcher open`. If that
  works, the bind is missing or overridden; if not, check `altSwitcherEnabled`.
- **Overlay is not frosted (Hyprland):** the layer rules above are missing, or
  Look → blur is off (the card then goes solid on purpose).
- **Tab seems to skip a window:** start the shell with `QS_DEBUG=1` and look for
  `[AltSwitcher]` lines; a window listed by the shell but unknown to Hyprland is
  dropped and logged by the census.
