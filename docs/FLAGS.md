# flags.json reference

User settings for the shell, stored at `$XDG_STATE_HOME/quickshell/flags.json`
(default `~/.local/state/quickshell/flags.json`). Defined in
`quickshell/singletons/Flags.qml`. The shell writes this file whenever a
setting changes and takes in what another program (the Settings window, a second shell, an editor) changed in it, setting by
setting: only what is different, only values of the right kind. Settings a version does not know stay in the file
(`quickshell/singletons/flagsfile.js`).

## Schema versions

`schemaVersion` records the layout of the file. Current: **1**.

| Version | Change |
|---|---|
| 0 | Files written before versioning (no `schemaVersion` key). |
| 1 | Adds `schemaVersion`. No other change. |

On load, a file older than the current version is first copied to
`flags.json.bak-v<old>`, then upgraded one step at a time by the functions in
`Flags.migrations`, and stamped with the current version. A file newer than
the shell understands is left untouched and a warning is logged.

To change the layout: bump `currentSchema`, append one function to
`migrations` (it gets the adapter and moves old values to new keys), and add a
row to the table above. Adding a new key with a default does **not** need a
migration.

Keys are read directly from the file by shell scripts too (marked
"scripts" below). Renaming one of those also needs the script updated.

## Keys (143)

