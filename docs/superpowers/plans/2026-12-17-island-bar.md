# Island Bar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a second bar style, `island`: one floating dynamic-island pill per monitor, ported from latto and wired to YEMI-Shell's own services, switchable live against the existing `pill` style.

**Architecture:** latto's island is copied into `quickshell/modules/island/`. Its components keep calling services by
their latto names (`Media`, `Notifications`, `Audio` ...), but every service we already have is replaced by an
**adapter singleton of the same name** that reads ours (`QsServices.Players`, `Notifs`, `QsServices.Audio` ...). Only
the services we lack are ported. Pure decision logic is pulled out into `modules/island/lib/*.js` and tested with Node.
`shell.qml` loads the island windows when `Flags.barStyle === "island"`, and `PillOverlay` switches to a surfaces-only
mode (no resting pill, no reserved strip, no toasts) so settings, the launcher and the other pill surfaces still work.

**Tech Stack:** Quickshell 0.3.2 (QML, Qt 6.12), Hyprland (Niri best-effort), Node `node:test`, bash QML harness.

**Spec:** `docs/superpowers/specs/2026-12-16-island-bar-design.md`

**Reference source (read-only, never commit):** `~/.config/quickshell/dynamic-island/` (latto commit `9defc1e`).

## Global Constraints

- Work only on branch `claude/island-bar` in this worktree. Never push, tag, install packages or `sudo`.
- `pill` stays exactly as today and stays the default: with `barStyle = "pill"` no file outside `modules/island/` may
  change pill behaviour. Do not refactor `modules/bar/Bar.qml`.
- The island has no left or right wings, and no pill-bar setting (`barLeftVisible`, `barRightVisible`, `barAppIcons`,
  `barAppIconTint`, `barShadow`) affects it.
- Floating presentation only (latto standalone): `topMargin` 8, compact height 36, reserves no desktop space.
  The attached-notch code path (`barComponent`, `NotchShoulder`, `integrated`) is deleted, not ported.
- Sizes scale by `screen.height / 1080 * Flags.uiScale`.
- One notification server: `modules/pill/Singletons/Notifs.qml`. latto's `Notifications.qml` server is not ported.
- All colours come from `singletons/Dyn.qml`.
- Only one new setting: `barStyle` (`"pill"` | `"island"`, default `"pill"`), declared in `singletons/Flags.qml` and
  `docs/FLAGS.md`.
- Not in this plan: agents chip, Claude/Codex hooks, Go reporter (`integrations/`), `Hud`, `UdevMonitor`, the
  `latto` CLI (`bin/`), latto's `install.sh`, `~/.config/latto/config.json`.
- Every commit message: `type(island): summary (island)`, ending with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Commit by path, never `git add -A`.
- Before every commit: `python3 -m unittest discover -s quickshell/tests` (1 known failure: dark-vs-light),
  `node --test 'quickshell/tests/js/*.test.js'`, `bash quickshell/tests/qml/players-pick.sh`, plus the island tests.
- Restarting the live shell repaints the owner's desktop: ask the owner before Task 8's live checks, and before any
  `reload-shell.sh` in earlier tasks. Offscreen harness runs (`tests/qml/*.sh`) need no OK.

## Review Focus

1. **Switching back.** In island mode the owner must still reach Settings → Bar style. Expected: the island's settings
   button and `qs ipc call settings toggle` both open Settings. Test: Task 7 step "settings reachable".
2. **Double notifications.** With `barStyle = "island"`, one notification shows once (island banner), never also as a
   pill toast; with `pill`, never as a banner. Test: `island-notify.test.js` `bannerFor` cases plus Task 8 live check.
