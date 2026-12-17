# Notch: references and wish list

The owner wants a **notch** look: the pill sits **attached to the top edge of the screen**, like the
MacBook notch turned into a Dynamic Island, with a **toggle** to switch it on and off. It keeps the pill's
own resting look (time and the owner's own sections); the references below are for the parts that open
out of it.

Not started. This file has two halves:
1. **What the references show**, named piece by piece (written by Claude from the owner's screenshots and
   two videos, 2026-12-17).
2. **The owner's list**: what the owner actually wants, in their words. Empty until they fill it in.

Nothing here is a decision yet. We take the look and ideas, never the code (the references are other
people's apps).

## Open question

- Is the notch a **mode of the pill** (pill toggles between floating and attached), or a **fourth style**
  next to pill and island? My reading of "my pill will be attached" is the first. To confirm.

---

## 1. What the references show

References: **NotchBar** (video, macOS, open source), a **Windows notch** player (video), **OpenPixel**
(Reddit, 4 shots), **Vorssaint** (Reddit, "compact" setting), **PixelPerch** (Reddit, 2 shots, Windows,
island plus glass dock).

### 1.1 The shape

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| S1 | Attached notch | NotchBar, Windows video, OpenPixel, PixelPerch | Black shape glued to the top edge, square top, round bottom corners, small curved "shoulders" where it meets the edge. |
| S2 | Resting notch with two tiny items | NotchBar | Closed notch shows a small music bars icon on the left and an app icon on the right, nothing else. |
| S3 | Thin one-line resting bar | Windows video | Closed: one slim line showing album art, the current lyric line, a moving equaliser, an orange dot. |
| S4 | Grows into a panel | all | Hover or click and the notch widens and drops down into a big rounded panel, then shrinks back. |
| S5 | Width follows content | Windows video | The panel is only as wide as its card: small for volume, wide for the player, square for the clock. |
| S6 | Dark glass panel | Windows video, PixelPerch | Panel is dark and see-through with blur; PixelPerch tints it with the wallpaper colour. |
| S7 | Soft glow behind content | Windows video | Faint coloured glow behind the clock and player, picked from the album art. |
| S8 | Page dots on the right | Windows video | Three small vertical dots on the panel's right edge: there are more pages; scroll to change. |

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
| H4 | Month calendar | NotchBar, Windows video | Full month grid, today circled; Windows video shows big "12 / Monday" beside it. |
| H5 | Up next | NotchBar | Next events list with times ("Design review", "Gym", "Sprint planning") and a green Join button. |
| H6 | Timer chips | NotchBar | Timer with quick buttons 5m / 15m / 25m. |

### 1.4 Music player

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| M1 | Big player card | Windows video, PixelPerch, Vorssaint, OpenPixel | Album art, title, artist, album, back / play-pause / next, progress bar with elapsed and remaining time. |
| M2 | "Playing from Spotify" | Windows video | Source line plus the app badge on the corner of the art. |
| M3 | Colours from the art | Windows video | Buttons, progress bar and equaliser take the album's colour (yellow for one song, red for the next). |
| M4 | Live equaliser | Windows video, NotchBar | Small animated bars that move with the music. |
| M5 | Wavy progress line | PixelPerch | The played part of the bar is a squiggle wave, like iOS 16+. |
| M6 | Volume slider in player | PixelPerch, OpenPixel, Vorssaint | Slider inside the card. |
| M7 | Shuffle / loop | Vorssaint, OpenPixel | Shuffle and "Loop" toggles. |
| M8 | Lyrics button | Windows video | Speech-bubble button on the card that turns lyrics on. |
| M9 | Lyrics inside the player | Windows video, PixelPerch | Current line bold in the middle, previous and next lines faded above and below, scrolling with the song. |
| M10 | Lyrics-only page | Windows video | Full card titled "Lyrics" with only the lines, plus the equaliser. |
| M11 | Lyric in the resting bar | Windows video | Closed notch shows the current lyric line live. |
| M12 | Empty state | OpenPixel | "Nothing playing / Play music or video" with greyed controls. |
| M13 | Pin, settings, collapse | Vorssaint | Small pin, gear and up-arrow at the top right of the player card. |
| M14 | Compact setting | Vorssaint | A smaller version of the player card ("compact" option). |

### 1.5 Quick pop-ups (the notch reacting to events)

| # | Piece | Seen in | What it is |
|---|-------|---------|-----------|
| P1 | Volume pop-up | Windows video | Speaker icon, "System audio", a bar and 28%. |
| P2 | Clock card | Windows video | Big "06:09 PM", date under it. |
| P3 | Mic-in-use notice | Windows video | Orange dot and "ScreenSketch is using your microphone" under the clock. |
| P4 | Earbuds battery | NotchBar | "AirPods Pro", case low warning, Left 82% / Right 79% / Case 15% with bars, volume 62%. (Ours: Bluetooth headphones.) |
| P5 | Meeting reminder | NotchBar | "Design review, starts in 5 min" with Snooze and a green Join. |
| P6 | Device rings | Vorssaint | Corner widget of round battery rings for laptop, earbuds, case. |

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
| F4 | Fades between pages | Windows video | Pages cross-fade (clock fades into calendar). |

---

## 2. The owner's list

(For the owner to fill in: name each thing you want, in your own words. Refer to the numbers above if it
helps, e.g. "M9 yes, but bigger". Add your own ideas that are not in any reference.)

- Resting look: the pill's own sections (time is already there).
-
