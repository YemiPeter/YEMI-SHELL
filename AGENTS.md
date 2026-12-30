# YEMI-Shell: instructions for the next agent

Read this first. It is the hand-over from the Claude Code sessions that built categories A to F.

## What this is

A Quickshell (QML) desktop shell and dotfiles "rice" for Hyprland and Niri on Arch. The repo root is
`~/.config`; the shell is `quickshell/` (entry `quickshell/shell.qml`). Goal: **v1.0.0**, where one
command installs everything and the shell is easy to use. Owner: Yemi Peter. Repo: `YemiPeter/YEMI-SHELL`
(`origin`). `upstream` is `YEMI-DEV`: never push there.

Read in this order: `docs/MAP.md` (the plan by category A to K), `docs/NOT-DONE.md` (everything still open
and every find so far), `docs/FEATURES.md` (the redesign plan for after v1), `docs/FLAGS.md` (all 86 settings),
`docs/ISLAND-PILL.md` (how the owner's island pictures are laid out), `docs/ALT-SWITCHER.md` and `quickshell/tests/README.md`.

## Where we are

- **Done, merged and pushed (main = `d11ad53`):** A Core, B Theme, C Top bar, D Centre pill, E Wallpaper,
  F Window switching (Alt+Tab).
- **Also done (local, not pushed unless the owner said so):** G Lock/login/session, H Terminal & shell env, I Installer.
- **On hold for the owner's design:** J Welcome dashboard, K Doctor (do not start them). Then the redesign in `docs/FEATURES.md` (four selectable bar designs, launcher from the owner's
  own repos, desktop widgets, music panel as a widget, more pill features). Do not start the redesign
  before K is done.
- G in short (details in `docs/MAP.md`): pin the qylock lockscreen theme to a commit/tag; add the custom
  SDDM theme (manifest entry, install step, `/etc/sddm.conf.d/` config, colours from the theme engine).
  The SDDM theme git URL and name are **not known yet: ask the owner**. Same for the custom ASCII script
  and the fastfetch image locations (listed in `docs/NOT-DONE.md` under "Inputs needed").

## How the owner wants to work (standing rules)

1. **One category at a time, in order, with a short report after each** and a question before starting the
   next. Plain, simple language: the owner reads summaries, not diffs.
2. **Every new find goes into `docs/NOT-DONE.md`** ("New finds" section) as you go, with the evidence.
3. Commit small, one topic per commit, message style `type(area): summary (CAT)`, e.g.
   `fix(altswitcher): ... (F)`.
4. **Ask before anything outward-facing or system-changing:** `git push`, tags, `pacman`/`paru`/`sudo`,
   enabling services, rebuilding packages, anything that repaints the owner's live desktop or moves their
   windows or cursor. The owner approved one push so far; a new push needs a new OK. You cannot type the
   sudo password: give the owner the exact command and wait.
5. Say plainly when something is unverified or went wrong. Report regressions you cause, then fix them.

## Working copy and git

- The main checkout `~/.config` is the owner's **live** config and has about 14 **uncommitted local edits**
  (`install.sh`, `kitty`, `fish`, `gtk-*`, `hypr/modules/*`, `btop`, `fastfetch`, `ghostty`...). They are the
  owner's: never commit, revert or stash them, and do not run `git add -A` there. Decide with the owner
  whether they belong in the repo (open item in `docs/NOT-DONE.md`).
- Do work on a branch or worktree and fast-forward `main` with `git merge --ff-only` (it works because
  the dirty files do not overlap). The previous sessions used a worktree branch
  `claude/shell-project-blueprint-11f86e`.

## Running and verifying the shell

- Start/restart: `bash ~/.config/quickshell/scripts/reload-shell.sh` (stops it and relaunches via
  `start-shell.sh`, which starts `systemd/user/yemi-shell.service`: systemd restarts the shell after a crash). Log: `qs -p ~/.config/quickshell/shell.qml log`.
