# The Mac style's bar, its controls and the island's face

The owner's design (2026-12-28), drawn first and then approved with "good build everything and if im missing anything let me
know before you desside". The drawing is a private Design artifact, "Desktop bar and its Settings category"
(https://claude.ai/artifact/TrmbYvVMmd2b6TzsXPd2Kt); what it shows is written down here, so the shell can be built without it.

**The rule that stays: anything the drawing does not show is asked before it is decided.** Going live and pushing each need
their own OK.

## What the owner decided

| Question | Answer |
|---|---|
| The island's face against the looks it has today | The face reacts, then makes way: with nothing going on it shows; when something starts it plays that script for a few seconds, then today's look (cover and bars, countdown...) takes over |
| The small key beside the battery | Opens Settings at the page where the panel's buttons are chosen |
| Open apps on the left | Not now; designed later |
| The Y button on the left | No menu. The owner designs it: a way to work with the desktop overlay, add and drop widgets, other features, maybe open Settings |
| Settings pages the drawing only names | Plain lists of switches: Controls has a switch for each panel button; Colours has follow the wallpaper, light, dark, own colour |
| Old settings the drawing has no place for | Keep all but the strip: Show the island, Opens on and Other screens go on the Island tab, Smart battery beside the battery row, Weather is a row that opens its page. The strip's colour, corners and blur go |
| Internet by cable or phone | The bar's Wi-Fi icon turns into a cable |
| The clock put on the island | The face makes way for it |
| The new bar is taller | Built at the drawn size, so windows start 12 px lower |

So the **left side stays empty** and its Settings rows (Menu button, Open apps, App name, Menu) wait with it.

## What is built

Live on the owner's desktop since 2026-12-28 (`d07db5e`); seen there: the bar, the face, the controls panel's first page.

- **The bar** (`qi/yemi/bar/`): 8 px from the top, 12 px from the sides, 36 px high; 44 px kept free for it. Right side: the
  controls button (Wi-Fi or cable, volume, battery and its level), then the date and time. Settings → Background off leaves
  only the icons, the button and the date.
- **The controls panel** (`qi/yemi/barpanel/`): 372 px wide under the button, two pages for the same things. *Animated*: a
  tile each for Wi-Fi, Bluetooth, Display, Volume, Stay awake, Quiet and Battery; a press grows the tile into its card, a
  long press (450 ms) switches the thing on or off. *Simple*: buttons and sliders. The cards open in the panel, not on the
  island, with the designs the owner picked and nothing on them to change the design: Wi-Fi Radar, Bluetooth Device, Display
  Horizon, Volume Wave, Stay awake Cup, Do not disturb, Battery (water that moves like water, glowing while it charges).
- **The island's face** (`qi/yemi/notchface/`): white lines, no head, 28 expressions; a script for each of eight events, made
  on a page in Settings.
- **Settings → Bar & Island**: one category in place of Menu Bar and Dynamic Island, with five tabs: Bar, Date and time,
  Island, Pop-ups and calls, Advanced. A tab shows one tidy row per feature; designs and pictures are on the page behind it.
  Which rows, pages and tabs there are, and in which desktop style, is one list: `qi/yemi/settingspages/barisland.js`. In the
  single-island style it has the island's tabs; in the Pill only the row that changes the style.

One source for everything: the panel reads and changes the same services as the island (`services/Network.qml`,
`qi/services/KeepAwake.qml`, `NightShift.qml`...) and reuses the island's logic (`notchnet.js`, `notchcontrols.js`,
`notchawake.js`, `dndlevels.js`). Its own rules are in plain `.js` files, tested with Node.

How it is put together: `BarModel.qml` is the one place that reads and changes things, so the button, the panel and its cards
cannot disagree; tests hand it stand-ins (`tests/qml/fakes/BarStandIns.qml`). Everything that moves reads one clock
(`BarPanel.t`), which runs only while the panel is open: closed, the panel costs nothing; open, about a third of one processor
core. With "reduce motion" or Game mode nothing moves and every button is still there. The Wi-Fi password is typed into the
field, handed to the network service and forgotten.

**The face** (`notchface/`): `faces.js` holds the 28 drawings, how they move, the scripts and the rule for when it shows
(`react()`); `FacePlayer.qml` asks that rule and `FaceView.qml` draws. The resting island (patch `rosaface` in `qi-yemi.py`)
only says what it shows by itself and what goes on. A picture is drawn only when something has moved enough to be seen: a calm
face about six times a second; hidden, in Game mode, with "reduce motion", or after 90 seconds without anybody there, never.
Only scripts that were changed are saved (`Flags.islandFaceScripts`).

**Small choices made while building** (not in the drawing; the owner is told):

- The radar names the six best networks; up to six more are small dots that say their name when pointed at or pressed.
- Bluetooth shows up to six other devices, and none that has no name. It looks for new ones only while its card is open.
- Volume shows up to five outputs; the one in use is always among them.
- Without a screen brightness, a battery or Bluetooth, the parts for it are not shown.
- The panel closes when the island opens on the same screen, on a press outside, and when the workspace changes.
- The face reacts to a notification or a timer that ended once their card has closed (never instead of it), and not while
  music has the island. The same thing starting again within 8 seconds (the next song) is not a new start.
- "On a call" means an app uses the microphone. A running timer, a recording, a Pomodoro and the others have no script, so
  their look shows at once. Do not disturb, music and a call go on for as long as they last when the island shows nothing
  for them ("Off" in Island designs) and their script repeats.
- The face makes way for a clock or a battery on the island; Resting look "Off" is an empty island, without a face.
- While the controls are open the face looks at them (drawn); a reaction is finished first.
- Settings: the words under the rows and the choices are mine. "Buttons" is the drawing's second "Controls" row (two rows had the
  same name). "Hide when not in use" is on or off; the page before it had four choices. "Date" and "Clock" show only while the bar
  has them. Putting the date and time on the island gives it the clock with the day under it. "Reset the island" keeps the designs.
  With one tab, no row of tabs. A picture that moves stands still while another window is in front.

## Waiting for the owner

- [ ] The left side: the Y button and what it opens, and the open apps.
- [ ] A key that opens the controls (none is set).
