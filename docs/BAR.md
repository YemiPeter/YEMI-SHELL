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
| The two small keys beside the battery | Power opens the Power card; the gear opens Settings (2026-12-29; before, one key opened the page of the buttons) |
| Open apps on the left | First "not now"; then, the same day: "we have the app, the tax app, which running app display at the left side" (their running-apps strip from the first bar) |
| The Y button on the left | No menu. The owner designs it: a way to work with the desktop overlay, add and drop widgets, other features, maybe open Settings |
| Settings pages the drawing only names | Plain lists of switches: the controls' buttons have a switch each; Colours has follow the wallpaper, light, dark, own colour |
| Internet by cable or phone | The bar's Wi-Fi icon turns into a cable |
| The clock put on the island | The face makes way for it |
| The new bar is taller | Built at the drawn size, so windows start 12 px lower |
| The bar's battery while the laptop charges | "when charging that battery bar should charge also. Should use my own charge animation", but their animation grows when plugged in: "Instead of it to expand and show the green all over. It just instantly turn green" |

So the left side holds **only the open apps**; the Y button and its Settings rows (Menu button, Menu) wait for the owner.

**Settings, corrected by the owner on 2026-12-28.** The drawing showed one category with five tabs for the bar, the time and the
island, and it was built like that: the island's page was taken apart and restyled. That was not what they meant: "You messed up my
settings for the island. Although I said add this, move the bar. There's already a bar page. Replace the buttons for this new bar
for the old bar page, not for the island. So then I say categorizing bar and the island under one section." So:

- **Two pages, one section.** The sidebar's first section is called "Bar & Island" and holds Dynamic Island and Menu Bar.
- **Dynamic Island is as it was before the bar was built** (`5a3ea04`), with one row more: Face, because the face is new.
- **Menu Bar keeps its place and name; what is on it is new:** the old bar's switches went with the old bar.

## What is built

Live on the owner's desktop since 2026-12-28 (`d07db5e`, then `b5bc741` with the corrected Settings pages and the charging battery:
"put the rest live"); seen there: the bar, the face, the battery full and green, the controls panel's first page. Then the
open apps on the left, the same day ("Put it live"), on top of the YEMI SHELL rename.

- **The bar** (`qi/yemi/bar/`): 8 px from the top, 12 px from the sides, 36 px high; 44 px kept free for it. Right side: the
  controls button (Wi-Fi or cable, Bluetooth, battery), then the date and time (its pill as high as the controls button, 36). Settings → Background off leaves
  only the icons, the button and the date.
- **The open apps** (`BarApps.qml`, 2026-12-28), left side, as drawn: a strip with an icon for each open app, the one in use lit and
  with its name. In the order of the workspaces, as on the owner's first bar; a press goes to the app, pressed again to its next window.
  Both bars read one list (`services/RunningApps.qml`, rules in `runningapps.js`). Settings → Menu Bar → Left side: Open apps, App name.
- **Its battery charges** (`BarBattery.qml`, 2026-12-28) as the owner's own battery does (`modules/bar/components/Battery.qml`; the
  island has it as `notchpower/NotchBattery.qml`), without the part where it grows: plugged in, its level is
  green in that very moment, in its place; while it charges a shine crosses the level and the bolt beats; full, it stays green
  and still. The island keeps the whole animation, with the growing part.
- **Bouncy icons** (2026-12-28, step 1 of "The smart right side" below): `WifiMark.qml` and `BluetoothMark.qml` in
  `barpanel/`, used by the button and by both pages of the panel, so they always agree. The Wi-Fi's three parts spring up one after
  another when it connects, the outer ones bounce out on a poor signal, a line springs across when it is off. Bluetooth turns into
  what is connected: earbuds, a headset, a mouse... No speaker on the button any more. The springs: `Spring.qml`, `motion.js`.
- **The button speaks** (2026-12-28, step 2), like a billboard. The owner, on the first version, which grew as wide as
  its words: "I don't want the bar for that battery to be as wide as that ... like a billboard, it swipes in, it moves in and it goes ...
  two, 3 times, then it disappears. So you click on the control center to see the percentage itself or the details". So a window of 84 px
  opens left of the icons, always the same size, and the words slide through it: "TWS connected 80%", "Wi-Fi off", "Joined Home",
  "Charging 64%", "Battery low 10%". Twice, a low battery three times, then it closes. `bar/speak.js` has the words, the order and the
  speed, `services/BarSpeech.qml` listens (one list for all screens), `BarSpeaker.qml` draws. A press while it speaks opens the card it is
  about. On the Mac style the island leaves these out (`BarSpeech.quiet()`, patches at the end of `qi-yemi.py`); with the Controls
  switched off in Settings, and in the island style, the island says them as before.
