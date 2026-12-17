# Island Launcher and Wallpaper Picker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In the island bar style, Super+Space opens a full-screen app launcher and Super+W a full-screen wallpaper
picker, both taken from pibble and running on the shell's own services.

**Architecture:** pibble's page components (`AppsPage`, `WallpapersPage`, `WallpaperGrid`, `WallpaperCarousel`) are
copied into `quickshell/modules/island/launcher/`. They keep reading pibble's names (`LauncherState`, `Apps`,
`Wallpapers`, `Settings`, `Theme`, `Anim`, `Icons`); each name is a small local singleton. `Wallpapers` is an
adapter over the pill's `Walls` service (list + `set-wallpaper.sh`), `Theme` reads `Dyn`, `Settings` is constants.
One lean full-screen window (`LauncherWindow.qml`, written new, borrowing pibble's open/close animation and launch
code) shows **one** page: `apps` or `walls`, chosen by the key; there is no Tab between them. Search, sorting,
paging, grid moves and carousel steps are pure functions in `launcher/lib/*.js`, tested with Node.

**Tech Stack:** Quickshell 0.3.2 (QML, Qt 6.12), Hyprland, Node `node:test`, bash QML harness.

**Spec:** `docs/ISLAND.md` item 5 (decisions of 2026-12-17). Reference: pibble commit `378f540`,
`~/Rice Repo Im Not In Use Of/pibble/`.

## Global Constraints

- GPL-3.0 code from pibble: keep pibble's copyright, add `modules/island/launcher/NOTICE` (source, commit).
- Island style only. The pill is untouched. No new service where the shell has one (wallpapers come from `Walls`).
- Still images only (no `WallpaperVideoPool`, no qtmultimedia, no ffmpeg); video files are skipped in the list.
- Not ported: clock, clipboard and settings panes, power/reboot pull, custom pages, xray backdrop, matugen,
  gestures (keyboard and mouse only for now), pibble's settings store.
- Launch counts are kept in `$XDG_STATE_HOME/quickshell/island-launch-counts.json`.
- Commit style `feat(launcher): ... (island)`, attribution `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Before every commit: the full test list in `AGENTS.md` plus the new launcher tests.
- Restarting the live shell needs the owner's OK.

## Review Focus

1. **Typing then Enter launches the right app**, and Escape closes without launching.
2. **A wallpaper pick goes through `set-wallpaper.sh`** (theme pipeline runs), never a second setter.
3. **Empty cases:** no wallpapers in the folder, no app matching the search: the page shows nothing and Enter does
   nothing.
4. **Keys:** Super+Space and Super+W open their own page; pressing the same key again closes it; pressing the other
   key while one is open switches to the other.
5. **Focus:** the window takes the keyboard while open and gives it back when closed.

---

### Task 1: Pure logic (`launcher/lib/match.js`)

**Files:** create `quickshell/modules/island/launcher/lib/match.js`, `quickshell/tests/js/launcher-match.test.js`;
add `LAUNCHER` (path to `modules/island/launcher/lib`) to `tests/js/load.js`.

**Produces:** `fuzzyScore(text, query) -> number|null` (pibble `services/Apps.qml`, verbatim logic);
`sortApps(apps, counts, query) -> apps` (pibble `LauncherState.matches`: no query = by launch count then name;
query = fuzzy only, by count, score, name); `filterWalls(walls, query, style) -> walls` (pibble
`wallpaperMatches`); `gridMove(selected, count, cols, dx, dy) -> int` and `wrapStep(selected, count, dir) -> int`
(from pibble `navigate` / `moveCarousel`, bounded index only).

- [ ] Tests first, from pibble's behaviour: empty query sorts by count then name; a query that matches nothing
  returns `[]`; `gridMove` stays inside `[0, count-1]` and moves a whole row for dy; `wrapStep` wraps both ways;
  `filterWalls` keeps the natural order for the carousel style. Watch them fail, implement, mutation-check, commit.

### Task 2: Local services

**Files:** `launcher/services/{Apps,Icons,Anim,Theme,Settings,Wallpapers,LauncherState}.qml` + `qmldir`.

- `Apps`, `Icons`, `Anim`: pibble's files with `root:/` imports made relative; `Apps` saves counts to the file above
  and uses `match.js`.
- `Theme`: pibble's member names (`accent fg muted surface fontFamily fontSize ...`) from `Dyn` and the island theme.
- `Settings`: constants for every key the pages read (`appsCols appsRows wallsCols wallsRows wallpaperStyle
  animStyle preload gesturesEnabled singleClickActivate wallsVisible`).
- `Wallpapers`: adapter over the pill's `Walls`: `list` = `Walls.entries` mapped to
  `{ path, thumb, blur: "", gif, video: false }` minus video files; `apply(path)` = `Walls.apply(path)`.
- `LauncherState`: only the members the copied pages read (listed in `docs/ISLAND.md` item 5 survey), with logic
  from `match.js`; no power/reboot (`powerPull`, `rebootPull` constant 0, `promptOpen` false).
- [ ] Extend a harness `tests/qml/launcher-adapters.sh`: fake `Walls` with two images and one `.mp4`: `Wallpapers.list`
  has 2 entries; `Wallpapers.apply(p)` reaches `Walls.apply`. Fail first, then implement, commit.

### Task 3: The window

**Files:** `launcher/LauncherWindow.qml`, `launcher/LauncherRoot.qml`, copied pages.

- Full-screen `PanelWindow` (overlay layer, namespace `quickshell` so Hyprland blurs it, exclusive keyboard while
  shown), dim backdrop, search field, one page by `LauncherState.pane` (`apps` | `walls`).
- Keys: arrows move, Enter activates (launch app / apply wallpaper, then close), Escape closes.
- Open/close animation from pibble `LauncherWindow.qml` lines 427-557, trimmed to fade + scale.
- `launch(entry)` from pibble lines 583-606.
- [ ] `tests/qml/launcher-load.sh`: loads both pages against the local services offscreen, no QML errors; Enter on
  a matched app calls the launch function with that app (fake launcher). Fail first, implement, commit.

### Task 4: Keys

**Files:** `modules/island/lib/keys.js` (+ test), `Ipc.qml`, `modules/island/IslandRoot.qml`.

- `launcherPaneFor(surface)`: `launcher` -> `apps`, `wallpaper` -> `walls`, else `""` (test first).
- In island style `toggleSurface` sends those to `LauncherState.toggle(pane)`: open on that page; same page open
  -> close; other page open -> switch. `IslandRoot` loads `LauncherRoot`.
- [ ] Docs: `docs/ISLAND.md` item 5 status, `NOT-DONE.md` finds, `AGENTS.md` tests. Commit. Ask the owner to apply.
