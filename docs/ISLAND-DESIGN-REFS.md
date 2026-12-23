# Island design references, phase 2 (owner, 2026-12-23)

The owner's references for the island's cards and design from here on: five pictures and four videos.
Pictures and one contact sheet per video (a frame a second) are in `docs/island-reference/phase2/` (not
committed: screenshots of other people's apps, for reading only). These notes say what each one shows, so
later steps can point at them. We build our own design from them; nothing is copied.

## What each reference shows

### NotchBar (video "notchbar", picture `notchbar-claude.jpg`) — our base so far
- **Closed notch with live activities:** music bars on the left, the Claude ring on the right, both tiny,
  inside the black notch.
- **Home:** the three-column dashboard we built (now playing, calendar, weather, Up Next, Claude, timer).
- **Claude card:** big session ring (58%), "Resets in 2h 23m", two weekly bars with reset times, an
  activity bar chart and tokens per model, an orange "Turn on instant activity" button.
- **Small cards that drop from the notch:** music (art, title, bars); earbuds (AirPods Pro: left 82%,
  right 79%, case 15% low, in red); meeting ("Design review · Starts in 5 min", Snooze, green Join).
- **Claim:** 0.1% CPU at rest.

### Live activities (picture `live-activities.jpg`)
- The closed notch keeps one live item: **music** (cover on the left, bars on the right), **timer** (icon,
  0:49), **pomodoro** (tomato, 24:56 in green), **calendar** (calendar icon, "in 4m" in blue).
- One icon on the left of the notch, one value on the right; the notch barely grows.

### DynamicBar (video "dynamicbar", picture `dynamicbar-music.jpg`)
- **Music card:** glassy, see-through dark; cover, title, artist; a thin progress line with times
  (0:02 / -3:47); heart, previous, play, next, AirPlay; page dots under it (more pages to swipe).
- **Volume and brightness redrawn:** the notch widens into a strip, icon on the left, a short bar on the
  right; the F1/F2/F11/F12 keys shown as small key caps.
- **Or a pill at the side:** a tall rounded slider at the screen edge instead (a setting).
- **Lock and charge:** a lock icon, then "61%" with a battery, in the notch strip.
- **Drop files on the notch:** a drop zone opens ("Drop files, images or text"); files wait there.
- **Add-ons:** plain scripts that make pages (a CPU ring and memory chart shown).

### Droppy-style (video "droppy")
- **Music card** with a lyrics panel beside it, a favourite star, and an **output picker** (MacBook Pro
  Speakers, ticked) under the controls.
- **A small floating tab bar under the island** (home, shelf, apps) instead of tabs inside it.
- **Apps grid:** Weather, Notify Me, Voice Transcribe, High Alert, TermiNotch, Pomodoro, Notchface,
  Tasks & Calendar, Thaw, Coding Companion.
- **Tasks and calendar together:** today's big date, a task list with round tick boxes, and green event
  cards ("OPS - DEV meeting 10:30") grouped by day; a quick "New task: tomorrow 20:00" field.
- **File shelf:** dragged files land in the notch; destinations Keep, Cloud, iCloud Drive, Mail.
- **System notices from the notch:** No internet (OK / Settings), Charging 100%, Battery low (red).
- **Camera mirror** beside the music card.

### Glance (picture `glance-dashboard.jpg`)
- **Three panels in one wide card:** weather (6°, Clear, high/low, place, feels like, wind, humidity, and
  an hourly row Now…8pm with icons), **System** (CPU 12%, memory 39%, live lines, download/upload, GPU,
  uptime), **Devices** (headphones by name, volume and brightness sliders, round toggles Awake, Mic,
  Focus).
- **A floating icon bar under it** with the time and battery in it.

### Toppnotch (picture `toppnotch-widgets.jpg`)
- **A row of widget cards**, each its own rounded tile: music (cover, waveform, controls), weather (city,
  24°, Sunny, H/L), calendar (week strip Mon–Fri with today in colour, next event "Design review · Today
  2:00 pm"), focus timer (25:00 ring, play), water (5 of 8 glasses, dots), keep awake (cup, On/Off switch).
- **Top bar:** a profile chip ("Personal"), "Widgets" and "Edit" buttons (the widget picker).
- **A floating tab bar under it:** Home, play, calendar, notes, inbox, clipboard, search, list, +.

### Alcove-style (video "alcove")
- **Tiny resting pill** (cover on the left, bars on the right while music plays).
- **Music card:** cover, title scrolling, artist, bars; progress with times; shuffle, previous, pause, next,
  output; a volume slider appears under the controls on hover of the output button.
- **Calendar card:** "TUESDAY 7" big in red/white, "No events today · Your day is clear", a month grid with
  today in a red circle.
- **Focus live activity:** moon icon and "On" in the closed pill.

## The shared design language
- Pure black, very round, always grows out of the notch (one shape), and shrinks back.
- **The closed notch is never empty when something is going on:** one icon left, one value right.
- **Each activity has its colour:** music purple/blue, Claude orange, meeting and earbuds green, pomodoro
  red, focus violet, battery low red.
- **Cards are tiles:** rounded inner panels (Toppnotch, Glance) or clean groups on black (NotchBar).
- **Navigation:** either tabs inside the island (NotchBar, ours today) or a small floating icon bar just
  under it (Droppy, Glance, Toppnotch).
- **Quick toggles as round buttons with a label under them** (Awake, Mic, Focus).

## Where we are against them
Ours (YEMI): the NotchBar Home, Stats, Calendar (with weather, add/edit, reminders, meeting heads-up), the
morph, the Claude ring, the timer chips, rosa's resting island (clock, timer, notices, the meeting badge).

**Already in the imported Quickintosh dashboard** (owner's reminder, 2026-12-23). Rosa's island dashboard
(`qi/rosa/overlays/IslandDashboard.qml`) has 15 pages from `qi/island-shelf/`; with the NotchBar Home on,
page 0 is our Home and the rest are still there:
- 1 Forecast (`ShelfForecast`), 2 Performance (`ShelfStats`), 3 **Media player** (`ShelfMedia`: art, seek,
  transport), 9 **Lyrics** (`LyricsShelf`), 10 **Sound sources** (`AudioShelf`: the output picker).
- 4 Notifications, 5 Camera mirror (`ShelfCamera`), 6 **File tray** (`FileTray`, plus the drag basket),
  7 Clipboard, 11 Live Activities list, 12 Stay Awake, 14 Storage.
- 8 **Widget library** (`WidgetLibrary`) and 13 one widget full size: this is the widget picker. The old
  Home (`HomeEditor`, slots `shelfSlot1..4`) is the Toppnotch-style row of tiles with Edit.
- A **floating icon bar under the island** (Home, File tray, Widgets, favourites): the Droppy/Toppnotch bar.
- Rosa's small cards (`qi/rosa/overlays/cards/`): Media, Bluetooth, OSD (volume/brightness), Weather,
  Battery/Power, Timer, Alarm, Call, Notification, Record, Screenshot, VPN, Wi-Fi.
- Quickintosh's own Mac top bar also has a **Control Center** (Wi-Fi, Bluetooth, Ethernet panels) and a
  notch dashboard with Media, Calendar, Focus, Notes, Tasks, Performance and live activities (media, timer,
  stopwatch, alarm, battery, Bluetooth, capture, game mode); that top bar is not the one running today.

**Find:** with the NotchBar Home on, the floating icon bar is hidden (`visible: ... &&
!QsSingletons.Flags.islandDashboard`), and Home links only to Stats and Calendar, so pages 1 and 3 to 14
(the media player, lyrics, sound sources, file tray, widget library...) cannot be reached from the island.

So the next phase is mostly **reaching and restyling what exists**, not building from zero. Still missing
in any form: an earbuds battery card (left/right/case), the full Claude card, the Glance-style devices
panel with round toggles, and the closed-notch live activities in the reference style.