- **Search, manage and join** (2026-12-29, step 4), the same two keys on both cards (`barpanel/CardKeys.qml`, `Tiles.qml`, `Tile.qml`,
  `ForgetKey.qml`): *Search* (Bluetooth: a second press stops it) and the list to tidy up. Wi-Fi: every saved network, also out of reach, in
  the radar's place; "+N more" for the ones the radar has no room for; a password can be shown, a wrong one says so and is asked for again.
  Forgetting always takes two presses, and choosing something else takes the question back. All in `services/Network.qml`: the password goes to
  NetworkManager directly, never on a command line, and a new network that could not be joined leaves nothing saved.
- **The bell** (2026-12-29, step 3), 3 px left of the date's pill: `bar/BarBell.qml`, its shape and swing in `bar/bell.js` (the
  owner's own icon can take its place there). It pops up with the first notification nobody has seen, swings in the moment the island opens
  its preview, and its red number rolls on: 1, 2, 3 ... 99+. All read, it leaves. The number and who may ring come from
  `qi/services/Waiting.qml` (`count`, `rang()`). A press opens the board (next).
- **The board** (2026-12-29, step 6; the owner: "Calendar at the top, the notification stacks at the bottom"; their pick of the three drawings: C,
  the big day), `qi/yemi/barboard/`. The bell and the date open the same one, under the date, 372 wide as the controls; a second press or one
  outside closes it, and `services/BarControls.qml` keeps one of the two open. On top the picked day as a big date, its month beside it, its events
  below (the shell's own and Online Accounts'; more than three scroll). Below it a stack for each app, the one that spoke last on top. A press
  spreads a stack downwards, a press on its name folds it, one at a time. A chat has a reply, others Open and two of their own buttons, each an x;
  Clear for one app and for all. Only the notifications scroll; it is never higher than 760 or the screen. Open, all count as read: the bell goes,
  and a new message lands in the list without a ring or a preview, where the eye is. Settings' "hide previews" hides them here too, and
  there is then no reply. It shows events but adds none.
  **Messages stay open on the Mac style** (2026-12-29): the island closed each one for its sender when its preview left, so nothing could be
  answered or opened afterwards. Now it stays open until it is dismissed (`Island.qml` `letGo`; a passing song still goes), its sender may
  change it and it then rings again as the newest (`NotchBridge.qml` `follow`, not for a download that counts up), and apps are told that a
  reply can be given (`inlineReplySupported` in `Notifs.qml`; before, no app ever offered one, also not on the island's preview).
  Where things stand is in `barboard.js`; what it knows in `BoardModel.qml`; the window
  that pops open is shared with the controls (`barpanel/PopWindow.qml`). By hand: `qs ipc call rice board`.
- **A speaker** (owner: "we could have had speaker also") is a bold box with its cones, like the earbuds and the headset.
- **The battery's two looks** (`BarBattery.qml`): the number cut out of a filled battery, or a grey outline with the level inside
  (Settings → Menu Bar → Battery percentage). Red at 15 % and below.
- **The drawer** (owner, 2026-12-29: "The button pulls out a drawer", "make the top spread so it sit right"; `barpanel/Drawer.qml`, rules in
  `drawer.js`): the controls and the board are not cards of their own any more, the button on the bar pulls them out. Its underside comes
  down a little, the top spreads out sideways in a wide soft curve, then it runs down at full width with what is in it, the rows one after
  another; closing goes the other way. The button and its drawer are one piece in one colour until it is gone, whatever the date's design.
  That colour is the owner's accent (2026-12-29: "let it read from my accent color"): the shell's dark back leaning 23 % to it
  (`Look.drawer`, `drawerLean`), dark enough for light text on any accent. Both take it in the same moment, as the drawer runs down.
  It ends where the date's pill ends. From one to the other, the first clears away before the second comes. Without a button (switched
  off, or a full-screen app over the bar) it is a card that runs down on its own. The bar says where its buttons are
  (`services/BarControls.qml`, `places`), so it follows a button that changes its width.
- **The tiles in both drawers** (owner, 2026-12-29: "look like the way I did the island ... like a tile"): the island's own lifted card
  (`barpanel/Plate.qml` on `look/Card.qml`; with a picture in it `Frame.qml`; the small buttons on a tile are `Pill.qml`, the island's dark
  raised pill). They lean to the accent as far as the drawer (`Look.tileTop`, `tileBottom`, grey text `tileDim`), so a tile is always the
  lighter one. New things in a drawer use these three. Where they stand and what they do did not change.