- **Hot reload hides load errors**: if a changed file fails to compile, Quickshell keeps running the old
  one. After any change that adds or renames QML files, do a **full restart** and grep the log for
  `is not a type|ReferenceError|TypeError|Cannot`. (This bit us in F: files loaded through a `Loader` need a
  `qmldir` listing their sibling types; see `quickshell/modules/altswitcher/qmldir`.)
- IPC: `qs ipc -p ~/.config/quickshell/shell.qml call <target> <fn>`. Targets are in `quickshell/Ipc.qml`
  (`pill`, `altSwitcher`, `music`...). Handy: `call pill peek eDP-1` pins the pill open,
  `call pill hide`, `call altSwitcher open|close`.
- Visual checks: `grim` screenshots before and after a change. The owner is often at the machine: do not
  steal focus or move their cursor.
- Quickshell was rebuilt on 2026-12-16 (0.3.2.r11 against Qt 6.12.1). Some earlier crashes came from a Qt
  mismatch, but hot reloads after a merge still crash it (see `docs/NOT-DONE.md`): stop the shell before
  merging, or restart right after. If the shell dies again, check `~/.cache/quickshell/crashes/*/report.txt`. Quickshell refuses to
  relaunch a process that crashes within 10 s of starting; `yemi-shell.service` (systemd) restarts it then.
- Settings live in `~/.local/state/quickshell/flags.json`. New settings must be declared in
  `quickshell/singletons/Flags.qml` and `docs/FLAGS.md`. The shell and the Settings window share the file: each takes the other's
  changes in setting by setting and leaves the settings it does not know alone (`singletons/flagsfile.js`).

## Tests (run before every commit)

