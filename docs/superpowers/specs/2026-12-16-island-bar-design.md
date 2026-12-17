# Island bar: a second bar style built from latto's design

Date: 2026-12-16. Status: awaiting owner approval. Built on branch `claude/island-bar` so it can be discarded. Size: project.

## Intent and why

YEMI-Shell gets a second bar style, the **island bar**, selectable in Settings next to the existing
**pill** style. The look is the owner's reference in `~/.config/quickshell/dynamic-bar` (the full bar) and
`~/.config/quickshell/dynamic-island` (the island it hosts), both from the latto project: a flush, full-width top bar
with a dynamic island in the centre that grows on hover into tabs (media, notifications, stats, timers, clipboard,
calendar, overview).

The owner wants to **use the design but not the code's plumbing**: wherever YEMI-Shell already has a bar piece or a
service, the island bar uses ours; only what we lack is taken from latto. The island code is **copied into this repo**
and owned here (decision B), not vendored from the fork.

## Goals

1. `barStyle` setting (`pill` | `island`), switchable live from Settings. `pill` stays exactly as today and stays the default.
2. Island style shows: left wing, centre island, right wing, flush to the top edge, 32 logical px reserved space,
   one per monitor, hides in fullscreen (the bar and island hide together; notifications may still show).
3. Left and right wings are built from our existing bar pieces (`modules/bar/components`: Workspaces, AppIcons,
   StatusIndicators, Network, Bluetooth, Volume, Brightness, Battery) wherever we have one.
4. Pieces we lack are ported from latto: system tray (our pill `Tray.qml` is reused if it fits), notification bell with
   history and Do Not Disturb, keep-awake button, and the island's expanded tabs.
5. All colours come from the wallpaper theme (`Dyn`), so the island recolours with the wallpaper like the pill does.
6. One owner of notifications at any time (see Constraints).

## Non-goals

- No change to the pill style, its look, or its behaviour.
- No Windows-style, macOS-style or custom bars (other items in `docs/FEATURES.md`).
- No PixelPerch features (file shelf, idle modes and so on): later phase.
- First milestone excludes the **agents chip** and the Claude Code and Codex hooks (they edit the owner's `~/.claude`
  settings and need a Go binary). They are listed as a later step. (My call.)
- Floating-island presentation is not built. Only the attached notch, which is what `dynamic-bar` is.

## Anti-goals (would be a failure even if it technically works)

- The island duplicates a service we already have, so two things poll the same data or fight over one resource.
- Switching style leaves the old style running or leaves no notification popups.
- The bar repaints the owner's live desktop or moves windows during development without asking.
- Code that is not ours lands in the public repo with no source note and no licence plan (see Risks).

## Constraints

- Quickshell (QML) on Hyprland and Niri; Qt 6.12. Settings are declared in `singletons/Flags.qml` and
  `docs/FLAGS.md` or they are dropped on rewrite.
- Only one notification server can run. Ours is `modules/pill/Singletons/Notifs.qml`. The island's popups and bell read
  from it. Latto's own `Notifications` service is **not** ported.
- Hot reload hides load errors: any new QML file needs a full restart and a log grep (`AGENTS.md`).
- New pure logic goes in plain `.js` with Node tests; QML gets a load test.
- Reserved space follows the bar: 32 logical px times the screen's UI scale, matching how our bar scales (`uiScale`).
- Pushing, installing packages and restarting the live shell need the owner's OK.

## Approaches considered

| | What | Trade-off | Outcome |
|---|---|---|---|
| A. Vendored host | Installer clones the latto fork at a pinned commit; we write only glue and a `barComponent`. | Fast, small diff, easy to update. Duplicate services polling beside ours. Latto's code stays out of our repo. | Not chosen. |
| B. Own copy | Copy the island into `modules/island/` and wire it to our services from the start. | One set of services, full control, no second install. Needs a licence answer, and the port is more work before anything shows. | **Chosen by the owner.** |
| C. A then B | Start vendored, move code in later. | Two rewrites. | Not chosen. |

## Design

### Where things live

- `quickshell/modules/island/`: the ported island (window, compact and expanded views, tabs, small components) and
  `IslandBar.qml`, the bar content made of our pieces. Latto's `theme/Theme.qml` becomes a thin `IslandTheme.qml`
  that maps every token it used to `Dyn`.
- Latto services we **already have** are replaced by ours, not ported:

  | Latto service | We use |
  |---|---|
  | Media, Lyrics (media part) | `services/Players.qml` (`Players.active`) |
  | Notifications | `modules/pill/Singletons/Notifs.qml` |
  | Audio | `services/Audio.qml` |
  | Network | `services/Network.qml` |
  | Bluetooth | `services/Bluetooth.qml` |
  | Brightness | `services/Brightness.qml` |
  | Privacy | `services/Privacy.qml` |
  | Timers | `services/TimerService.qml` |
  | SystemStats, Processes | `services/SystemUsage.qml`, `SystemInfo.qml` (gaps filled by a small port) |
  | Caffeine | `services/IdleInhibitor.qml` |
  | NightLight | `services/Hyprsunset.qml` |
  | Battery | the existing `modules/bar/components/Battery.qml` source |