- **The controls panel** (`qi/yemi/barpanel/`): 372 px wide, pulled out of the button, two pages for the same things. *Animated*: a
  tile each for Wi-Fi, Bluetooth, Display, Volume, Stay awake, Quiet and Battery; a press grows the tile into its card, a
  long press (450 ms) switches the thing on or off. *Simple*: buttons and sliders. The cards open in the panel, not on the
  island, with the designs the owner picked and nothing on them to change the design: Wi-Fi Radar, Bluetooth Device, Display
  Horizon, Volume Wave, Stay awake Cup, Do not disturb, Battery (water that moves like water, glowing while it charges), Power (tiles that fill while held).
- **The island's face** (`qi/yemi/notchface/`): white lines, no head, 28 expressions; a script for each of eight events, made
  on a page in Settings.
- **Settings → Menu Bar** (`qi/yemi/settingspages/BarPage.qml`, logic in `barpage.js`), one tidy row per feature. *Left side:*
  Open apps, App name. *Right side:* Controls, Date and time. *The whole bar:* Background, Hide when not in use, Colours. *Inside the controls:* Buttons, Animated
  buttons. Date and time, Colours and Buttons open a page of their own.
- **Settings → Dynamic Island → Face** opens the face's page (`IslandFacePage.qml`): what happens, the steps, the 28 expressions.

One source for everything: the panel reads and changes the same services as the island (`services/Network.qml`,
`qi/services/KeepAwake.qml`, `NightShift.qml`...) and reuses the island's logic (`notchnet.js`, `notchcontrols.js`,
`notchawake.js`, `dndlevels.js`). Its own rules are in plain `.js` files, tested with Node.

How it is put together: `BarModel.qml` is the one place that reads and changes things, so the button, the panel and its cards
cannot disagree; tests hand it stand-ins (`tests/qml/fakes/BarStandIns.qml`). Everything that moves reads one clock
(`BarPanel.t`), which runs only while the panel is open: closed, the panel costs nothing; open, about a third of one processor
core. With "reduce motion" or Game mode nothing moves and every button is still there. The Wi-Fi password is typed into the
field, handed to the network service and forgotten. The bar's battery is drawn twenty times a second while it charges (about 2 % of
one core), and stands still, green, when it is full, in Game mode, with "reduce motion", after 90 seconds without anybody there and
while the bar is away or hidden.

**Since 2026-12-29 the face is the bot** (`notchbot/`, docs/ISLAND-PILL.md) with a page of its own, Settings → Bot; the large line drawings below are in
`attic/old-face`. The scripts and the rule for when it shows are the same.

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
- Bluetooth calls earbuds and headphones the same thing, so earbuds are known by their name (buds, pods, TWS, earphones); any other name
  gets the headset. A signal has to pass 30 or 60 % by five before a part of the Wi-Fi moves, so a wavering one does not bounce all day.
- Many speakers tell Bluetooth they are a headset, so a speaker is known by its name too (JBL Flip, SoundLink, Soundbar, "speaker"...).
- What the button says: one thing at a time, in the order it happened, a low battery first; at most four wait, and while others wait each
  goes by once. Wi-Fi that drops and comes back is one thing. At 5 % "Plug in now" goes by three times, and again every minute until the
  charger is in. "No internet" goes by twice and does not stay. While the controls are open only a low battery is said. Without
  movement the words stand still in the window, one after another when they do not fit.
- The bell counts what the island's waiting symbol counted: not the unimportant ones nor those only passing through (a song title). Do not
  disturb and a muted app: it counts without ringing; what Do not disturb lets through rings. Pressing anything on the preview (reply,
  Open, X, Remind me later) reads that sender's messages; a preview that closes by itself stays unread. Behind the open island or the
  overview, and without movement, the bell does not swing, only the number changes.
- A low battery is never missed: since 2026-12-29 the island says it too, always, and the charger going in ("just for attention sake",
  docs/ISLAND-PILL.md, the bot's rules); with the bar hidden, or under a full-screen app, the island comes out for it (in the Mac style only; until
  then a full-screen app hid that warning too). Behind the open island it waits. The rest is not said again: with "Hide when not in
  use" on, a device that connects while the bar is hidden is not announced.
- The number in the battery is in the colour behind the button; without a pill it is black or white, the opposite of the bar's text.
- The bar's battery: the green is darker where the bar's text is dark (a light pill, or no pill on a light wallpaper), and
  while the controls are open it keeps its colour (the button is one piece with its drawer and leans to the accent with it). The bolt stands beside the
  number; without the number it is dark where it lies on the level and light beside it, so it is whole at every level.