3. **Do Not Disturb parity.** DND toggled in the island equals `Flags.dnd` (the pill's toggle), both ways; critical
   notifications still banner when `dndAllowCritical` is true. Test: `island-notify.test.js`.
4. **Fullscreen.** A fullscreen window hides the island (only banners pass) and the island takes no input while hidden.
   Test: `island-mode.test.js` fullscreen cases plus Task 8 live check.
5. **No player / no battery / no Wi-Fi device.** Adapters must give `false`/`""`/`0`/`[]`, never `undefined` errors,
   when `Players.active` is null, the laptop has no battery, or there is no Wi-Fi device. Test: `island-adapters.sh`.

---

## File Structure

```
quickshell/modules/island/
  NOTICE                    source note: latto, github.com/Fadilix/latto, fork YemiPeter/latto-repurpose-, 9defc1e
  qmldir                    IslandWindow, IslandRoot
  IslandRoot.qml            Variants over screens, background-service list (replaces latto shell.qml)
  IslandWindow.qml          ported, floating-only
  components/  components/tabs/   ported as-is apart from removals named in tasks; add a qmldir listing siblings
  theme/Theme.qml + qmldir  latto token names, values from Dyn
  lib/style.js mode.js notify.js  pure logic (Node-tested)
  services/qmldir           same singleton names as latto's qmldir minus Hud
  services/  adapters:  Media Audio Brightness Battery Privacy Caffeine NightLight Bluetooth Network
                        Notifications Clipboard Calendar SystemStats Settings Claude(stub)
             ported:    Activities IslandState Timers Lyrics Weather Downloads CapsLock Processes
             (+ services/scripts/ cpu-sample.sh cpu-temp.sh top-memory.sh only if Processes still needs them)
quickshell/tests/js/island-*.test.js, tests/js/load.js (add ISLAND path)
quickshell/tests/qml/island-adapters.sh, island-load.sh
Modify: quickshell/shell.qml, singletons/Flags.qml, modules/pill/PillOverlay.qml, modules/pill/Pill.qml,
        modules/pill/BarPills.qml, docs/FLAGS.md, docs/MAP.md, docs/NOT-DONE.md, docs/FEATURES.md
```

Note on "our existing bar pieces" (spec Goal 4): the island reuses our **services** through the adapters, not the
`modules/bar/components` widgets, because those widgets carry pill-bar sizing and settings that the owner said must not
reach the island. latto's tabs already draw the controls; they now show our data.

---

### Task 1: `barStyle` setting and surfaces-only pill

**Files:**
- Create: `quickshell/modules/island/lib/style.js`, `quickshell/tests/js/island-style.test.js`
- Modify: `quickshell/tests/js/load.js`, `quickshell/singletons/Flags.qml`, `quickshell/modules/pill/PillOverlay.qml`,
  `quickshell/modules/pill/Pill.qml`, `docs/FLAGS.md`

**Interfaces:**
- Produces: `normalizeBarStyle(v: any) -> "pill"|"island"`; `Flags.barStyle: string`;
  `load.js` exports `ISLAND` (path to `modules/island/lib`);
  `PillOverlay`: `readonly property bool surfacesOnly: QsSingletons.Flags.barStyle === "island"`;
  `Pill.qml`: `property bool toastsEnabled: true`.

- [ ] **Step 1: Write the failing test** `island-style.test.js`:

```js
test("normalizeBarStyle accepts the two styles and falls back to pill", () => {
    assert.equal(S.normalizeBarStyle("island"), "island");
    assert.equal(S.normalizeBarStyle("pill"), "pill");
    for (const v of [undefined, null, "", "Island", "notch", 1]) assert.equal(S.normalizeBarStyle(v), "pill");
});
```
- [ ] **Step 2:** `node --test quickshell/tests/js/island-style.test.js` → FAIL (file missing).
- [ ] **Step 3:** Implement `style.js` (exact, case-sensitive match), add `ISLAND` to `load.js`.
- [ ] **Step 4:** Run → PASS. Mutation check: make it case-insensitive, confirm `"Island"` case fails, revert.
- [ ] **Step 5: Flag.** Add `barStyle` to `Flags.qml` next to the other `bar*` keys (alias + adapter
  `property string barStyle: "pill"`), following `barShadow`. Row in `docs/FLAGS.md` bar block:
  `| \`barStyle\` | string | \`"pill"\` | Bar style: \`pill\` (default) or \`island\` (floating dynamic island). | shell.qml<br>modules/pill/PillOverlay.qml<br>modules/pill/BarPills.qml |`
- [ ] **Step 6: Surfaces-only.** In `PillOverlay.qml`, when `surfacesOnly`: `reserve.implicitHeight` is 0;
  the pill is invisible and the mask is `hiddenRegion` while `!surfaceOpen`; when a surface opens, behave exactly as
  today. Pass `toastsEnabled: !root.surfacesOnly` to `Pill`; in `Pill.qml` gate `toastActive` and the `Toast` on
  `toastsEnabled`. With `barStyle = "pill"` every binding must evaluate to today's value.
- [ ] **Step 7:** Run the full test set (Global Constraints). Commit
  `feat(island): barStyle setting and surfaces-only pill (island)`.

### Task 2: Copy the island in, floating-only, themed from Dyn

**Files:**
- Create: everything under `quickshell/modules/island/` copied from the reference except `bin/`, `demo/`,
  `integrations/`, `install.sh`, `README.md`, `config.example.json`, `shell.qml`, `components/NotchShoulder.qml`,
  `services/Hud.qml`, `services/UdevMonitor.qml`, `services/Notifications.qml`; plus `NOTICE`, `qmldir`,
  `components/qmldir`, `IslandRoot.qml`, `quickshell/tests/qml/island-load.sh`
- Modify: `quickshell/modules/island/IslandWindow.qml`, `theme/Theme.qml`

**Interfaces:**
- Produces: `IslandRoot` (Item; `Variants { model: Quickshell.screens; IslandWindow {} }`, plus
  `readonly property var background: [Lyrics, Clipboard, Caffeine, Privacy, Downloads, Timers, Bluetooth, Network,
  Calendar, Notifications, NightLight]`); `IslandWindow { required property var modelData }`;
  `Theme` keeps every latto token name.

- [ ] **Step 1:** Copy the files. Add `NOTICE` (source, fork, commit `9defc1e`, "modified for YEMI-Shell").
- [ ] **Step 2: Floating-only.** In `IslandWindow.qml` delete `barComponent`, `barColor`, `integrated`, the
  `host*` properties (use `Theme.topMargin`, `Theme.compactHeight`, `Theme.notificationWidth`), `barLoader`, both
  shoulders and their mask regions; `exclusiveZone: 0`. Every `window.integrated && ...` branch keeps its
  non-integrated value.
- [ ] **Step 3: Scale.** Add `readonly property real s: screen ? screen.height / 1080 * Flags.uiScale : 1` to
  `IslandWindow` and multiply the island geometry tokens it reads by `s`.
- [ ] **Step 4: Theme.** In `theme/Theme.qml` map: `island` ← `Dyn.surface`, `surface` ← `Dyn.surfaceContainerLow`,
  `surfaceRaised` ← `Dyn.surfaceContainerHigh`, `border` ← `Dyn.outlineVariant` at 0.4 alpha, `text` ← `Dyn.onSurface`,
  `textSecondary` ← `Dyn.onSurfaceVariant`, `textTertiary` ← `Dyn.outline`, `accent` ← `Dyn.primary`. Keep the fixed
  status colours (red, orange, yellow, green, cyan, blue, indigo) as latto has them. Delete `agentColor` and `claude`
  unless a remaining component reads them (Task 6 stubs `Claude`).
- [ ] **Step 5: qmldirs.** `components/qmldir` lists every sibling type (the Loader rule in `AGENTS.md`);
  `services/qmldir` = latto's minus `Hud` and `UdevMonitor`.
- [ ] **Step 6: Load harness.** `tests/qml/island-load.sh`: like `players-pick.sh`, copies `modules/island` to a temp
  dir beside stub `singletons/` (`Flags` with `uiScale: 1`, `dnd`, `Dyn` with the token colours) and stub
  `services/` for ours, instantiates `CompactView` and `ExpandedView` (not the window) in a `ShellRoot`, and prints
  `RESULT DONE bad=0` only if no log line matches `is not a type|ReferenceError|TypeError|Cannot`. Until Tasks 3-6
  land it runs against latto's own services; it must pass at the end of this task.
- [ ] **Step 7:** Run all tests plus `bash quickshell/tests/qml/island-load.sh` → `DONE bad=0`. Commit
  `feat(island): port the latto island, floating-only, themed from Dyn (island)`.

### Task 3: Island mode logic out of the window

**Files:**
- Create: `quickshell/modules/island/lib/mode.js`, `quickshell/tests/js/island-mode.test.js`
- Modify: `quickshell/modules/island/IslandWindow.qml`

**Interfaces:**
- Produces: `islandMode(s) -> "expanded"|"notification"|"hidden"|"media"|"claude"|"alert"|"idle"` with
  `s = { expanded: bool, fullscreen: bool, notificationQueued: bool, activityKind: string|null, mediaAlwaysShown: bool, playing: bool }`.
  `fullscreen` is already gated by `Settings.hideInFullscreen`. Precedence copied from the reference
  `IslandWindow.qml` `mode` binding and `modeFor()`: expanded first; then fullscreen → `notification` if one is
  queued else `hidden`; then `activityKind` (`notification`→`notification`, `nowPlaying`→`media`, `claude`→`claude`,
  anything else → `alert`); else `media` when `mediaAlwaysShown && playing`, otherwise `idle`.
- Fullscreen detection: latto reads `Hyprland.monitorFor(...).activeWorkspace.hasFullscreen` (Hyprland only). Keep it;
  Niri fullscreen is a NOT-DONE find (Niri is best-effort).

- [ ] **Step 1: Write the failing tests:**

```js
const base = { expanded: false, fullscreen: false, notificationQueued: false, activityKind: null, mediaAlwaysShown: false, playing: false };
const m = o => M.islandMode({ ...base, ...o });
test("expanded wins, even in fullscreen", () => {
    assert.equal(m({ expanded: true, fullscreen: true }), "expanded");
});
test("fullscreen hides the island; only a queued notification passes", () => {
    assert.equal(m({ fullscreen: true }), "hidden");
    assert.equal(m({ fullscreen: true, activityKind: "alert", playing: true, mediaAlwaysShown: true }), "hidden");
    assert.equal(m({ fullscreen: true, notificationQueued: true }), "notification");
});
test("activity kinds", () => {
    assert.equal(m({ activityKind: "notification" }), "notification");
    assert.equal(m({ activityKind: "nowPlaying" }), "media");
    assert.equal(m({ activityKind: "claude" }), "claude");
    assert.equal(m({ activityKind: "volume" }), "alert");
});
test("idle and media", () => {
    assert.equal(m({}), "idle");
    assert.equal(m({ playing: true }), "idle");
    assert.equal(m({ playing: true, mediaAlwaysShown: true }), "media");
});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement; bind `IslandWindow.mode` to `M.islandMode({...})` via
  `import "lib/mode.js" as M`. **Step 4:** Run → PASS; mutation-check by swapping two branches. Run `island-load.sh`.
- [ ] **Step 5:** Commit `refactor(island): mode decision in a tested js library (island)`.

### Task 4: Simple adapters (media, audio, brightness, battery, privacy, keep-awake, night light)

**Files:**
- Modify (replace body, keep latto's file name): `modules/island/services/{Media,Audio,Brightness,Battery,Privacy,Caffeine,NightLight}.qml`
- Create: `quickshell/tests/qml/island-adapters.sh`

**Interfaces** (each adapter is a `Singleton` exposing exactly the members latto's components use):

| Adapter | Members | Backed by |
|---|---|---|
| Media | `player playing title artist album art length position progress source shuffle shuffleSupported toggle() next() previous() seek(s) toggleShuffle()` | `QsServices.Players.active` (MprisPlayer); `source` = player identity |
| Audio | `volume muted hasMicrophone microphoneMuted setVolume(v) toggleMicrophone()` | `QsServices.Audio` (`volume`, `muted`, `source`, `sourceMuted`, `setVolume`, `toggleSourceMute`) |
| Brightness | `available level set(v)` | `QsServices.Brightness` (`level`, `setBrightness`) |
| Battery | `available charging percent status` | pill `Singletons/Battery` (`present`, `charging`, `pct`, `stateLabel`) |
| Privacy | `microphone camera recording` | `QsServices.Privacy` (`micActive`, `screenSharing`); `camera` false until we have a source (NOT-DONE find) |
| Caffeine | `active toggle()` | `QsServices.IdleInhibitor` (`inhibited`, `enableInhibitor`, `disableInhibitor`) |
| NightLight | `active toggle()` | `QsServices.Hyprsunset` (`enabled`, `requested`) |

- [ ] **Step 1: Write the failing harness** `island-adapters.sh` (pattern of `players-pick.sh`): copies the adapters
  next to fake `QsServices` singletons, sets fakes to (a) a playing player "Spotify" titled "Song", volume 0.4,
  (b) no player, no battery (`present: false`), then prints a RESULT line per check:
  `Media.playing === true`, `Media.title === "Song"`, `Audio.volume === 0.4` for (a);
  `Media.playing === false`, `Media.title === ""`, `Media.art === ""`, `Battery.available === false`,
  `Battery.percent === 0` for (b), with no `TypeError` in the log. Ends `RESULT DONE bad=N`.
- [ ] **Step 2:** Run → FAIL (latto's real services). **Step 3:** Write the seven adapters; null-safe on every path.
- [ ] **Step 4:** Run → `DONE bad=0`; mutation-check by dropping one null guard. Run `island-load.sh`.
- [ ] **Step 5:** Commit `feat(island): media, audio, power and privacy from our services (island)`.

### Task 5: Notifications through our one server

**Files:**
- Create: `modules/island/lib/notify.js`, `quickshell/tests/js/island-notify.test.js`
- Modify: `modules/island/services/Notifications.qml` (new adapter file; the latto server was not copied),
  `modules/island/services/Activities.qml` only if it needs a hook

**Interfaces:**
- Consumes: `Notifs.tracked`, `Notifs.history`, `Notifs.count`, `Notifs.silent`, `Notifs.toggleSilent()`,
  `Notifs.dismissEntry(e)`, `Notifs.activateEntry(e)`, `Notifs.clearAll()`, `Notifs.popups`; `Flags.dnd`.
- Produces: adapter members `history count doNotDisturb setDoNotDisturb(on) toggleDoNotDisturb() isCritical(n)
  defaultAction(n) buttonActions(n) plainText(s) age(n) activate(n) clearAll()`;
  `bannerFor(n: {urgency: "low"|"normal"|"critical"}, o: {dnd: bool, allowCritical: bool}) -> bool`.

- [ ] **Step 1: Write the failing tests:**

```js
test("bannerFor: DND silences everything but critical-when-allowed", () => {
    assert.equal(N.bannerFor({ urgency: "normal" }, { dnd: false, allowCritical: true }), true);
    assert.equal(N.bannerFor({ urgency: "normal" }, { dnd: true, allowCritical: true }), false);
    assert.equal(N.bannerFor({ urgency: "critical" }, { dnd: true, allowCritical: true }), true);
    assert.equal(N.bannerFor({ urgency: "critical" }, { dnd: true, allowCritical: false }), false);
    assert.equal(N.bannerFor({ urgency: "low" }, { dnd: false, allowCritical: false }), true);
});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement `notify.js`; the adapter's `doNotDisturb` is `Flags.dnd` and
  `setDoNotDisturb` writes `Flags.dnd` (so the pill's toggle and the island's are one). On each new entry in
  `Notifs.popups` while `Flags.barStyle === "island"`, if `bannerFor(...)`, call
  `Activities.show("notification", <latto's priority>, { notification: n }, Settings.notificationDuration)` exactly as
  latto's server did. Port `age`/`plainText`/`buttonActions`/`defaultAction` bodies from latto's file.
- [ ] **Step 4:** Run → PASS; mutation-check the critical branch. Run `island-load.sh` and the full set.
- [ ] **Step 5:** Commit `feat(island): banners and history from the shell's notification server (island)`.

### Task 6: Network, Bluetooth, stats, clipboard, calendar, timers, settings, stubs

**Files:** adapters `modules/island/services/{Network,Bluetooth,SystemStats,Clipboard,Calendar,Settings,Claude}.qml`;
`Timers.qml`, `Processes.qml` edited as below; extend `island-adapters.sh`.

**Interfaces:**

| Adapter | latto members it must expose | Backed by |
|---|---|---|
| Network | `wifiEnabled networks scanning connecting connections error failedSsid portal toggleWifi() scan() connect(ssid,pw) disconnect() watch() unwatch() openPortal()` | `QsServices.Network` (`wifiEnabled networks scanning connectToNetwork disconnectFromNetwork rescanWifi toggleWifi connectionFailed`). Members ours lacks (`portal`, `openPortal`, `error`, `connecting`): add them to **our** `services/Network.qml` only if small; otherwise constant `""`/`false` and a NOT-DONE find |
| Bluetooth | `available enabled connected devices toggle()` | `QsServices.Bluetooth` (`powered connected togglePower`) + `Quickshell.Bluetooth` adapter devices |
| SystemStats | `cpu cpuHistory memory memoryHistory memoryUsedGiB memoryTotalGiB disk diskUsedGiB diskTotalGiB temperature downRate upRate downHistory` | `QsServices.SystemUsage` (`cpuPerc cpuUsageHistory memPerc memoryUsageHistory memUsed memTotal diskPerc diskUsed diskTotal cpuTemp downloadSpeed uploadSpeed networkHistory`); call `ensureRunning()` while the stats tab is shown, `stop()` after |
| Processes | `byCpu byMemory watch() unwatch()` | `QsServices.SystemUsage.topProcesses`; delete latto's scripts if unused |
| Clipboard | `items copy(i) remove(i) clear()` | pill `Singletons/Cliphist` (`entries copy remove wipe refresh`) |
| Calendar | `events` | pill `Singletons/Events` (`forDate(today)`) |
| Timers | all latto members | ported; **pomodoro** members (`pomodoro phase phaseLabel startPomodoro skipPhase focusDone`) delegate to `QsServices.TimerService` (`pomodoroRunning currentPhase start pause reset remainingSeconds countdownString`); timer and stopwatch stay latto's own (we have none) |
| Settings | every key latto reads (list in the reference `services/Settings.qml`) | constants with latto's defaults; no config file. `hideInFullscreen: true`, `hoverToExpand: true`, `notificationsEnabled: true`, `dndAllowCritical: true`, `claudeActivity: false`, `agentActivity: false`, `tabs`: latto default minus none |
| Claude | `count current elapsedText(ms) tokensText(n)` | stub: `0`, `null`, `""`, `""` (agents come later) |

Weather, Lyrics, Downloads, CapsLock, IslandState, Activities stay latto's ports, unchanged.

- [ ] **Step 1:** Extend `island-adapters.sh`: with a fake Network having no Wi-Fi device, `Network.networks` is `[]`
  and `Network.wifiEnabled === false`; `Clipboard.items.length` equals fake `Cliphist.entries.length`;
  `Settings.hideInFullscreen === true`; `Claude.count === 0`. Run → FAIL.
- [ ] **Step 2:** Write the adapters and the Timers delegation. **Step 3:** Run → `DONE bad=0`; run `island-load.sh`
  now with only adapters (no latto service left except the ported ones listed above); full test set.
- [ ] **Step 4:** Commit `feat(island): network, bluetooth, stats, clipboard, calendar, timers on our services (island)`.

### Task 7: Load it from the shell; settings button; Bar style switch

**Files:**
- Modify: `quickshell/shell.qml`, `quickshell/modules/island/components/ExpandedView.qml` (or the overview tab),
  `quickshell/modules/pill/BarPills.qml`

**Interfaces:**
- Consumes: `IslandRoot`, `Flags.barStyle`, `normalizeBarStyle`, `QsSingletons.PillState.toggleSurface(mon, surface)`.

- [ ] **Step 1: Loading.** In `shell.qml`: `barLoader.active` is `normalizeBarStyle(Flags.barStyle) === "pill"`
  (`root.barWindow` becomes null when inactive; PillOverlay already tolerates `barWindow: null`); add
  `Loader { id: islandLoader; active: <style> === "island"; source: "modules/island/IslandRoot.qml" }`.
  `PillOverlay` Variants stay loaded in both styles.
- [ ] **Step 2: Settings button.** Add a gear `IslandButton` to the expanded view's header row that calls
  `PillState.toggleSurface(screen.name, "settings")` and closes the island (`IslandState.closeRequested()`).
- [ ] **Step 3: Selector.** In `BarPills.qml` add a `FieldRow` "Bar style" with a `SettingsSeg`
  (`{label:"Pill",value:"pill"}`, `{label:"Island",value:"island"}`), `value: Flags.barStyle`,
  `onPicked: v => Flags.barStyle = v`, following `Look.qml:514`. Hide the other bar rows while `island` is chosen.
- [ ] **Step 4: IPC.** latto's `IslandState` registers IPC target `island` (`open(tab)`, `close()`); confirm no
  clash with `Ipc.qml` targets (there is none today) and list it in `Ipc.qml`'s header comment.
- [ ] **Step 5:** Full test set plus `island-load.sh`. Settings reachable: in `island-load.sh` add a check that
  `ExpandedView` contains an item whose click calls `PillState.toggleSurface(<mon>, "settings")` (fake PillState
  records the call). Commit `feat(island): barStyle loads the island, settings button, Bar style switch (island)`.

### Task 8: Live verification on the owner's desktop (ask first)

- [ ] **Step 1:** Ask the owner for OK to restart the shell. Then `bash ~/.config/quickshell/scripts/reload-shell.sh`
  from this worktree's config (or a temporary `qs -p <worktree>/quickshell/shell.qml` after stopping the live one, as
  the owner prefers), and grep the log for `is not a type|ReferenceError|TypeError|Cannot` → none.
