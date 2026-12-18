# Notch: references and wish list

The owner wants a **notch** look: the pill sits **attached to the top edge of the screen**, like the
MacBook notch turned into a Dynamic Island, with a **toggle** to switch it on and off. It keeps the pill's
own resting look (time and the owner's own sections); the references below are for the parts that open
out of it.

Not started. This file has two halves:
1. **What the references show**, named piece by piece (written by Claude from the owner's screenshots and
   the NotchBar video, 2026-12-17; second batch 2026-12-18).
2. **The owner's list**: what the owner actually wants, in their words. Empty until they fill it in.

Nothing here is a decision yet. We take the look and ideas, never the code (the references are other
people's apps).

## Open question

- Is the notch a **mode of the pill** (pill toggles between floating and attached), or a **fourth style**
  next to pill and island? My reading of "my pill will be attached" is the first. To confirm.

---

## 1. What the references show

**Main reference: NotchBar** (the purple video, macOS, open source). The others add ideas on top:
**OpenPixel** (Reddit, 4 shots), **Vorssaint** (Reddit, "compact" setting plus 6 shots of its settings),
**PixelPerch** (Reddit, 2 shots, Windows, island plus glass dock), **Mac island video** (second video,
pale background with a Finder window), **Live activities** (Reddit, "Dynamic island for non-notch Macs"),
**Phone island** (an Android island app, "Media controls from any screen").

Not a reference: the Hyprland video with the drawn girl resting her chin on her hand (another rice).

**Quickintosh** (added 2026-12-18, owner): <https://github.com/Quickintosh/quickintosh>, cloned at
`~/Rice Repo Im Not In Use Of/quickintosh` (shallow). A full macOS-style Quickshell desktop: Dynamic Island,
Liquid Glass, dock, Spotlight, lock screen, widgets, a System Settings app. **GPL-3.0-or-later** (like pibble), built
on Lickintosh (kelian-4); its island base is "rosa" (GPL-3.0); music widget from MacShell (MIT). QML, so code can
be copied and modified with credit, as with latto and pibble. Its own screenshots, numbered, are in
`~/Pictures/notch-references/quickintosh/` (sheet: `index-quickintosh.jpg`). Where things are in the repo:
island `modules/quickintosh/island-*`, `RosaIntegration.qml`, `RosaPage.qml`; dock `modules/quickintosh/dock`;
settings app `modules/quickintosh/settings` and `upstream/quickintosh/ui/settings`; shell `upstream/quickintosh`.
Note: its Spotify queue ("Playing Next") works only with the Spotify Flatpak plus a bundled Spicetify extension;
it is the one known way to get a real queue.

### 1.1 The shape

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| S1 | Attached notch | NotchBar, OpenPixel, PixelPerch | Black shape glued to the top edge, square top, round bottom corners, small curved "shoulders" where it meets the edge. |
| S2 | Resting notch with two tiny items | NotchBar | Closed notch shows a small music bars icon on the left and an app icon on the right, nothing else. |
| S3 | Grows into a panel | all | Hover or click and the notch widens and drops down into a big rounded panel, then shrinks back. |
| S4 | Dark glass panel | PixelPerch | Panel is dark and see-through with blur; PixelPerch tints it with the wallpaper colour. |
| S5 | Thin resting pill | Mac island video, Phone island | Closed: a slim black pill with album art on the left and live audio bars on the right. |
| S6 | Shape follows the job | Mac island video | The same pill turns into a player, a calendar, or a one-line notice, each its own size. |

### 1.2 Tab strip (top row of the open panel)

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| T1 | Icon tab row | OpenPixel, PixelPerch | A row of ~15 small icons along the top: music, search, people, notes, files, apps, settings, AI, GitHub, clipboard, timer, notifications... |
| T2 | Active tab dot | OpenPixel, PixelPerch | Small dot under the chosen icon. |
| T3 | Labelled tab pill | NotchBar | Chosen tab grows into a pill with a name (e.g. "Claude") among icon-only tabs (home, music, timer, files, calendar). |
| T4 | Right-side status | NotchBar | Battery % pill, a lock icon, a "..." menu at the right end of the tab row. |
| T5 | Settings gear | OpenPixel | Gear at the far right of the strip. |

### 1.3 Home / overview page

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| H1 | Overview grid | NotchBar | One page with mini player, weather, Claude ring, month calendar, Up next, timer, side by side. |
| H2 | Mini player | NotchBar | Album art, song and artist, back / pause / next. |
| H3 | Weather | NotchBar, OpenPixel | Icon, temperature (27°), "Partly cloudy", high/low. |
| H4 | Month calendar | NotchBar | Full month grid, today circled. |
| H5 | Up next | NotchBar | Next events list with times ("Design review", "Gym", "Sprint planning") and a green Join button. |
| H6 | Timer chips | NotchBar | Timer with quick buttons 5m / 15m / 25m. |
| H7 | Calendar card | Mac island video | Day name in red, big date number, "No events today / Your day is clear", month grid with today in a red circle. |

### 1.4 Music player

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| M1 | Big player card | PixelPerch, Vorssaint, OpenPixel | Album art, title, artist, album, back / play-pause / next, progress bar with elapsed and remaining time. |
| M2 | Live equaliser | NotchBar | Small animated bars that move with the music. |
| M3 | Wavy progress line | PixelPerch | The played part of the bar is a squiggle wave, like iOS 16+. |
| M4 | Volume slider in player | PixelPerch, OpenPixel, Vorssaint | Slider inside the card. |
| M5 | Shuffle / loop | Vorssaint, OpenPixel | Shuffle and "Loop" toggles. |
| M6 | Lyrics inside the player | PixelPerch | Current lyric line bold under the progress bar, the next line faded below it. |
| M7 | Empty state | OpenPixel | "Nothing playing / Play music or video" with greyed controls. |
| M8 | Pin, settings, collapse | Vorssaint | Small pin, gear and up-arrow at the top right of the player card. |
| M9 | Compact setting | Vorssaint | A smaller version of the player card ("compact" option). |
| M10 | Scrolling title | Mac island video | Long song and artist names slide sideways (marquee) instead of being cut off. |
| M11 | Output button | Mac island video | Screen/speaker button on the right of the controls; hovering it shows a volume slider under the controls. |
| M12 | Accent from the art | Mac island video, Phone island | Progress bar, audio bars and title take a colour from the album art (blue, orange). |
| M13 | Wavy progress, round buttons | Phone island | Wavy played line with a dot, flower-shaped round buttons for back / pause / next, shuffle and a "liked" tick. |

### 1.5 Quick pop-ups (the notch reacting to events)

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| P1 | Earbuds battery | NotchBar | "AirPods Pro", case low warning, Left 82% / Right 79% / Case 15% with bars, volume 62%. (Ours: Bluetooth headphones.) |
| P2 | Meeting reminder | NotchBar | "Design review, starts in 5 min" with Snooze and a green Join. |
| P3 | Device rings | Vorssaint | Corner widget of round battery rings for laptop, earbuds, case. |
| P4 | Do Not Disturb notice | Mac island video | Pill briefly shows a moon icon and "On" when Do Not Disturb turns on. |
| P5 | Live activities when closed | Live activities | The closed notch keeps one live thing on its two ends: music (art + bars), timer (icon + 0:49), pomodoro (tomato + 24:56), next meeting (calendar + "in 4m"). |
| P6 | Indicators list | Vorssaint | Which events pop up in the island: volume, brightness, keyboard light, microphone, battery, accessory alerts, clipboard, captures, new track. Accessories warn once at 20%. |

### 1.6 Claude / AI

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| A1 | Claude Code usage | NotchBar | Ring "58% session, resets in 2h 23m", weekly bars per model, small activity chart, token counts. |
| A2 | AI usage page | OpenPixel | Tokens today and last 7 days with cost, list by model, Refresh, "scanned 0m ago". |
| A3 | AI chat in the notch | OpenPixel | Tabs Claude / ChatGPT / Gemini, a Connect button, "Ask your AI" box, Send, Clear chat, "Enter sends, Esc leaves". |

### 1.7 Other pages

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| O1 | GitHub contributions | OpenPixel | The green squares year grid, totals, today, day streak, longest, year switcher, User and Sync buttons. |
| O2 | Desktop widgets | OpenPixel | Glass cards on the desktop: clock with a second city, focus timer 25+5, CPU/GPU/RAM lines with temps, weather, week calendar, big day-name text. (Fits our widgets item 8 in `ISLAND.md`.) |
| O3 | Glass dock | PixelPerch | Dock under the island: apps with running dots, notification badge, then mic, battery, time and date on the right. (We already have a dock.) |

### 1.8 Feel and other notes

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| F1 | Very light | NotchBar | "0.1% CPU at rest". A goal for us too. |
| F2 | Hover to open, leave to close | all | No click needed to peek. |
| F3 | Smooth size morph | all | Size and shape animate between states rather than jump. |
| F4 | Dims with its window | Mac island video | When the window behind loses focus the island stays; the scene shows it is above every window. |

### 1.9 Settings (Vorssaint), for our settings window

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| C1 | On/off switch | Vorssaint | One switch at the top: island on, or keep the separate panels. |
| C2 | Four tabs | Vorssaint | Layout, Content, Activity, Behavior. |
| C3 | Layout editor | Vorssaint | Live preview of the island with "+" spots around it: click + to add a button, drag buttons around, click one to edit. |
| C4 | Size | Vorssaint | Compact, Spacious, Custom; a "translucent background" switch. |
| C5 | Screens without a notch | Vorssaint | Choose Capsule (floating pill) or Notch (attached), with width, height and distance-from-top sliders, and "show outline". |
| C6 | Sections list | Vorssaint | Tick and drag to reorder what the island holds: Controls, Volume mixer, Now playing, Clipboard, Recent captures, Files, System, Tools, Calendar, Notifications, Timer, Camera mirror, Downloads, Scratchpad, AI agents, Watch. Live preview beside it. |
| C7 | Controls and shortcuts | Vorssaint | Tiles to add to the Controls page: now playing, volume, brightness, volume mixer, keep awake, timer, calendar, mute mic, screenshot, screen recording, speed test, open app panel, command bar, scratchpad. |
| C8 | Closed look | Vorssaint | What the closed island shows: Nothing, Battery, or Music. "Show over the menus" when space is short. |
| C9 | Lock screen | Vorssaint | Show music and live activities on the lock screen; lock and unlock sounds. |
| C10 | Opening | Vorssaint | Click to open, Preview on hover, Expand on hover, Hidden until hover; activation time (0.15 s) and closing time (0.10 s) sliders. |
| C11 | Gestures | Vorssaint | Scroll down to open, scroll up to close, swipe left/right over music to change track; haptic feedback. |
| C12 | Reopen on | Vorssaint | "Last page" choice; open the page of whatever the closed island is showing. |
| C13 | Which screen | Vorssaint | Automatic, Built-in, Main, Follow pointer, All displays; hide in full screen. |
| C14 | Where things open | Vorssaint | For each tool (app panel, tools, clipboard, files, captures, scratchpad): open inside the island or in a separate window. |

---

## 2. The owner's list

(For the owner to fill in: name each thing you want, in your own words. Refer to the numbers above if it
helps, e.g. "M9 yes, but bigger". Add your own ideas that are not in any reference.)

- Resting look: the pill's own sections (time is already there).
-