- The open apps: real app icons in their own colours; an app without one gets a line drawing in the bar's text colour. A name is cut at
  120 px. When they do not all fit beside the island, a number says how many more, and a press on it goes to the first of those.
  Background off takes the strip away; without a name the app in use then has a small line under it, as on the first bar. "Open apps"
  is the first bar's own setting (`barAppIcons`), so it counts for both. Every screen's bar shows the apps of all screens.
- Settings: the words under the rows are mine. "Buttons" is the drawing's second "Controls" row (two rows had the same name). "Hide
  when not in use" is on or off; the page before it had four choices. The date and the clock have a switch each on their own page.
  The other desktop styles have no bar, so there Menu Bar, Face and the section's name are not listed.

## The smart right side (the owner's plan, approved 2026-12-28)

On the Mac style the bar takes over the small things, so the island does not have to say them. The island used alone (the island
style) keeps everything exactly as it is. Each step is shown to the owner before the next; steps 5 and 6 begin with a drawing.

- [x] 1. The button's icons: bouncy Wi-Fi and Bluetooth, the battery from the owner's pictures, no speaker, the percentage switch.
- [x] 2. The button speaks, sliding by in a small window two or three times ("TWS connected 80%", "Wi-Fi off", "Charging 64%", "Battery low 10%"), one thing at a
      time, the most important first; a press then opens that card. The island is quiet about these on the Mac style, but not
      when the controls button is switched off, nor for a low battery while the bar is hidden or covered. 5 % comes back every minute.
- [x] 3. The bell, its own button 3 px left of the date: pops up and rings in the same moment as the island's preview, with the number 1, 2,
      3; gone when all are read. Do not disturb: no ringing. The island's own waiting symbol stays off on the Mac style.
- [x] 4. The Bluetooth card: a search button that shows it is looking, Forget (pressed twice), all devices by scrolling. Done 2026-12-29, and the Wi-Fi card with it (owner: "Not just Bluetooth card, especially Wi-Fi also").
- [x] 5. The small button beside the battery opens a Power card ("like the island-powered cards, but way better"); a Settings button
      stands beside it. On both pages. Three drawings (Orb, Tiles, Slide); the owner picked **Tiles** 2026-12-29: "every action is
      a tile that fills while held". Lock and Sleep on one press; Hibernate (only where logind says the computer can), Log out,
      Restart and Shut down held 1.2 s while liquid fills the tile. Letting go, or sliding off, cancels. One at a time, and a
      hold that is going on while the panel closes runs nothing. The commands are the island's (`notchcontrols.js`
      `actionArgv`). My picks: the panel closes after each; the battery's button says only the percentage, and "Saver on" in
      place of "Battery" while Saver is on; without a battery the two keys share the row.
- [x] 6. One board for the bell and the date: "Calendar at the top, the notification stacks at the bottom. That's how it's gonna be." Three
      drawings (A the month, B a week, C the big day; design board, the row "The board: three calendars"); the owner picked **C** 2026-12-29:
      "I build the big date beside a small month". Built 2026-12-29.
      The date then no longer opens the island's Calendar.

The volume and brightness keys still show on the island. Which island pages are not reachable on the Mac style is asked at the
island step. Still to come from the owner: animated icons (a repo and videos) for the bell, earbuds and headset; how the bell
looks when only the island is used.

## The owner's notes for later (2026-12-29: "add all this to my notes so I don't forget")

Not now; the owner says when.

- [ ] **Readable on a light background.** The bar has no background now, so on a bright wallpaper or a white window its white icons are hard to see.
      The icons and the text should turn black by themselves on something bright, and white again on something dark.
- [ ] **Two ways for the Mac bar, instead of many buttons.** (1) As now: no background, only the icons and components themselves. (2) The bar's
      background attached to the components. The user picks one of the two; no long list of switches to put it together themselves.
- [ ] **The bar's left and right parts follow the island's shape.** Island as a notch: both parts are notch-shaped too. Island as a capsule: both are
      capsules. Never one shape here and another there; no setting of its own.
- [ ] **A dark and a light mode** for the whole shell. There is none yet.

## Waiting for the owner

- [ ] Who says the quick messages. The owner, 2026-12-29, after step 2: "making that control center display ... is [not] a really good idea ...
      it's supposed to be rendered by the island itself. But don't let that stop the work. We could add the button later to switch it from
      the control center bar to the main island." So: a switch in Settings (the bar's button, or the island); the design is theirs. All
      of it hangs on `BarSpeech.talks` and `BarSpeech.quiet()`. Ask then which one is on from the start: they lean to the island.
- [ ] The Y button on the left and what it opens.
- [ ] A key that opens the controls (none is set).
