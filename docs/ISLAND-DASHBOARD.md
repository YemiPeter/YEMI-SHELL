# Island dashboard (the owner's plan, 2026-12-23)

The list of what is left on the island, and the one design every card follows: `docs/ISLAND-TODO.md`.

**Rosa's island** (`quickshell/qi/rosa/`) gets a new Home: click the island and it **morphs**
(one shape, like the owner's pill) into a wide dashboard modelled on the NotchBar reference. (The first
island, latto's `modules/island/`, gets a different design later; step 1 was first built there by mistake
and taken back out.)
We build it **one step at a time**: each step is built, shown to the owner (screenshot), and only then
the next one starts.

Reference images (not committed, they are crops of the owner's screenshot):
`docs/island-reference/notchbar-island.png` (the whole open island) and `notchbar-tabs.png` (the top-left
tab row).

## The design

### Shape
- Solid black, fused to the top edge of the screen: straight sides, two small **concave shoulders** at the
  top where the island meets the screen edge, large **rounded corners at the bottom**.
- One shape for every size: resting pill, dashboard, and any card. Changing view **morphs** the size;
  nothing opens as a separate window.

### Top row (the header, always visible while open)
- **Left: tabs.** Few of them. **Home** first; the selected tab shows its icon and name in a lighter pill,
  the others are icons only. The whole row sits on a slightly lighter capsule. More tabs only for views that
  need the whole island (music, for example).
- **Right: "check" buttons.**
  - **Battery pill** (percentage).
  - **Stats**: CPU and memory; the island morphs into a stats card.
  - **Settings**: opens the existing **Settings window** (the shell's settings overview). The island does
    not get its own settings card.
  - More buttons later (the owner decides).
- **Smart hide and reveal:** at rest only the battery pill and a small arrow show on the right. When the
  cursor comes near that corner, the hidden buttons slide out one by one; when it leaves, they tuck back in
  after a short delay. Clicking the arrow reveals them too.

### Home (the main card, most useful things in one place)
Three columns, grouped content on black, no boxes inside:
- **Left:** now playing (art, title, artist, waveform, previous / play-pause / next), month calendar
  (today circled, dots on days with events).
- **Middle:** weather (big temperature, condition, place, high / low), **Up Next** (events with a coloured
  bar, time, place; a Join button for meeting links).
- **Right:** timer quick chips (5m, 15m, 25m); room for one more glance (the reference has a Claude usage
  ring; to decide).

### Behaviour
- Click the resting island: it morphs open into Home. Click outside it or press Esc: it morphs back.
- Clicking a tab or a check button morphs the same shape to that view; the top row stays where it is.

## Steps

Each step ends with a live screenshot for the owner. Nothing in a later step is started before the owner
has seen and approved the step before it.

1. **The frame.** The open island's shape (black, top shoulders, rounded bottom) at dashboard size, the
   morph from the resting island and back (click to open, click outside / Esc to close), and the top row:
   Home tab on the left (pill with name), battery pill, settings button (opens the Settings window) and the
   reveal arrow on the right. The body is empty.
2. **Smart reveal** of the right-hand buttons (cursor near, slide out one by one, tuck back in).
3. **Home, left column:** now playing and the month calendar.
4. **Home, middle column:** weather and Up Next (from the pill's events for now; another calendar source can come later).
5. **Home, right column:** timer chips and the extra glance.
6. **Stats card:** CPU and memory; the island morphs into it and back.
7. **More tabs and buttons** the owner adds.
8. **Polish:** animation timing, colours (black or the owner's glass), multi-monitor, Niri.

## Calendar card (owner, 2026-12-23)

Tap the calendar on Home (its month title) or the Calendar button behind the arrow, and the island morphs into
a big Calendar card; the left pill says "Calendar" and the tapped button turns into Home, like Stats. Events
are the shell's own (`modules/pill/Singletons/Events.qml`, `~/.local/state/yemi-shell/events.json`), so the
pill's calendar, Home's dots and Up Next all see the same events. Built one step at a time:

- **C1 The big view:** a large month grid (dots on days with events, today in blue) and the picked day's
  schedule beside it (time, title, colour bar, Join for meeting links). Tap a day to see its schedule.
- **Online Accounts (owner, 2026-12-23, done):** Google, Microsoft, iCloud (CalDAV), Nextcloud... signed in by
  the owner in the system's Online Accounts window (the Accounts button on the Calendar card). Evolution Data
  Server keeps them in sync; `scripts/calendar-sync.py` reads them (read only, about a second) every 5 minutes
  and when the dashboard opens (`services/OnlineCalendars.qml`). Their events show on Home, Up Next and the
  Calendar card in each calendar's own colour, beside the shell's local events.
- **Weather on the Calendar card (owner, 2026-12-23):** the picked day's forecast under its title ("31° / 16° ·
  Clear sky") and a small weather picture on each forecast day in the grid (the weather service gives 7 days).
- **C2 Add events:** a "+" on the schedule opens a small form: title, the picked day (or a span of days),
  all day or a start and end time, and a reminder (none, at the time, 5, 15, 30 or 60 minutes before).
- **C3 Reminders:** a notification when an event's reminder is due (the shell's own notifications).
- **C4 Edit and delete** an event from the schedule.

## Calendar extras (owner, 2026-12-23, done)

- **Repeat** (never, daily, weekly, monthly) in the event form; `services/repeats.js` lays the island's own
  repeating events out per date for the island and the reminders; synced ones get an RRULE.
- **Snooze 5 min** on reminder notifications (`services/Reminders.qml`), kept across restarts.
- **Meeting heads-up on the resting island:** from 5 min before to 10 min after a meeting with a link, rosa's
  left badge shows a green camera with a ring toward the start (tap: join), and once the island flashes a
  compact strip with the camera, the title and "in 5 min" (`qi-yemi.py` rosameeting*). Tested live on
  2026-12-23 with a throwaway event in the local calendar: the reminder notification with Snooze 5 min, the
  badge and the flash all showed; the event was deleted afterwards. Snooze was not pressed live (tested with
  a fake notifier).

## Later (owner, 2026-12-23)

- **Weather card:** tap the weather on Home and the island morphs into its own Weather card. Waiting for the
  owner's reference before starting.

## Music card: polish later (owner, 2026-12-23)
The Droppy-style music card (`qi/yemi/notchmusic/`, Music on the floating bar) is the working prototype
and the only media player now. Left to do, when the owner picks it up again:

Not working yet or unchecked
1. Star / favourites: songs are saved (`~/.local/state/yemi-shell/music-favourites.json`) but nothing
   shows the list yet; decide on a Favourites view or what the star should do.
2. Lyrics expand opens rosa's full Lyrics page: old look, not tried by hand.
3. Rosa's expanded island media view and the old Home music widget now hold this card: not seen on
   screen, may need size fixes.
4. No automated test covers the lyrics fetch path or the card on screen (the test copy cannot draw the
   play buttons).

Missing from the reference
5. Animate the squeeze for lyrics and the speaker row sliding in (Droppy-like), not a jump.
6. Long titles scroll on hover instead of being cut with "…".
7. Speaker list: more than 4 speakers; a volume slider (Alcove/Droppy).
8. A proper idle look instead of plain "Nothing playing".

Polish (the fancier layout)
9. Fancier layout: bigger artwork, depth/3D, an album-colour glow behind the card.
10. Word-by-word karaoke in the lyrics (only whole lines light up now).
11. Switch between players (Spotify, browser...) from the card.
12. Music in the closed notch: tiny bars and the cover, as in the references.

## Where it lives

- Switch: `Flags.islandDashboard` (default on). Off keeps rosa's own Home and tabs.
- Rosa's dashboard window: `quickshell/qi/rosa/overlays/IslandDashboard.qml`, changed only through
  `qi/tools/qi-yemi.py` (`rosanotchhome`): notch mode (rosa's own curved shoulders, flush with the top
  edge), solid black, page 0 is NotchHome at 860x400, rosa's tab row and floating buttons hidden. It
  already morphs one shape (`body`) from the resting capsule to each page.
- NotchHome: `quickshell/qi/yemi/notchhome/NotchHome.qml`; logic `notchhome.js`, tests
  `quickshell/tests/js/notchhome.test.js`; view test `quickshell/tests/qml/notchhome.sh`.
- Opening and closing are rosa's: a tap on the island opens it; a tap outside, a right-click or Esc
  closes it.

## Status

| Step | State |
|---|---|
| 1 Frame | done (owner approved, 2026-12-23) |
| 2 Smart reveal | done (owner approved, 2026-12-23). Settings and Stats hide behind the arrow (Stats does nothing until step 6) |
| 3 Home left | done (owner approved, 2026-12-23). Player: the shell's `Players.active`; event dots: the pill's `Events`; the waveform is four animated bars (no cava process) |
| 4 Home middle | done (owner approved, 2026-12-23; the owner sets the weather place). Weather: rosa's WeatherState and YEMI SHELL's colour weather pictures; Up Next: the pill's Events (next three, Join for a meeting link; events have no place field yet) |
| 5 Home right | done (2026-12-23). Timer: rosa's Timers, 5m/15m/25m chips, countdown with Pause/Resume and cancel, Time's up with Dismiss. Claude usage ring (owner's choice): session %, time left, weekly %, from `scripts/claude-usage-statusline.sh` (Claude Code's status line saves only its `rate_limits` to `~/.cache/yemi-shell/claude-usage.json`; no network, no credentials). Needs `statusLine` in `~/.claude/settings.json` |
| 6 Stats card | done (owner approved, 2026-12-23). The Stats button morphs the island to a 560x290 card (CPU % with a one-minute line, memory % with used / total and a bar); the Home tab morphs back; CPU and memory are sampled only while it shows |
| 7 More buttons | done (2026-12-23, owner: buttons only, no new cards or tabs): Wi-Fi, Bluetooth and Sound open that Settings page, Do not disturb toggles the shell's DND (lit while on), Lock runs the qylock lock; all behind the arrow with Settings and Stats |
| 7b Left pill and Home button | done (2026-12-23, owner): the left row is one pill naming the card shown (Home, Stats; Wi-Fi, Bluetooth, Sound once their cards exist). Tap a card button and it turns into a Home button in the same place, kept out while on that card; tap it to go back Home |
| 7c Wi-Fi card | not started: Wi-Fi's button will morph the island into it (until then it opens Settings > Wi-Fi) |
| 7d Bluetooth card | not started (same) |
| 7e Sound card | not started (same) |
| 8 Polish | done (owner's list, 2026-12-23): **the morph** (the island grows out of the notch: Hyprland's pop-in is off for the dashboard layer in `hypr/modules/shell-layers.lua`, and the body waits until the window is on screen); **notch or island** (the dashboard follows rosa's Settings > Island shape like the resting island does); **compact Home** 800x368 (was 860x400); **bigger Claude ring** 64 px; **spring** (opens a little past its size and settles, closes with an ease); **clickable calendar days** (a tapped day's events show in Up Next; tap it again or today to go back). Left: multi-monitor and Niri checks |
| C1 Calendar: big view | done (2026-12-23): Calendar button behind the arrow (next to Stats) or the month title on Home; the size of Home (owner); big month and the picked day's schedule with Join. **Size:** Settings > Island > Dashboard width scales the whole dashboard (every card), 1140 = the approved 800x368 |
| C2 Calendar: add events | done (2026-12-23): "+" on the Calendar card; title, all day or start/end (typed freely: 9, 930, 2pm), reminder (none, at time, 5/15/30 min, 1 hour), and where: this computer or a synced calendar that takes writes (`scripts/calendar-write.py`, through Evolution Data Server) |
| C3 Calendar: reminders | done (2026-12-23): `services/Reminders.qml` (started from shell.qml) checks every 20 s, own events and synced ones (their own alarms), notifies once (kept in `reminders-fired.json`); late by up to 10 min still fires |
| C4 Calendar: edit and delete | done (2026-12-23): pencil and bin on hover; delete asks once; a repeating synced event is not changed from the island (it says so) |

## Stats card, the owner's mix (2026-12-24)
One card, the size of Home (`qi/yemi/notchstats/`). Top: four rings, CPU (GHz, temperature, a bar per
core), memory (used of total, cache, a split bar: programs, cache, free), GPU (busy % when the driver tells;
on this Intel UHD only its clock, since live use needs root) and disk (used of total, read plus write
speed). Bottom left: one graph, the network by default (down, up, today's total, Wi-Fi); a tap on the CPU
or memory ring, or the chips, shows that instead with the three busiest apps; 1 minute, 1 hour or 24 hours.
Bottom right: tiles for temperature (CPU, SSD, board), fan (RPM of its top speed), battery (time left or
to full), uptime, load and swap. Readings turn amber, then red, past `notchstats.js` LIMITS.
Live readings: `scripts/stats-probe.py live`, running only while the card shows. History:
`services/StatsHistory.qml` runs `stats-probe.py record` once a minute from start (24 hours kept in
`~/.local/state/yemi-shell/stats-history.json`). Later: ping, power mode switch, quitting an app from the
card, a heat warning on the closed island.

## Volume and brightness (owner, 2026-12-24; again 2026-12-29 and 12-30)
Two displays, picked by where the change came from (`qi/yemi/notchosd/`, `services/VolumeOrigin.qml`), the same for both:
- **On the island:** a change from the keys, the bar's controls or a device, while the island is closed: the bot moves the level: it drinks and blows through a straw, or, to save
  power, throws drops in (`qi/yemi/notchlevel`; docs/ISLAND-PILL.md, Volume and brightness).- **The side bar, at the right edge of the screen:** a change made on the island itself (the Display, Volume, Sound sources and music cards), and every
  change while the island is held open: it slides in and is gone 1.4 s after. A control that sets a level says it as it is dragged
  (`VolumeOrigin.show(channel, value, muted)`), and the bar follows the finger; what the screen or the speaker answers is then no news
  (rosa's Feedback asks `takes(...)`; the rule is `route` in `notchosd.js`). **A new control on the island must do the same.**
- **How it looks** (the owner's animation, 2026-12-30; measured in `notchosd/side.js`, drawn by `SideFace.qml`): a thick rounded column filled from the
  bottom with a flat top, light on dark. The sun is **inside** it (the owner, over the picture, where it stands beside it: "I'm most focused on the
  animation"): lower, its rays and disc shrink to dots, and at the very bottom it becomes a moon.
  Claude's picks, to correct: it sits low in the middle, dark on the light and light on the dark, cut where the fill ends; the speaker does the same with its waves and gets a cross when muted; the microphone too; no number, as in the picture;
  white, not the wallpaper's colour; orange over 100 %.

Two faults the owner found on 2026-12-30: the bar moved only when the cursor stood still (each movement started the wait again, and the bar waited for the
screen's answer), and 1.5 s later the island opened its old card (the screen's answer, a little rounded, looked like a change from outside). The old card, the
strip of 14 steps, is packed away in `attic/old-level-cards`.

Why nobody saw it until 2026-12-29: only the music card said so, not the Display, Volume and Sound cards built later; the bar's controls were marked
"stay quiet"; and `hypr/modules/binds.lua` had no volume or brightness keys at all (Niri's file had them).

## Widget strip (owner, 2026-12-24)

Toppnotch's card layout, picked by the owner as "the pattern for all my cards": one long row of
same-height cards on the island (`qi/yemi/notchwidgets/WidgetStrip.qml`, a NotchHome view called
`widgets`). Every card is 150 high with corners of 20, a dark card on the black island, a small grey title
top-left, one accent icon top-right (the wallpaper's colour), the main thing big in the middle and a row
of pills or one round key at the bottom.

Look C (owner, 2026-12-24, "they pop out of the background"): each card is a rectangle with rounded
corners (20, eased a little into the edges: `notchwidgets.js squircle()`; bigger corners read as an oval) lit from the top (#34353c to #1a1b1f) with a faint glow of light
along its top edge and a soft shadow all round it (a little deeper below); the cover, the round keys and the switch knob have their own
small shadows. The island turns grey (#17181b, a little light from the top) with smaller corners (30) while the strip shows, so the
shadows read; black comes back for every other card. The owner plans a final polish of the whole island
later (black or not is decided then).

- Cards: Music, Weather, Calendar (five days around today and the next event), Focus timer (rosa's
  Timers, 25 minutes), Storage (`df /`), Stay awake (KeepAwake), Camera (opens rosa's camera page),
  Devices (UPower batteries other than the laptop's), Clipboard (secrets shown as dots), Notes.
- The list is `Flags.islandWidgets` (`services/WidgetStrip.qml`); default: Music, Weather, Calendar,
  Focus timer, Storage, Stay awake, Camera, Devices. More than fit (1000 px) scroll sideways; the island's
  width follows the cards (`notchwidgets.js layout()`, handed to `notchhome.js viewSize`). Only the cards
  scale with the Dashboard width setting; rosa's page margins stay, so a smaller island never cuts the cards.
- Its own tab row under the island (rosa's `notchNav` while the strip shows): Home, Widgets, Music,
  Calendar, Clipboard, Edit, Add. Edit: the cards wiggle, "-" removes one, dragging one sideways moves it,
  "Add widget" at the end. Add: the cards not on the strip, each with a "+".
- Open it from the main tab row (Widgets, beside Home) or `qs ipc call island open widgets`. Rosa's widget
  grid (page 8) is now labelled Command Center in the main row.
- Test: `tests/qml/notchwidgets.sh`; logic: `tests/js/notchwidgets.test.js`.

## Home in the one design (owner, 2026-12-24, layout A)
Home keeps its three columns, but every part sits on its own lifted card (`qi/yemi/notchwidgets/LiftCard.qml`):
Music and the month on the left, Weather and Up Next in the middle, Claude and the Timer on the right; the
cards 10 px apart, their content 10 px inside (`notchhome.js` CARD_PAD, CARD_GAP, HOME_COLS, HOME_ROWS). The
top row's pills are raised with a small shadow. The island is grey with smaller corners behind Home, as behind
the widget strip (`notchhome.js liftView`, patch `rosaliftviews`). Home (and Calendar, kept the same size)
grew 34 px so the padding fits; the month rows are 19 px. Like the strip, only the content scales with the
Dashboard width setting (the 44 px of page margins stay), and the whole page sits 6 px lower in rosa's frame
(`notchhome.js FRAME_NUDGE`) so every view has 22 px above and below, as at the sides.

## Stats in the one design (owner, 2026-12-25, layout A)
Same layout (four ring cards, the graph, six tiles); every tile is a lifted card (`NotchStats.qml` Panel uses
`LiftCard`), the shared gap and corners, raised chips; the ring the graph shows keeps a thin outline in its
colour. Stats joins the grey island (`notchhome.js LIFT_VIEWS`), and like Home its 44 px of margins stay fixed
when the island is scaled.

## Calendar in the one design (owner, 2026-12-25, layout B)
Three lifted cards: the month on the left (400 wide); top right a date card (the day tile from the left:
month and year, the big day, the weekday; the day's weather on the right); under it the day's plan (title,
+ and Accounts, the events). The add / edit event form takes the whole right column (the date card steps
aside). `notchhome.js CAL_CARDS`; Calendar joins the grey island (`LIFT_VIEWS`).

### The month card's four looks (owner, 2026-12-25: "use four of them so I can change them when I want")
`MonthCard.qml`, picked with the look button in its header (it steps Month → Busy → Weeks → Agenda) and kept in
`Flags.islandCalendarLook`:
- **Month** (`clean`): Monday first, ISO week numbers, quieter weekends, this week softly marked, event dots.
- **Busy**: each day a tile filled by how many events it has (one, two, three or more).
- **Weeks**: the month as weeks; the picked (or this) week open with its days and event dots, the others
  folded to "Week 50 · Dec 7 – 13 · 3 events"; a tap on a folded week opens it.
- **Agenda**: the next seven days from today, each with its events or "Free".
A tap on a day in any look picks it for the date and plan cards. The forecast icons on the old grid's days
are gone (the date card shows the picked day's weather). Logic: `notchhome.js` (`mondayRows`, `dayCounts`,
`busyLevel`, `monthWeeks`, `openWeek`, `agendaDays`), tested in `tests/js/notchcalendar.test.js`.

## Music in the one design (owner, 2026-12-25, layout B)
A square artwork card (the cover large) beside the player's card (title, lyrics key, the wavy line, the keys,
the speaker key and list), both lifted on the grey island (patch `rosamusiclift`: rosa's page 3). The keys are
raised (`notchwidgets/RaisedKey.qml`); play is filled with the album's colour, like the wavy line. The lyrics
open as their own lifted card and the artwork card steps aside for them; nothing playing: the halo record on
one card. Sizes in `notchmusic.js` (IN, GAP, ART, CTRL_W): about 520 x 186 playing.

## Pop-ups in the one design (owner, 2026-12-25, look A "grey strip")
(Charging and low battery left this on 2026-12-29: they flip in on the closed island, docs/ISLAND-PILL.md.)
While volume / brightness, charging, low battery, Bluetooth, Wi-Fi or VPN show, the notch turns the island's
grey (fading from black as it grows; patch `rosapopgrey`, `IslandWindow.liftPop`). Their icons sit on raised
round keys (`notchwidgets/IconKey.qml`): filled with the wallpaper's colour for volume and Bluetooth, teal for
charging, a grey key for Wi-Fi (its arcs keep the colour) and for the low-battery badge; muted and a device
leaving get the grey key. The Bluetooth battery and the Wi-Fi detail sit on small lifted pills.