| Key | Type | Default | Meaning | Used by |
|---|---|---|---|---|
| `schemaVersion` | int | `0` | Layout version of this file. Managed by the shell; never edit by hand. | shell (Flags.qml) |
| `dnd` | bool | `false` | Do Not Disturb: silence notification popups. | modules/bar/components/StatusIndicators.qml<br>modules/pill/Mixer.qml<br>modules/pill/Pill.qml<br>modules/pill/Singletons/Notifs.qml |
| `dndLevel` | string | `"dnd"` | How much Do Not Disturb holds back while it is on: `quiet` (pop-ups show, no sound), `dnd` (only favourites and urgent ones), `game` (only urgent ones, and Game mode: no animations or blur, full power) or `silent` (nothing pops up). Back to `dnd` when it is turned off. | quickshell/qi/yemi/dnd/dndlevels.js<br>quickshell/qi/yemi/dnd/GameLevel.qml |
| `keepAwake` | bool | `false` | Keep-awake: inhibit idle lock / screen off / suspend. | modules/bar/components/StatusIndicators.qml<br>modules/pill/Mixer.qml |
| `time12h` | bool | `false` | Clock uses 12-hour format. | modules/pill/Appearance.qml<br>modules/pill/Pill.qml |
| `clockSeconds` | bool | `false` | Clock shows seconds. | modules/pill/Appearance.qml<br>modules/pill/Pill.qml |
| `paletteMode` | string | `"dynamic"` | Color source: `dynamic` (from wallpaper) or a static mode. | config/Appearance.qml<br>modules/pill/Appearance.qml<br>scripts: after-wall.sh, set-wallpaper.sh, skwd-wall-sync.sh |
| `themeStyle` | string | `"yemi"` | Visual style preset, e.g. `yemi`, `aurora`. | config/Appearance.qml<br>modules/pill/Appearance.qml |
| `systemMood` | string | `"dark"` | `dark` or `light` palette variant. | config/Appearance.qml<br>modules/pill/Appearance.qml<br>modules/pill/Singletons/Walls.qml<br>singletons/Dyn.qml<br>scripts: skwd-wall-sync.sh |
| `staticGrayscaleAccents` | bool | `false` | In static palette mode, use grayscale accents. | config/Appearance.qml |
| `uiScale` | real | `1.0` | Global UI scale multiplier. | modules/altswitcher/AltSwitcher.qml<br>modules/bar/Bar.qml<br>modules/bar/components/AppIcons.qml<br>modules/pill/Appearance.qml<br>modules/pill/PillOverlay.qml |
| `themeGtk` | bool | `true` | Theme GTK3/GTK4/libadwaita apps from the wallpaper palette (writes `gtk-*/yemi-colors.css`; off removes it). | modules/pill/Appearance.qml<br>scripts: theme-targets.py |
| `themeQt` | bool | `true` | Theme Qt/KDE apps (Dolphin, Kate, ...) from the wallpaper palette via a KDE colour scheme (`YemiAuto`); off restores stock Breeze. | modules/pill/Appearance.qml<br>scripts: theme-targets.py, apply-system-theme.sh |
| `reduceMotion` | bool | `false` | Shorten or disable animations. | modules/common/widgets/CavaVisualizer.qml<br>modules/pill/Appearance.qml<br>modules/pill/Singletons/Motion.qml |
| `manualHue` | int | `30` | Manual palette hue (0-360). Unused in code. | — |
| `manualDark` | bool | `true` | Manual palette dark variant. Unused in code. | — |
| `manualSat` | real | `0.5` | Manual palette saturation (0-1). Unused in code. | — |
| `uiFont` | string | `""` | UI font family; empty = theme default. | modules/pill/Appearance.qml<br>modules/pill/FontPicker.qml<br>singletons/Theme.qml |
| `pillOpacity` | real | `0.55` | Pill / glass surface fill opacity. | config/Appearance.qml<br>modules/common/Glass.qml<br>modules/pill/Look.qml<br>modules/pill/Pill.qml<br>singletons/Theme.qml |
| `recordCountdown` | int | `5` | Seconds of countdown before recording starts. | modules/pill/Recorder.qml<br>modules/pill/Singletons/ScreenRec.qml |
| `recordDir` | string | `""` | Recording output folder; empty = default. | modules/pill/Singletons/ScreenRec.qml |
| `recordFps` | int | `60` | Recording frame rate. | modules/pill/Singletons/ScreenRec.qml |
| `recordQuality` | string | `"high"` | Recording quality preset. | modules/pill/Singletons/ScreenRec.qml |
| `recordCursor` | bool | `true` | Draw the cursor in recordings. | modules/pill/Singletons/ScreenRec.qml |
| `recordMic` | bool | `true` | Record microphone audio. | modules/pill/Singletons/ScreenRec.qml |
| `recordDesktop` | bool | `true` | Record desktop audio. | modules/pill/Singletons/ScreenRec.qml |
| `idleLockMin` | int | `5` | Minutes idle before lock (0 = never). | modules/pill/IdleLock.qml |
| `idleScreenOffMin` | int | `6` | Minutes idle before screen off (0 = never). | modules/pill/IdleLock.qml |
| `idleSuspendMin` | int | `0` | Minutes idle before suspend (0 = never). | modules/pill/IdleLock.qml |
| `weatherCity` | string | `""` | City for the weather card; empty = auto. | modules/pill/Calendar.qml<br>modules/pill/Singletons/Weather.qml |
| `recordClearedBefore` | real | `0` | Epoch seconds; recordings older than this are hidden from the list. | modules/pill/Singletons/ScreenRec.qml |
| `altSwitcherEnabled` | bool | `true` | Enable the Alt+Tab switcher. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherAdvanceOnTap` | bool | `false` | Each Alt+Tab tap focuses the next window immediately. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherLayout` | string | `"grid"` | `grid`, `list` or `compact`. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherNoVisualUi` | bool | `false` | Cycle windows with no overlay drawn. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherBackgroundOpacity` | real | `0.72` | Switcher card fill opacity (with blur on). | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherPanelAlignment` | string | `"center"` | Card placement in list layout: `left`, `center`, `right`. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `altSwitcherMonochromeIcons` | bool | `false` | Tint app icons to the card foreground. | modules/altswitcher/AltSwitcher.qml<br>modules/pill/AltTab.qml |
| `audioSafeguard` | bool | `true` | Volume safeguard master switch (cap + jump guard). | modules/pill/MasterAudio.qml<br>services/Audio.qml |
| `audioSafeMax` | real | `1.0` | Max volume while the safeguard is on (1.0 = 100%). | modules/pill/MasterAudio.qml<br>services/Audio.qml<br>services/VolumeMonitor.qml |
| `barLeftVisible` | bool | `true` | Show the left bar pill (workspaces). | modules/bar/Bar.qml<br>modules/pill/BarPills.qml |
| `barRightVisible` | bool | `true` | Show the right bar pill (network / volume / battery). | modules/bar/Bar.qml<br>modules/pill/BarPills.qml |
| `barAppIcons` | bool | `true` | Show the open apps in the bar: the first bar's icon strip and the left side of the Mac style's bar. Settings → Menu Bar → Open apps. | modules/bar/Bar.qml<br>modules/pill/BarPills.qml<br>quickshell/qi/yemi/bar/Bar.qml |
| `barAppName` | bool | `true` | The Mac style's bar: the open app in use shows its name. Settings → Menu Bar → App name. | quickshell/qi/yemi/bar/BarApps.qml |
| `barAppIconTint` | bool | `false` | Tint bar app icons. | modules/bar/components/AppIcons.qml<br>modules/pill/BarPills.qml |
| `barShadow` | bool | `true` | Drop shadow under bar and pill (Niri only). | modules/bar/Bar.qml<br>modules/bar/components/AppIcons.qml<br>modules/pill/BarPills.qml<br>modules/pill/Pill.qml |
| `islandDockMode` | string | `"autohide"` | Island dock: `autohide` (shows at the bottom edge) or `always` (windows keep clear). | modules/island/dock/DockWindow.qml<br>modules/island/components/tabs/SettingsTab.qml |
| `islandDockMagnify` | bool | `true` | Island dock: icons swell in a wave under the cursor (macOS magnification). | modules/island/dock/DockShelf.qml<br>modules/island/components/tabs/SettingsTab.qml |
| `islandDockPinned` | list | `[]` | Island dock: pinned app ids, in dock order (right-click an icon to pin or unpin). | modules/island/dock/DockWindow.qml |
| `islandWidgets` | list | `null` | Island widget strip: its cards in order (Music, Weather, Calendar, Focus timer, Storage, Stay awake, Camera, Devices, Clipboard, Notes). Edited on the strip itself (Edit, Add); unset = the default set. | services/WidgetStrip.qml |
| `islandCalendarLook` | string | `"clean"` | Island Calendar card: the look of its month card: `clean` (Monday-first month with week numbers), `busy` (days filled by how many events), `weeks` (the month as weeks, one open), `agenda` (the next days as a timeline). The look button on the card steps through them. | quickshell/qi/yemi/notchhome/MonthCard.qml |
| `islandExtensions` | var | `null` | Island Extensions page: the order of the extension icons (keys from `qi/yemi/extensions/extensions.js`); `null` is the default order. Unknown keys are dropped and new extensions join at the end. | quickshell/qi/yemi/extensions/Extensions.qml |
| `islandNotifLook` | string | `"apps"` | Island Notifications page: `apps` (layout B: apps down the left, the chosen app's notifications on a card) or `stacks` (layout C: a card stack per app on a sliding row that spreads out on a tap). The pencil key on the open island. | quickshell/qi/yemi/notchnotif/NotchNotif.qml |
| `islandNotifPop` | string | `"drop"` | How a notification arrives on the island: `drop` (A: the notch drops into one lifted card), `glance` (B: one line that grows into the card on hover or a tap) or `stack` (C: the card with the others peeking behind, arrows and Clear all). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchnotifpop/NotifPop.qml |
| `islandFavourites` | list | `[]` | Favourite people: names (a sender or an app) whose notifications get through Do not disturb with a warm edge. The star on a notification card adds or removes the sender. | quickshell/qi/yemi/notchevents/notchevents.js |
| `islandTrayLook` | string | `"big"` | Island File tray: its look: `big` (B: the chosen file big with its keys, every file as a tile beside it), `shelf` (A: a row of lifted file cards with pills), `list` (C: a file list with the chosen file's keys and a drop well). The pencil key on the open island. | quickshell/qi/yemi/notchtray/NotchTray.qml |
| `islandSoundLook` | string | `"devices"` | Island Sound sources: its look: `devices` (B: where the sound goes, the all-sound volume and the devices, beside every app), `desk` (A: a mixing desk, one fader card per app), `list` (C: app rows that fill like bars, with Output, Microphone, Boost and Reset tiles). The pencil key on the open island. | quickshell/qi/yemi/notchsound/NotchSound.qml |
| `islandAiLook` | string | `"sessions"` | Island AI page: its look: `sessions` (A: the Claude card beside every agent's latest sessions), `agents` (B: a Claude strip over one card per agent), `today` (C: the Claude card, today's numbers and the latest sessions). The pencil key on the open island. | quickshell/qi/yemi/notchai/NotchAi.qml |
| `pomodoroFocus` | int | `25` | Pomodoro focus length in minutes (5 to 90), set from the island's Pomodoro tool. | quickshell/services/TimerService.qml |
| `pomodoroBreak` | int | `5` | Pomodoro short break in minutes (1 to 30). | quickshell/services/TimerService.qml |
| `pomodoroLongBreak` | int | `15` | Pomodoro long break in minutes (5 to 60). | quickshell/services/TimerService.qml |
| `pomodoroRounds` | int | `4` | Focus rounds before a long break (2 to 8). | quickshell/services/TimerService.qml |
| `islandAiAgent` | string | `""` | Island AI page: which agent the row of agent buttons shows: `""` (All) or an agent's key (`claude`, `opencode`, `kilo`, `goose`, `amp`, `codex`, `gemini`); an agent not on the machine shows All. Tapping the Home Claude card sets `claude`. | quickshell/qi/yemi/notchai/NotchAi.qml |
| `islandDisplayCard` | bool | `true` | Island Display card (brightness and Night light, rosa's page 13): its icon in Extensions. On by default (owner, 2026-12-26). Settings → Dynamic Island → Cards on the open island. | quickshell/qi/yemi/extensions/extensions.js |
| `islandVolumeCard` | bool | `true` | Island Volume card (volume, outputs, mic, apps playing, rosa's page 13): its icon in Extensions. On by default. Settings → Dynamic Island → Cards on the open island. | quickshell/qi/yemi/extensions/extensions.js |
| `islandPowerCard` | bool | `true` | Island Power card (rosa's page 13: Lock, Sleep, Restart, Shut down, Log out, power mode, battery): its icon in Extensions. On by default (owner, 2026-12-26). Settings → Dynamic Island → Cards on the open island. | quickshell/qi/yemi/extensions/extensions.js |
| `islandWifiCard` | bool | `true` | Island Wi-Fi card: its icon in Extensions. Settings → Dynamic Island → Cards on the open island. | quickshell/qi/yemi/extensions/extensions.js |
| `islandBluetoothCard` | bool | `true` | Island Bluetooth card: its icon in Extensions. Settings → Dynamic Island → Cards on the open island. | quickshell/qi/yemi/extensions/extensions.js |
| `islandMaterial` | string | `"dynamic"` | The island's material: `solid` (its own grey) or `dynamic` (the grey leaning toward the wallpaper's colours from the dominance theme, like the original pill). Later: `transparent`, `glass`. No button in Settings yet. | quickshell/singletons/IslandTint.qml |
| `islandRestClock` | string | `"twotone"` | The resting island's clock: `twotone` (1: bright hours, softer minutes, a blinking colon), `day` (2: the day under the time), `tiles` (3: flip-clock tiles), `light` (4: thin, 12-hour), or `off`. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/RestFace.qml |
| `islandTime` | bool | `false` | Mac style: `true` = the closed island shows the date and time and the bar's right side does not; `false` = only the bar shows them. With the resting clock `off`, or the island hidden, the bar keeps them. No effect in the Dynamic Island style (no bar). Switch: Settings → Dynamic Island → Date and time. | quickshell/singletons/Flags.qml (`islandShowsTime`) |
| `barClock` | string | `"twotone"` | The date and time on the Mac style's bar: `twotone` (one island pill, bright hours, softer minutes), `tiles` (flip-clock tiles), `light` (thin, 12-hour), `badge` (the day in a badge of the accent), `split` (a pill each), `plain` (no pill). Pictures: Settings → Menu Bar → Date and time. | quickshell/qi/yemi/barclock/BarClock.qml |
| `barClockFont` | string | `"grotesk"` | The font of `barClock` = `plain`: `grotesk` (Space Grotesk), `oxanium`, `condensed` (Roboto Condensed), `mono` (JetBrains Mono). Settings → Menu Bar → Date and time. | quickshell/qi/yemi/barclock/barclock.js |
| `barBackground` | bool | `true` | The Mac style's bar: a pill behind its controls button; `false` leaves only the icons and the battery level, as the date and time are (docs/BAR.md). Settings → Menu Bar → Background. | quickshell/qi/yemi/bar/ControlsButton.qml |
| `barControls` | bool | `true` | The bar's controls button (Wi-Fi, Bluetooth, battery), which opens the controls panel. Settings → Menu Bar → Controls. | quickshell/qi/yemi/bar/Bar.qml |
| `barBatteryPercent` | bool | `true` | The battery on the bar's controls button has its number inside; `false` shows a plain battery with its level (docs/BAR.md). Settings → Menu Bar → Battery percentage. | quickshell/qi/yemi/bar/BarBattery.qml |
| `barControlsAnimated` | bool | `true` | The controls panel has moving buttons that grow into their card; `false` brings the simple buttons and sliders. Settings → Menu Bar → Animated buttons. | quickshell/qi/yemi/barpanel/BarPanel.qml |
| `barControlsOff` | list | `[]` | The controls panel's buttons that are switched off: any of `wifi`, `bluetooth`, `display`, `volume`, `awake`, `quiet`, `battery`. Settings → Menu Bar → Buttons. | quickshell/qi/yemi/barpanel/barpanel.js |
| `islandFaceScripts` | object | `{}` | What the island's face does when something happens, only the ones that were changed: `{ "music": { "steps": [["excited", 1], ["whistle", 5]], "loop": true } }`. The events, the 28 expressions and the scripts it starts with are in the file. The face shows in the Mac style while the time is on the bar and Resting look is not off. Settings → Dynamic Island → Face. | quickshell/qi/yemi/notchface/faces.js |
| `islandRestBattery` | bool | `false` | The resting island shows the battery on the right: bold, the level inside it (laptops only). Off for now (owner, 2026-12-26: the clock only until Settings has the battery options). | quickshell/qi/yemi/notchrest/RestFace.qml |
| `islandRestSmartBattery` | bool | `false` | Smart battery: the resting island's battery stays hidden and pops up for a few seconds on a plug change, past each tens mark down and every 15 minutes, and stays while at 20 % or less. A gesture or key to show it comes later. | quickshell/qi/yemi/notchrest/RestFace.qml |
| `islandRestMusic` | string | `"clock"` | The resting island while music plays: `clock` (1: a spinning disc, the clock, the bars), `song` (2: a still cover, title and artist), `record` (3: a spinning record with a progress ring and the title), `glow` (4: the island takes the album colour; disc, clock, bars), `small` (6: disc and bars), or `off` (rosa's own). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/MusicFace.qml |
| `islandRestTimer` | string | `"ring"` | The resting island while a timer runs: `ring` (1: an emptying ring, the countdown big, the name), `chip` (2: the clock stays, the timer on an orange chip), `liquid` (3: the island fills with orange liquid that drains, flat, with bubbles), `tiles` (4: orange flip tiles), or `off` (rosa's own). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/TimerFace.qml |
| `islandRestStopwatch` | string | `"ring"` | The resting island while the stopwatch runs: `ring` (1: a teal ring that fills once a minute, the time big), `chip` (2: the clock stays, the stopwatch on a teal chip), `tiles` (4: teal flip tiles), or `off` (rosa's own). A paused stopwatch leaves the island. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/StopwatchFace.qml |
| `islandRestPomodoro` | string | `"ring"` | The resting island while a Pomodoro runs: `ring` (1: a ring that empties round a brain, a cup on breaks; the time big; four dots count the rounds), `chip` (2: the clock stays, "Focus 18:42" on a chip), `bar` (4: the icon, the word, the time and a thin bar along the bottom), or `off`. Focus is coral, breaks are blue; it dims while paused. It comes before the music face; a timer comes first. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/PomodoroFace.qml |
| `islandRestMeeting` | string | `"ring"` | The resting island when a meeting (a calendar event with a Meet/Zoom/Teams link) is about to start, from 5 min before to 10 min after: `ring` (1: a ring that fills over the last 5 minutes, "in 4 min" big, the name), `join` (3: the name and a green Join button), `app` (4: a badge in the app's colour, the name, when), `big` (5: the minutes big), or `off` (rosa's left bubble). Purple before, green once started; a tap joins. It comes before Pomodoro and music; a timer comes first. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/MeetingFace.qml |
| `islandRestCharge` | string | `"bolt"` | The resting island while plugged in (charging or full): `bolt` (1: the clock and a green bolt, a tick when full), `battery` (2: the clock and the bold battery filling), `ring` (3: a ring to the level, "74%", "Full · you can unplug"), `liquid` (4: the island fills with green liquid to the level, bubbles rising; 3D later), `time` (5: the level and "full in 38 min"), or `off` (the resting clock). Music, Pomodoro and meetings come first. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/ChargeFace.qml<br>quickshell/qi/yemi/notchrest/ChargeBack.qml |
| `islandRestLow` | string | `"bolt"` | The resting island on battery at 20 % or less: the same five faces as `islandRestCharge` (`bolt`, `battery`, `ring`, `liquid`, `time`) in amber, red at 10 %, with a horizontal battery, "plug in soon" and the time left; or `off` (the resting clock). The pop-ups at 20/10/5 % still show. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/ChargeFace.qml |
| `islandRestHot` | string | `"chip"` | The resting island while the processor runs hot (85 °C or more for about 15 s, until it cools below 78 °C; red from 95 °C): `chip` (the clock and a flame with the degrees), `gauge`, `embers` (the clock over rising heat and sparks), `fan` (turns with the real fan, its speed) or `off` (the resting clock, and the sensor is not read). Low battery comes before it, charging after it. Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/HeatFace.qml, HeatBack.qml, quickshell/services/Heat.qml |
| `islandRestRecord` | string | `"stop"` | The resting island while the screen is recorded: `stop` (the time and a Stop key), `dot` (a pulsing red dot), `chip` (the clock and a red chip), `camcorder` (REC and a long counter) or `off` (rosa's small icon). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/RecordFace.qml |
| `islandRestMicCam` | string | `"who"` | The resting island while an app uses the camera or the mic: `who` (a lens or mic, the app, voice bars), `badges` (the clock and round badges), `capsule` (the app in tinted glass), `mute` (the app and a Mute key) or `off` (only the small privacy dot). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/MicCamFace.qml |
| `islandRestDnd` | string | `"sky"` | The resting island while Do Not Disturb is on: `sky` (a night sky, a light for each notification held back), `button` (a Turn off key), `switch` (a switch with a moon), `bell` (a sleeping bell, the held ones behind it) or `off` (the usual clock). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/DndFace.qml |
| `islandRestAwake` | string | `"cup"` | The resting island while Stay awake is on: `cup` (a steaming cup beside the clock, emptying with the time), `coffee` (the island filled with coffee), `button` (the time left and Turn off), `ring` (a ring round a cup, the minutes in big) or `off` (the usual clock). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/AwakeFace.qml |
| `islandRestProgress` | string | `"bits"` | The resting island while a download, a file copy or an update runs: `bits` (bits falling into a tray, beside the clock), `ring` (a ring and the number in big), `parcel` (a box on its way to a flag), `file` (the name and a bar) or `off` (rosa's small sign). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/ProgressFace.qml |
| `islandRestWaiting` | string | `"apps"` | (Not in the Mac style: there the bar's bell shows them.) The resting island while notifications wait that you have not seen (for 6 seconds after a new one's card has gone): `apps` (the apps' icons, the clock and a red count), `message` (the newest one in words), `clear` (how many and a Clear key, which marks them seen) or `off` (the usual clock). Settings → Dynamic Island → Island designs. | quickshell/qi/yemi/notchrest/WaitingFace.qml |
| `islandRestTimerUrgent` | bool | `true` | The last 10 seconds of a timer: the island pulses red and the seconds grow (timer look 6). | quickshell/qi/yemi/notchrest/TimerBack.qml |
| `islandDisplayLook` | string | `"horizon"` | Island Display card look: `horizon` (C: a sky that brightens, the sun rising; the default), `dial` (A: a glowing ring), `faders` (B: tall faders). The pencil key on the open island. | quickshell/qi/yemi/notchcontrols/NotchDisplay.qml |
| `islandVolumeLook` | string | `"wave"` | Island Volume card look: `wave` (C: a sound wave lit to the level; the default), `dial` (A), `faders` (B). The pencil key on the open island. | quickshell/qi/yemi/notchcontrols/NotchVolume.qml |
| `islandWifiLook` | string | `"radar"` | Island Wi-Fi card look: `radar` (B: networks as dots on a sweeping radar; the default), `list` (A), `glow` (C: your network big with glowing arcs). The pencil key on the open island. | quickshell/qi/yemi/notchnet/NotchWifi.qml |
| `islandBluetoothLook` | string | `"device"` | Island Bluetooth card look: `device` (C: your connected device big with its battery; the default), `list` (A), `tiles` (B: a tile per device with a battery ring). The pencil key on the open island. | quickshell/qi/yemi/notchnet/NotchBluetooth.qml |
| `appFamily` | string | `"auto"` | Which desktop's apps open files from the shell: `auto` (the desktop you are in; on Hyprland and Niri GNOME when GNOME apps are installed), `gnome` or `kde`; each falls back to the other, then to xdg-open. No Settings switch yet. | quickshell/scripts/open-with.py |
| `islandClipLook` | string | `"board"` | Island Clipboard page: `board` (layout C: pinned clips on a wide card, the rest as a board of small tiles) or `row` (layout A: a sliding row of cards). The pencil key on the open island. | quickshell/qi/yemi/notchclip/NotchClip.qml |
| `islandLiveLook` | string | `"list"` | Island Live activities page: `list` (layout B: slim rows, most urgent on top; a tap opens one into a full card, Back returns) or `hero` (layout C: one big card and small cards beside it; a tap on a small card makes it the big one). The pencil key on the open island. | quickshell/qi/yemi/notchlive/NotchLive.qml |
| `islandAwakeLook` | string | `"ruler"` | Island Stay awake page: `ruler` (A: the countdown, rosa's drag ruler and quick times), `dial` (B: a dial you turn, one turn is two hours) or `cup` (C: a coffee cup that empties as the time runs out, with Today). The pencil key on the open island. | quickshell/qi/yemi/notchawake/NotchAwake.qml |
| `islandWeatherPlace` | string | `""` | Island style: weather place, a city ("Lagos", "Lagos, NG") or "lat,lon"; empty = automatic: the internet connection's rough location from ipinfo.io (your public IP is sent there), asked again every 3 hours. The place or coordinates are sent to Open-Meteo (geocoding and forecast). Set in Settings > Weather. | quickshell/qi/services/WeatherState.qml |
| `islandLyrics` | bool | `true` | Island media card: synced lyrics in the bottom row (fetched from lrclib.net, which receives the track details). Off stops the fetching. | modules/island/services/Settings.qml<br>modules/island/components/tabs/SettingsTab.qml |
| `islandKind` | string | `"island"` | **Ignored while the Original Island is parked (2026-12-26, `modules/island/lib/style.js`): the Island and Mac styles always show `rosa`, the Dynamic Mac Island (`Flags.islandKindUsed`).** Which island the island and Mac styles show: `"island"` (the first island: latto's, with the owner's media card; in the Mac style it sits in the menu bar and YEMI SHELL's notch is off) or `"rosa"`. The old value `"notch"` means `"island"`. | quickshell/modules/island/FirstIsland.qml<br>quickshell/qi/yemi/YemiShellRoot.qml<br>quickshell/Ipc.qml |
| `islandDashboard` | bool | `true` | Rosa's island opens into the NotchBar-style dashboard (a black notch fused to the top edge, own top row) instead of rosa's own Home. Built step by step: `docs/ISLAND-DASHBOARD.md`. | quickshell/qi/yemi/notchhome/NotchHome.qml<br>quickshell/qi/rosa/overlays/IslandDashboard.qml (patched by qi-yemi.py `rosanotchhome`) Since 2026-12-24 there is no other Home (rosa's and YEMI SHELL's duplicates were removed), so leave it on. |
| `glassFrost` | bool | `true` | YEMI SHELL glass (Mac style: launcher, control centre, popovers, notifications, dock): frosted like the owner's reference (`qi/yemi/frost.js`: no lens edges or colour fringes, soft blur, thin bright rim), white frost in Light appearance and tinted dark in Dark. Off = YEMI SHELL's liquid glass. Settings, Appearance, "Glass": Frosted / Clear / Tinted. | quickshell/qi/services/Theme.qml<br>quickshell/qi/settingsapp/SettingsContent.qml |
| `idleLife` | bool | `true` | Resting island (rosa and the island style): idle life on/off: rolling clock, date, glances, eyes, breathing, light sweep. | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleFace` | string | `"datetime"` | Resting island face: `"datetime"` (the time in bold and the date in grey beside it, the owner's reference), `"mix"` (clock, with the eyes peeking out every 90 s), `"clock"` or `"eyes"`. | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleClock24` | bool | `false` | Resting island: 24-hour time ("23:38"); off shows "11:38 PM". | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleDateEvery` | int | `5` | Resting island: the clock rolls over to the date for 8 s every N minutes; `0` = never. Not used by the `datetime` face (the date is always shown). | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleGlance` | bool | `false` | Resting island: weather and battery glances, one after another every 45 s. Off by default (owner, 2026-12-21: calm, like the reference). | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleBreathe` | bool | `false` | Resting island: the pill slowly breathes (swells and settles). | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleSweep` | bool | `false` | Resting island: a soft light streak runs across the pill every few seconds. | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleSleep` | bool | `true` | Resting island: after `idleSleepAfter` seconds of rest it shrinks to a small dot (rosa's doze); it wakes on hover or any activity. | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `idleSleepAfter` | int | `180` | Resting island: seconds of rest before it sleeps (see `idleSleep`). | quickshell/qi/yemi/idle/IdleLife.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `islandGlass` | bool | `true` | Island glass look (see-through fill, Hyprland blur): the first island and rosa's island (55% see-through body, no drop shadow; Hyprland rule `rosa-island-blur` in `hypr/modules/shell-layers.lua`). | modules/island/services/Settings.qml<br>modules/island/components/tabs/SettingsTab.qml<br>quickshell/qi/rosa/overlays/IslandWindow.qml |
| `barStyle` | string | `"pill"` | Bar style: `pill` (default), `island` (floating dynamic island) or `mac` (the Mac style, the whole desktop: menu bar, controls panel, desktop icons, dock, launcher; before 2026-12-28 its value was the old name, `scripts/migrate-names.sh` renames it). `qs ipc call barStyle set <style>`. | shell.qml<br>modules/pill/PillOverlay.qml<br>modules/pill/BarPills.qml |
| `backdropEffects` | bool | `true` | Enable backdrop effects (Niri QML backdrop). | modules/background/Backdrop.qml |
| `backdropDim` | real | `0.20` | Backdrop dim amount (0-1). | modules/background/Backdrop.qml |
| `backdropVignette` | real | `0.35` | Backdrop vignette strength (0-1). | modules/background/Backdrop.qml |
| `backdropEnable` | bool | `true` | Enable the QML backdrop (Niri). | modules/background/Backdrop.qml<br>modules/pill/Background.qml |
| `backdropVignetteEnable` | bool | `true` | Enable backdrop vignette. | modules/background/Backdrop.qml |
| `backdropVignetteRadius` | real | `0.7` | Backdrop vignette radius. | modules/background/Backdrop.qml |
| `backdropBlurRadius` | real | `0` | Backdrop blur radius. | modules/background/Backdrop.qml<br>modules/pill/Background.qml |
| `backdropSaturation` | real | `0` | Backdrop saturation adjust. | modules/background/Backdrop.qml<br>modules/pill/Background.qml |
| `backdropContrast` | real | `0` | Backdrop contrast adjust. | modules/background/Backdrop.qml<br>modules/pill/Background.qml |
| `backdropEnableAnimatedBlur` | bool | `false` | Unused; not exposed by Flags. | — |
| `wallpaperUseMainWallpaper` | bool | `true` | Unused in code. | — |
| `wallpaperHideWhenFullscreen` | bool | `false` | Unused in code. | — |
| `wallpaperMultiMonitorEnable` | bool | `false` | Unused in code. | — |
| `wallpapersDirectory` | string | `""` | Wallpaper folder shown in the Background card. | modules/pill/Background.qml |
| `wallpaperEnableAnimation` | bool | `false` | Unused in code. | — |
| `wallpaperEnableBlur` | bool | `false` | Unused in code. | — |
| `wallpaperEnableAnimatedBlur` | bool | `false` | Unused in code. | — |
| `wallpaperBlurRadius` | int | `32` | Unused in code. | — |
| `wallpaperAnimatedBlurStrength` | int | `70` | Unused in code. | — |
| `wallpaperDim` | real | `0` | Unused in code. | — |
| `wallpaperDynamicDim` | real | `0` | Unused in code. | — |
| `wallpaperVideoEngine` | bool | `true` | Play video/GIF wallpapers through mpvpaper. | modules/background/Backdrop.qml<br>scripts: set-wallpaper.sh |
| `wallpaperVideoAutoPause` | bool | `true` | mpvpaper auto-pause when hidden. Unused in code. | — |
| `mediaCavaWave` | bool | `true` | Show the audio visualizer on media surfaces. | modules/common/widgets/MediaVisualizer.qml<br>modules/music/MusicPanel.qml<br>modules/pill/Look.qml<br>modules/pill/Media.qml |
| `mediaCavaStyle` | string | `"wave"` | Visualizer style: `wave` or `bars`. | modules/common/widgets/MediaVisualizer.qml<br>modules/music/MusicPanel.qml<br>modules/pill/Look.qml<br>modules/pill/Media.qml |

## Unused keys (15)

These are stored but nothing reads them. Candidates for removal in a future
schema version:
`manualHue`, `manualDark`, `manualSat`, `backdropEnableAnimatedBlur`, `wallpaperUseMainWallpaper`, `wallpaperHideWhenFullscreen`, `wallpaperMultiMonitorEnable`, `wallpaperEnableAnimation`, `wallpaperEnableBlur`, `wallpaperEnableAnimatedBlur`, `wallpaperBlurRadius`, `wallpaperAnimatedBlurStrength`, `wallpaperDim`, `wallpaperDynamicDim`, `wallpaperVideoAutoPause`.
