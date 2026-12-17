# Island bar: a second bar style built from latto's design

Date: 2026-12-16. Status: awaiting owner approval. Built on branch `claude/island-bar` so it can be discarded. Size: project.

## Intent and why

YEMI-Shell gets a second bar style, the **island bar**, selectable in Settings next to the existing
**pill** style. The look is the owner's reference in `~/.config/quickshell/dynamic-island` (and `dynamic-bar`, which hosts it), both
from the latto project: **a single pill at the top centre that moves and morphs**, and grows on hover into tabs (media,
notifications, stats, timers, clipboard, calendar, overview). **There are no left and right wings.** The pill style's
wings and all its bar settings belong to the pill style only and never affect the island. The owner will add more
features to the island over time to make it more mature and closer to the macOS dynamic island.

The owner wants to **use the design but not the code's plumbing**: wherever YEMI-Shell already has a bar piece or a
service, the island bar uses ours; only what we lack is taken from latto. The island code is **copied into this repo**
and owned here (decision B), not vendored from the fork.

## Goals

1. `barStyle` setting (`pill` | `island`), switchable live from Settings. `pill` stays exactly as today and stays the default.
2. Island style shows one pill per monitor at the top centre, floating just below the top edge (latto's standalone
   look: small gap, fully rounded, shadow, press animation). It reserves no desktop space. It hides in fullscreen;
   notifications may still show.
3. The island is **independent of the pill style's bar**: no left or right wings, and none of the pill bar's settings
   (`barLeftVisible`, `barRightVisible`, `barAppIcons` and so on) affect it.
4. What the wings used to carry lives inside the island instead: the compact view (clock, media, activities) and the
   expanded tabs. Our existing pieces and services (Workspaces, Network, Bluetooth, Volume, Brightness, Battery, tray) are
   reused as content inside the tabs and the quick-controls area where we have one; latto's are ported only where we lack
   one (notification history and Do Not Disturb, keep-awake, the tabs themselves).
5. All colours come from the wallpaper theme (`Dyn`), so the island recolours with the wallpaper like the pill does.
6. One owner of notifications at any time (see Constraints).

## Non-goals

- No change to the pill style, its look, or its behaviour.
- No Windows-style, macOS-style or custom bars (other items in `docs/FEATURES.md`).
- No PixelPerch features (file shelf, idle modes and so on): later phase.
- First milestone excludes the **agents chip** and the Claude Code and Codex hooks (they edit the owner's `~/.claude`
  settings and need a Go binary). They are listed as a later step. (My call.)
- The attached-notch bar (`dynamic-bar`, flush full-width) is not built. The owner wants the single moving pill.
- No wings, and no sharing of pill-bar settings with the island.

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
- The floating island reserves no space (windows may sit under it), as in latto's standalone mode. Size scales with
  `screen.height / 1080 * uiScale` like the rest of the shell.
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
  (fullscreen detection, settings, launcher, mixer, power, wallpaper, quick record) but draws no resting
  pill and reserves no strip. The island opens those surfaces through the existing IPC and a button on the island, so Settings, and with it the
  switch back to `pill`, always stays reachable. `BarWrapper` is not loaded. (Owner's decision 2026-12-17.) Notification banners in island mode come from the island, not pill toasts,
  so nothing shows twice (my call, from the plan). Volume and brightness feedback also comes from the island (latto's
  Hud), since the pill's own OSD is hidden.

Switching is live: the flag change unloads one style and loads the other. Notifications keep working across the switch
because the server (`Notifs`) is a singleton owned by neither style.

### Island content

Compact view: clock, plus media, privacy dots, timers and other live states as latto does. Expanded view: the tabs, with
quick controls (network, Bluetooth, volume, brightness, battery, tray, keep-awake, Do Not Disturb) built from our existing
pieces and services where we have them. A button on the island opens the pill's surfaces (settings, launcher and so on).
Which of our pieces fit inside a tab without their own pill state is checked first thing in the plan (a short spike); a
piece that does not fit gets a small adapter, not a rewrite.

### Settings

Two settings, both declared in `Flags.qml` and `docs/FLAGS.md`: `barStyle` (default `pill`) and, if needed by the
plan, an island-specific toggle block (for example which tabs show). Settings gets a "Bar style" choice.

### Milestones (for the plan)

1. **Shell of the island:** window, floating pill and its morph animation, compact view with clock, hover expansion, fullscreen hide,
   `IslandTheme` on `Dyn`, flag and loader. Pill unaffected.
2. **Quick controls and tray:** our pieces and services inside the expanded island, plus notification bell and
   Do Not Disturb.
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
- Whether our existing bar pieces can be placed inside the island's tabs without their own pill state is checked first
  thing in the plan (a short spike); if one cannot, it gets a small adapter, not a rewrite.

## Calls made after the builder check (mine, marked so they can be overruled)

- **Shared data:** the island reuses what the pill module already has: `Cliphist` for clipboard, `Events` and the pill
  `Calendar` for calendar data. Only Weather is ported. `Hud` is not ported in milestone 1 (our `modules/osd` keeps
  showing volume and brightness). `Downloads`, `CapsLock`, `UdevMonitor` and `Activities` are ported only when a tab or
  compact-view state in the plan needs them.
- **Scale and size:** the island scales with `screen.height / 1080 * uiScale`, like `Bar.qml`. No wings, so no clock
  anywhere but the island.
- **Existing pieces:** each piece gets a small adapter if it cannot sit inside the island. `Bar.qml` is not
  refactored, so the pill stays untouched.
- **Floating, no reserved space:** read from "single centre pill that moves" (my reading, overrule if you meant
  attached notch or want a reserved strip).
- **Tray:** a working tray inside the island is in scope; the pill and its bar are unchanged.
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