```bash
python3 -m unittest discover -s quickshell/tests -v     # 1 expected failure: dark-vs-light check (category G backlog)
node --test 'quickshell/tests/js/*.test.js'              # 626 tests
bash quickshell/tests/qml/players-pick.sh                # runs a real Quickshell with fake players
bash quickshell/tests/qml/island-load.sh                 # island views load against fakes
bash quickshell/tests/qml/island-adapters.sh             # island adapters against fakes of our services
bash quickshell/tests/qml/island-stats.sh                # island stats against the real SystemUsage
bash quickshell/tests/qml/brightness-read.sh             # real Brightness service reads the backlight
bash quickshell/tests/qml/capslights.sh              # caps-lock lights: pretend keyboards pulled out and plugged in
bash quickshell/tests/qml/bar-style-startup.sh          # no pill flash at start-up in island style
bash quickshell/tests/qml/launcher-adapters.sh          # island launcher state and wallpapers on Walls
bash quickshell/tests/qml/launcher-load.sh              # island launcher window and pages load
bash quickshell/tests/qml/launcher.sh                   # the launcher of the island and Mac styles (docs/LAUNCHER.md): 45 pretend apps, pages, keys, search, presses
bash quickshell/tests/qml/dock-load.sh                  # island dock shelf and its hover wave
bash quickshell/tests/qml/qi-foundation.sh              # YEMI SHELL layer (qi/): motion, theme, settings, glass
                                                         #   (needs the native plugin: qi/tools/build-native.sh)
bash quickshell/tests/qml/qi-services.sh                # qi services use ours (player, night light, keep awake...)
bash quickshell/tests/qml/qi-island.sh                  # YEMI SHELL notch as the island: dashboard, keys, notifications
bash quickshell/tests/qml/qi-settings.sh                # Settings window (qi-settings.qml): pages load, backend refuses system changes
bash quickshell/tests/qml/qi-rosa.sh                    # Rosa's island: every rosa/shelf file compiles, brightness bridge, no Jarvis
bash quickshell/tests/qml/qi-all.sh                     # every QML file in qi/ compiles (the Mac desktop style)
bash quickshell/tests/qml/flags-shared.sh               # flags.json shared by two programs: quick changes stay, the other's arrive, unknown settings are kept
bash quickshell/tests/qml/notchhome.sh                 # rosa's NotchBar-style Home (docs/ISLAND-DASHBOARD.md): top row parts load
bash quickshell/tests/qml/notchosd.sh                  # volume/brightness changed on the island: the bar at the screen's edge follows the finger (pretend, slow screen), nothing on the island afterwards; who shows a change; the sun, the moon, the speaker
bash quickshell/tests/qml/notchpower.sh                # when the battery speaks and what the island says: plugged, out (only the percentage), full, the levels picked in Settings, once each
bash quickshell/tests/qml/notchflip.sh                 # charging and low battery flip in on the real closed island, notch and capsule: the four flips frame by frame, 5 %, press, dashboard, no movement
bash quickshell/tests/qml/notchbt.sh                   # what the island says about a Bluetooth device: device, status, battery, earbud parts, its icon
bash quickshell/tests/qml/notchwifi.sh                 # what the island says about Wi-Fi: joined, switched, lost, no internet, sign-in, weak, VPN
bash quickshell/tests/qml/notchtune.sh                 # music on the real closed island (pretend player), notch and capsule: the bot's eyes become the bars, it opens and says what plays, next, pause, long names, the volume, battery, timer and dashboard over it, no movement
bash quickshell/tests/qml/notchlining.sh               # the light round the island after a message, on the real closed island, notch and capsule; volume and brightness: keys and bar on the island, the island's own cards on the side bar
bash quickshell/tests/qml/notchlevel.sh                # volume and brightness on the real closed island, notch and capsule: the straw and, to save power, the toss; up, down, held, muted, over 100 %, everything over everything, clock, no bot, no movement
bash quickshell/tests/qml/notchdesk.sh                 # the bot changes the workspace on the real closed island, notch and capsule: the four tricks forward and back, quickly on, a message, battery or dashboard over it, clock, long name, no movement
bash quickshell/tests/qml/notchwidgets.sh              # island widget strip: default cards, edit (remove, move), add, saved list, own tab row
bash quickshell/tests/qml/extensions.sh                # island Extensions: 26 icons, tools open under the row, stopwatch, timer, alarm, notes, DND levels and Game mode (stand-in tools), clipboard page
bash quickshell/tests/qml/notchweather.sh              # island Weather (layout C): now, hours, four tiles, the week, rain streaks, no-data dashes
bash quickshell/tests/qml/powersaver.sh                # low battery safety net (pretend battery, never the real mode), a tap opens Home
bash quickshell/tests/qml/notchnotif.sh                # island Notifications: B (apps, open a row, empty), C (stacks spread and fold), one Do Not Disturb
bash quickshell/tests/qml/notchtray.sh                 # island File tray: real backend in a throwaway home, B default, pick, pin, A and C looks, remove
bash quickshell/tests/qml/notchsound.sh                # island Sound sources: real Pipewire, read-only; B default, apps, mics, boost, A and C looks
bash quickshell/tests/qml/notchclip.sh                 # island Clipboard: board (pinned + tiles) by default, filters, search, Copied, the row look
bash quickshell/tests/qml/notchcamera.sh               # island Camera mirror: real camera kept off; closed, open, keys, Stop, hiding turns it off
bash quickshell/tests/qml/notchstorage.sh              # island Storage: throwaway home, disk numbers, folders by size, Clean up and Apps panels open
bash quickshell/tests/qml/notchai.sh                   # island AI page: sample Claude usage + agent sessions in a throwaway home; A default, B, C, the agent row
bash quickshell/tests/qml/notchcontrols.sh           # island Display, Volume and Power cards: stand-ins only (nothing real runs); horizon/wave default, dial, faders; Power tiles, hold to confirm
bash quickshell/tests/qml/notchrest.sh               # the battery on the resting island (and the bar's date and time): four clocks, normal, low, charging, none
bash quickshell/tests/qml/heat.sh                    # services/Heat.qml with pretend sensors: hot after three readings, cools, fan, preview
bash quickshell/tests/qml/waiting.sh                 # the waiting-notifications symbol comes, leaves by itself, comes back counting them all (stand-in list)
bash quickshell/tests/qml/justdone.sh                # what finished a moment ago (a press on the island opens it), with stand-in timers
bash quickshell/tests/qml/notchnet.sh                  # island Wi-Fi and Bluetooth cards (stand-ins only): radar default, list, glow; device default, list, tiles; join, forget, pair
bash quickshell/tests/qml/settingslook.sh              # the one look's shared parts (Choice, Toggle, Section), the Settings frame in look A, pages left as they are
bash quickshell/tests/qml/barpage.sh                   # Settings → Menu Bar in the real window: every switch, every row and the page behind it, Back, search, the "Bar & Island" section of the sidebar, the island's Face page, the other styles
bash quickshell/tests/qml/chooseisland.sh              # Settings → Dynamic Island card 2 (stand-in island settings): shape tiles, resting look, material, open size, other screens
bash quickshell/tests/qml/islanddesigns.sh             # Settings → Dynamic Island → Island designs: 13 lines, every design draws, a pick writes its setting, still when closed
bash quickshell/tests/qml/islandpage.sh                # Settings → Dynamic Island, the rest: General, Pop-ups, Battery and timer, Calls, open-island cards, Animations, Advanced
bash quickshell/tests/qml/reminders.sh                 # calendar reminders with pretend events: one that is due fires once, a restart does not repeat it, snooze is kept
bash quickshell/tests/qml/carddesigns.sh               # the island's edit key (corner) and the row of layouts it opens; needs carddesigns.js to match each card
bash quickshell/tests/qml/notchlive.sh                 # island Live activities: list (open a row, Back) by default, big card + small cards, empty
bash quickshell/tests/qml/notchawake.sh                # island Stay awake: ruler (default), dial, cup; picks restart it; today counter (stand-in idle switch)
bash quickshell/tests/qml/notifpop.sh                  # a notification arriving on the island: drop card (default), glance, stack; banners off
bash quickshell/tests/qml/bartime.sh                   # Mac style: date and time on the bar or the island, never both; the date opens the island's Calendar; nothing of the old bar is back
bash quickshell/tests/qml/notchface.sh                 # the island's face on the real resting island (pretend music, call, heat, timer): all 28 expressions, reacts then makes way, looks at the controls, gives way to the clock or battery
bash quickshell/tests/qml/barapps.sh                   # the open apps on the bar's left side (pretend apps): in use, names, too many, each switch; the real list is only read
bash quickshell/tests/qml/barbutton.sh                 # the bar's controls button: bouncy Wi-Fi and Bluetooth icons (connect, weak, off, earbuds, headset), its battery with and without the number, charging, no movement, every background
bash quickshell/tests/qml/barspeaks.sh                 # the controls button says what changed (pretend devices, network, battery) beside the real island: the sliding words, order, presses, who says it
bash quickshell/tests/qml/barbell.sh                   # the bell beside the date (pretend messages, real list): rings with the preview, 1, 2, 3, 99+, Do not disturb, muted, read, gone
bash quickshell/tests/qml/barboard.sh                  # the board under the date (pretend messages and events, real list; no real app can start): calendar, stacks, reply, open, dismiss, clear, new ones while it is open, never too high
bash quickshell/tests/qml/drawer.sh                    # the drawer the controls button and the date pull out: joined to the button, order, height, switching, every date design, no movement
bash quickshell/tests/qml/barnet.sh                    # the bar's Wi-Fi and Bluetooth cards (stand-ins only): search, stop, forget with two presses, saved networks, long lists
bash quickshell/tests/qml/wifijoin.sh                  # a Wi-Fi password typed on the bar's card, through the real Network service and Quickshell, to a pretend NetworkManager on a private bus
bash quickshell/tests/qml/barpanel.sh                  # the bar's controls panel (stand-ins only): both pages, long press, all eight cards, Power held to the end or not, buttons hidden in Settings, no movement
bash quickshell/tests/qml/notchsize.sh                 # the exact size of the closed island (qi/yemi/notchsize/size.js): the real window, every look, notch and capsule, two screens; and that it stands still: the outline on every frame
bash quickshell/tests/qml/notchshape.sh                # from notch to capsule and back, and the capsule growing for a message: measured in pictures, frame by frame (needs PIL); no movement
bash quickshell/tests/qml/desktopparts.sh              # what stayed of the old launcher (wallpaper layer, clipboard record) and the desktop without widgets, real windows on an invisible screen
bash quickshell/tests/qml/notchshow.sh                 # the 38 designs of the closed island on the real one, notch and capsule: each comes, says its words, its keys, leaves; the order, a message over a timer, no movement (8 windows at once: run it alone; PART=d1|d2|d3|rules, ONLY=notch)
bash quickshell/tests/qml/notchevents.sh               # island pop-ups: pills (copied, caps, layout, workspace, output, DND) and cards (call, timer, record, command, device, weather)
```