- [ ] **Step 2:** `grim` before. Switch to island (`Flags.barStyle`), then back to pill, then island again → no crash
  (check `~/.cache/quickshell/crashes/`), pill identical to the before-shot when back on `pill`.
- [ ] **Step 3:** Island mode checks, each with a screenshot: hover expands; media shows the playing track; `notify-send
  test` shows one island banner and no pill toast; DND toggled in the island shows in the pill settings; a fullscreen
  window hides the island and clicks reach it; the gear opens Settings; `qs ipc call settings toggle` works.
- [ ] **Step 4:** Restore the owner's original `barStyle`. Record every failure as a fix task here and in
  `docs/NOT-DONE.md`, fix, re-run.

### Task 9: Docs

- [ ] `docs/MAP.md`: new entry "Island bar style" with status and this plan's path. `docs/FEATURES.md` section 7:
  "built on branch `claude/island-bar`". `docs/NOT-DONE.md` "New finds": every gap found (camera source, Network
  members we stubbed, Niri untested, agents later, the reference folders left untracked in `~/.config/quickshell`).
  `AGENTS.md` architecture list: one line for `modules/island` and the adapter rule.
- [ ] Commit `docs(island): map, features, not-done, agents notes (island)`. Then report to the owner and ask about
  merging; never push without their OK.