- Latto services we **lack** are ported into `modules/island/services/`: Clipboard (cliphist), Calendar (khal),
  Weather, Downloads, Hud, CapsLock, UdevMonitor, Activities, and the island state machine (`IslandState`).
  If a port turns out to duplicate something we have, the plan swaps it for ours instead.
- Where a latto component needs an API our service does not expose (for example the Wi-Fi list), the plan either adds
  the API to our service or ports the thin missing part; it never reintroduces a second service for the same thing.

### Loading

`shell.qml` loads exactly one style, driven by `Flags.barStyle`:

- `pill`: today's `BarWrapper` plus `PillOverlay` (unchanged).
- `island`: `modules/island` windows (one per screen) plus `PillOverlay` in **surfaces-only mode**: it keeps running
  (toasts, fullscreen detection, reserved strip, settings, launcher, mixer, power, wallpaper, OSD) but draws no resting
  pill. The island opens those surfaces through the existing IPC and a button on the island, so Settings, and with it the
  switch back to `pill`, always stays reachable. `BarWrapper` is not loaded. (Owner's decision 2026-12-17.)

Switching is live: the flag change unloads one style and loads the other. Notifications keep working across the switch
because the server (`Notifs`) is a singleton owned by neither style.

### Bar content

`IslandBar.qml` reuses the pieces named in Goal 3 inside the attached-notch layout: left wing (workspaces, app icons,
keep-awake), right wing (tray, bell, network, Bluetooth, volume, brightness, battery, clock handled by the island).
Wings hide optional labels on small screens first, as latto does. Popups that latto's bar opens (Wi-Fi, Bluetooth,
volume) are ported only if our pieces have no equivalent popup; otherwise ours are used.

### Settings

Two settings, both declared in `Flags.qml` and `docs/FLAGS.md`: `barStyle` (default `pill`) and, if needed by the
plan, an island-specific toggle block (for example which tabs show). Settings gets a "Bar style" choice.

### Milestones (for the plan)

1. **Shell of the island:** window, notch shoulders, compact view with clock, hover expansion, fullscreen hide,
   `IslandTheme` on `Dyn`, flag and loader. Pill unaffected.
2. **Bar wings:** our pieces plus tray and bell; reserved space correct.
3. **Tabs:** media, notifications, calendar, timers, stats, clipboard, overview, bound to our services.
4. **Settings and docs:** selector, `FLAGS.md`, `MAP.md` entry, `NOT-DONE.md` finds, source note.
5. **Later (not this project):** agents chip and hooks, PixelPerch features.

## Risks and open items

- **Licence.** Latto has no licence file. The owner has taken responsibility for using it as a reference: the code is
  copied in and then modified heavily, and PixelPerch's features and design values (MIT, Rust, so only ideas carry over)
  are layered on later, so the result drifts far from latto's own. We still keep a short `NOTICE` naming the source
  and commit (`9defc1e`) because it costs nothing and is honest. Asking the author for an MIT licence stays optional.
- The reference folders in `~/.config/quickshell/` are untracked in the live checkout. They stay as a reference outside
  the repo and are not committed.
- Whether our existing bar pieces can be placed inside the notch layout without their own pill state is checked first
  thing in the plan (a short spike); if one cannot, it gets a small adapter, not a rewrite.

## Calls made after the builder check (mine, marked so they can be overruled)

- **Shared data:** the island reuses what the pill module already has: `Cliphist` for clipboard, `Events` and the pill
  `Calendar` for calendar data. Only Weather is ported. `Hud` is not ported in milestone 1 (our `modules/osd` keeps
  showing volume and brightness). `Downloads`, `CapsLock`, `UdevMonitor` and `Activities` are ported only when a tab or
  compact-view state in the plan needs them.
- **Scale and size:** the island bar uses the same scale as `Bar.qml` (`screen.height / 1080 * uiScale`) so both styles
  reserve the same strip on one screen. The wings have no clock; the clock lives in the island.
- **Existing pieces:** each piece gets a small adapter if it cannot sit in the notch layout. `Bar.qml` is not
  refactored, so the pill stays untouched.
- **Tray:** a working tray in island mode is in scope; the pill and its bar are unchanged.
- **Settings:** only `barStyle` is planned. Per-tab toggles are a later step.
- **Push:** local commits only until the owner says push (standing rule in `AGENTS.md`); `NOTICE` is written in
  milestone 4 and does not block anything.

## Testing

Pure logic (island state machine, tab ordering, width maths) in `.js` with Node tests, mutation-checked. A QML test with
fake services loads the island window offscreen. After every change that adds files: full restart, grep the log for
`is not a type|ReferenceError|TypeError|Cannot`. Screenshots with `grim` before and after, asking the owner before
anything repaints their live desktop.

## Left to the builder

File names inside the module, the exact token mapping in `IslandTheme`, animation constants, the order of tab ports,
and which of the ported small components (Spinner, Sparkline, RoundedImage and similar) are kept as is.