The island's greys come from `quickshell/singletons/IslandTint.qml` (Flags.islandMaterial: solid or dynamic, the
wallpaper-tinted one); island QML reads `QsSingletons.IslandTint.pill`, `.well`, `.track`, `.cardTop`... not the fixed
`islandstyle.js` greys. Tests use a solid stand-in in `tests/qml/fakes/singletons/`.

Pure logic is kept in plain `.js` libraries (`modules/pill/lib/`, `modules/altswitcher/altwindows.js`) so it
can be tested with Node. New logic should follow that pattern, and new tests should be mutation-checked
(break the code, confirm the test fails).

## Key architecture (so you do not have to rediscover it)

- **The name is YEMI SHELL everywhere (owner, 2026-12-28).** What was called YEMI SHELL is renamed by `qi/tools/rename.py`
  (on screen, folders `~/.config|.local/state|.cache/yemi-shell`, window names, `YEMI_SHELL_*`, the plugin `YemiShell.Render`;
  the desktop style's value is `mac`). `qi-yemi.py` runs it first, so run that after any import. Only the credits keep the
  old name (GPL-3.0: file headers, `qi/NOTICE`, licences). `tests/test_names.py` checks it.
- **Tests never use the real home:** every `tests/qml/*.sh` sources `throwaway-home.inc` right after making `$tmp`.

- **One look for the whole shell (2026-12-26):** `singletons/Look.qml` holds the colours, corners and shadows every
  surface uses (its surfaces come from `IslandTint`, so the island material changes them all), and `quickshell/look/`
  holds the shared parts that read only from it (Card, Section, Choice, PickRow, Toggle, SwitchTile, LinkRow, Slider, Key). New UI on the island, in
  Settings, on the bar or the desktop uses these, never its own colours: a new material (glass) is then one change.
  The Settings window's frame (ported) is restyled through a patch in `qi/tools/qi-yemi.py` (settingslook); its pages
  are the owner's to design, so do not restyle them unasked. A Settings page shows one tidy row per feature; its designs and
  previews open on a page of their own (LinkRow, and an entry with a `parent` in qi/settingsapp/catalog.json).
  **The bar and the island are two pages** (Menu Bar, Dynamic Island) in one section of the sidebar, "Bar & Island". Merging them
  into one page was a mistake the owner had undone (2026-12-28, docs/BAR.md): a new setting goes on the page that exists for it.

- Theme pipeline: wallpaper set → `scripts/after-wall.sh` → `scripts/dominance-engine.py` →
  `~/.cache/yemi-shell/colors.json` → `scripts/theme-targets.py` (a registry of targets: kitty, ghostty,
  fastfetch, hyprland borders, GTK, KDE; `--list`, `--only`). The shell reads colours through
  `quickshell/singletons/Dyn.qml`. Add new themed apps as a registry target, not a one-off script.
- Wallpapers use the external **skwd** stack (stock AUR `skwd-*-bin`; this repo only holds config + glue:
  `scripts/set-wallpaper.sh`, `skwd-wall-sync.sh`, `skwd-wall-v2/config.json`, the systemd unit).
  `scripts/wallpaper-health.sh` checks it; the shell degrades cleanly when skwd is missing.
- The pill (`quickshell/modules/pill/`) is the main UI; `Pill.qml` plus `PillHover`, `PillQuickChooser`,
  `PillQuickCount`; settings screens are the other files there. Active media player rule is in
  `services/Players.qml` (`pick()`).
- Alt+Tab: the compositor binds keys and calls `qs ipc call altSwitcher ...` (see `docs/ALT-SWITCHER.md`).
- Island bar style (`modules/island/`, `Flags.barStyle = "island"`): latto's island, floating only. Its components
  call services by latto's names; every service the shell already has is an **adapter of the same name** in
  `modules/island/services/` that reads ours (Players, Notifs, Audio, Network...). Add island features against those
  adapters, never by adding a second service. Pure logic in `modules/island/lib/*.js`. **Strict mode:** in island
  style no pill window runs at all; pill-screen keys and `qs ipc call pill ...` are routed to island tabs in
  `Ipc.qml` (`lib/keys.js`). The owner's island to-do list is `docs/ISLAND.md`.
- The Mac style's bar is the owner's own (2026-12-28, `docs/BAR.md`: what they decided and what still waits for them): `qi/yemi/bar/`,
  the open apps on the left (`services/RunningApps.qml`, shared with the first bar), one controls button, the bell and the date and time on the right. All sizes are in `bar/bar.js`; the resting
  island takes its height and place from there too. The old bar is kept, never loaded, in `quickshell/attic/old-bar/` (README there). Nothing in the shell may refer to `attic/`; `tests/qml/bartime.sh` checks it.
- The Mac style has one launcher (`modules/island/launcher`, docs/LAUNCHER.md) and no widgets panel (owner, 2026-12-28): Quickintosh's
  Spotlight and widgets are in `attic/old-launcher` and `attic/old-widgets`; `tests/test_attic.py` keeps them out, and also its
  notification side panel, AI chat window and second Alt+Tab (`old-notification-panel`, `old-ai`, `old-switcher`), Quick Note, action ring, selected-text menu and power window (`old-quick-note`,
  `old-action-ring`, `old-selection-menu`, `old-power-window`),
  and, packed for later, Stage Manager and hot corners (`stage-manager`, `hot-corners`; docs/FEATURES.md, section 8). The wallpaper layer and
  the clipboard record that sat inside Spotlight are in `qi/yemi/desktop/`.
- Keybind editing: `modules/pill/lib/binds.js` (Hyprland Lua) and `binds-niri.js` (Niri KDL). Niri rejects the
  whole config if a key combination is bound twice.
- Installer today (`install.sh`) is Arch-only and partial; the v1 plan is a `deps/manifest.toml` plus a
  rewritten installer and a doctor script (categories I and K).

## Known open items (full list in `docs/NOT-DONE.md`)

Main work from the 2026-12-22 review (details in `docs/NOT-DONE.md`, "From the full review"):
Code in `qi/` calls tools under a hard-coded `/home/yemi/.cache/yemi-qi/...` that does not exist;
the installer knows nothing of `islandd`, the native plugin, the patched Quickshell or the service.
Older open items: tray not in the bar; multi-monitor and Niri untested; installer never run on a fresh
machine; Media/Osd/Pill still carry their own copies of the player-pick rule; the AltSwitcher state machine
has no tests; ASCII script, fastfetch picture pack and SDDM theming are not in the repo yet.
