# The small island: how the owner's pictures are laid out (2026-12-29)

A study, not a decision. The owner sent 16 pictures, then 8 more ("I'm not done I said understand the design"; more may come), and asked: "study this designs properly and the way things are layout on the pill
and notch". Nothing is built from this until the owner says which state and how. Measured on the pictures; H = the height of the small pill
(ours: 36 px, `bar/bar.js` HEIGHT), so 0.3 H is about 11 px for us.

## What the pictures share

1. **Small: two ends, nothing between.** Left says *what* (icon, ring, cover), right says *how much* (time, %, bars). The middle is empty.
   Left thing 0.4-0.7 H big (a cover or ring 0.6-0.7, a plain icon 0.35-0.55); text on the right has digits 0.3 H tall. Gap to the edge
   0.25-0.33 H, a ring 0.17. Everything is on the middle line. The pill is 4.4-7 H wide; never as narrow as its content.
   A short word may join the left thing (REC, Deep work, 0:08), never the right one. One thing only (camera on): left, the right stays empty.
2. **One colour for each activity**, on the icon and the number both: orange timer, green charging and calls, red recording and low
   battery, violet do not disturb, blue travel. Names are white, second lines grey. Music takes the cover's colour.
3. **Open, floating pill: the pill itself is the card.** No card inside it. 1.7 times as wide, 2.2 times as high (one row) or 4 times
   (timer). One row stays a full capsule with round keys that follow its ends (0.53-0.61 of its height, 0.2-0.24 from the edge). Higher ones
   have squircle corners. Order: left what or who, middle the words, right the action; the timer has a key on each side of the big time.
4. **Open, notch: the small row stays** exactly where it was, and the detail comes out under it. 1.5 times as wide, 2.7-3.4 times as high.
   Same edge for both rows (20-26 px on a 564-682 px notch). Two kinds of detail: text left and one key right (meeting, do not disturb), or
   keys left and the big number right (timer). A thin line parts two activities in one notch.
5. **Keys are round with an icon, not a word:** pause grey on dark grey, stop and cancel bright red on dark red, yes in full colour.
   A word only where an icon does not say it: Join, Turn off, +1 min.
6. **Progress is part of the shape:** a ring round the icon when small; when open, a line along the pill's own edge (timer), or a line
   that carries its number on a glowing knob (charging).
7. **Two at once:** the main one keeps the pill, the other gets a round bubble as high as the pill, 0.2 H to its right, with only its icon.
8. The pill is pure black. On a black background it gets a thin grey outline.

### What the second set adds (8 pictures, same day)

9. **Three steps, one content:** small, **hover** = the middle size, **click** = the full panel (Needt). The same ring, name and keys are in the
   middle size and the panel, so it grows and is never another thing. In the panel: tabs top left, the song as a small chip top right, one raised
   tile for what is running now, the rest a plain list on black.
10. **A bubble on each side:** one left, one right of the pill, 0.15-0.2 H away. A bubble is round for an icon or ring, a little wider
    (1.23 H) for a cover. The mic or camera dot is its own tiny bubble (about 0.33 H), outside on the right, never in the pill.
11. **Another way to open a floating pill:** the pill stays and a separate card comes under it, the same width, with a small gap (calendar
    under the time, weather under "Clear 18"). Music and calls grow instead: the pill becomes the card.
12. **The left thing stays, the right one tells the news:** the same earbuds on the left, on the right a battery ring, a person, or a blue
    "bring it back" key.
13. **Both ends may hold a pair**, an icon with its number close together (heart 87, drop 7.2, GC 92), at most 1.0-1.1 H wide. Mirrored: GC 92 |
    85 MT, the numbers inside, the names outside.
14. **Numbers are as short as they can be:** 15s, 45m, 1h, 3m, Lap 5. The unit is small, raised beside the number (1.8 MI) or under it (300 FT).
15. **The icon may sit in a filled capsule** of the activity's colour (package: 0.94 x 0.66 H), white inside.
16. **The outline on black takes the activity's colour**, dim (green in a call), not always grey.
17. **A call:** phone and how long on the left, the voices' wave on the right (1.0 H wide), green in one picture, yellow in the other; it looks
    like a colour for each speaker, which the pictures cannot prove.
18. **Something alive may live there:** the little cat sits low (its middle at 0.62 H) on the left, as if on the pill's floor.
19. The pill's width follows its content a little (4.6-6.4 H), the longest for a call.

## The island today, beside that

- The resting faces (`notchrest/*Face.qml`) are one centred row with 11-16 px between things: icon, number and name together, and often the
  clock as a third thing. With a face on it the island is 190 px (5.3 H), which is already in the pictures' range.
- The pop-ups (`notchevents/`, `notchnotifpop/`) put a lifted card *inside* the island (our Widget Strip design); their order is already
  the same: round icon, two lines, action right. Keys are words on the accent.
- The small row does not stay when something opens under it.
- A second activity has a bubble on the *left* (`IslandWindow.qml`, `leftKind`), only for a few kinds.
- Hover opens the dashboard (when that is on); there is no size between small and the dashboard for a running timer, music or recording.
- The island is tinted by the wallpaper (`Flags.islandMaterial`), not black.

## The outline (the owner pointed at it, 2026-12-29)

"Look at it and you can see a pattern. They are all straight lines. They are all straight and curved like a capsule. And look at the
notch. They have a fixed width and a fixed height."

| | In the pictures | Ours before 2026-12-29 |
|---|---|---|
| Notch, width | Kishi: 564 px for charging, timer and meeting alike (07 is the same at a larger scale); it only grows down | about 110-290 px small, by what is in it; 240 volume keys, 330 low battery, 424-464 cards and messages |
| Notch, height | small row 46 px; with one row under it 121-124 | 36, 38 or 40 small; 58, 68, up to about 164 |
| Notch, corners | bottom 0.33 of the small height (15 px of 46), 28 when open; the top runs out into the screen's edge in a small curve (7-9 px) | bottom half the height (18), at most 34; the top meets the edge at a right angle (only the dashboard has the curve) |
| Capsule | straight top and bottom, both ends half circles, also when open (4.43 : 1); small 4.6-6.4 : 1, mostly 5.5 | half circles up to 68 px high, above that a box with 34 px corners |

Needt's notch does widen on hover (456 to 700). So: one size small, one size open, never one for each thing.
Drawn for the owner: notch 356 x 36 small and 440 x 97 open, corners 14 and 22, top curve 6; capsule 196 x 36 and 344 x 78.
To put things at the two ends (not done), each face (`notchrest/*Face.qml`) has to stand there in place of a centred row.
Still open: a message with a reply field needs more than 97 px; the face alone on a 356 px notch.

## The exact size (built 2026-12-29)

The owner: "a specific height and width ... it cannot be changed, cannot be modified ... make it use my screen size and make it small mid";
only the dashboard's size is theirs to set, and pop-ups may differ. "Before we start rearranging how it renders notification, low battery".

- One file has it: `qi/yemi/notchsize/size.js`. Height = a thirtieth of the screen's height (36 on 1080; 30 to 44, the bar's strip), and
  everything else in proportion to it. On the owner's screen exactly the four sizes above; at rest the island is always the **small** one.
- The **middle** size is in that file and in its test. Charging and low battery open to it (see "The bot's rules", 5).
- Settings has no slider for it any more (Advanced: "Closed height", "Smallest closed width"); what was saved for `pillHeight`, `pillMin`
  or `radius` no longer changes the closed island. `radius` still rounds the larger pop-ups.
- What is in it is still a centred row. In the capsule, what does not fit is made a little smaller (`fit`), never cut.
- A pop-up is as large as before, but never narrower than the closed island, so the volume strip and short messages are 356 wide on the notch.
- The notch's top runs out into the edge in a small curve (`notchTop` in `IslandWindow.qml`), as the dashboard's does.
- Test: `tests/qml/notchsize.sh`, the real window with every look of every state, both shapes, two screens.

## It stands still (built 2026-12-29)

The owner: "animations that make the notch and the island to bounce ... every time I open my console, the notch bounces. It's not supposed
to be like that." Recorded with the whole shell in a real, sealed Hyprland: a workspace change pushed it 15 px sideways, swelled it by 4 %
and made it 4 px higher; the pointer on it, a press and a failed command moved it too. A terminal opened on the same workspace did not.

- The outline no longer swells, swings, squashes, shakes or follows the pointer. It only changes size, straight to where it goes, never past it.
- A strip on it (workspace, volume, Wi-Fi) is as high as the island: 36, no longer 38 or 40.
- The dashboard opens without going past its size, and on closing no longer dips below the island's own.
- What is **on** it still moves (sparks, glow, ripples, the face, the numbers), and so does the bubble beside it when an app opens.
- `IslandConfig`'s `jelly`, `rubber`, `magnet`, `shake` and `anticipate` do nothing any more. Settings, Animations: Full, Calm and Minimal
  differ in sparks, ripples and glow only.
- In code: `islandstill` and `dashstill` in `qi/tools/qi-yemi.py`. Test: `notchsize.sh` looks at the outline on every frame.

## From notch to island and back (built 2026-12-29)

The owner: "when I switch from notch to island, it doesn't morph. The morph animation is very bad ... I can even see the lag behind the morph."

- Before, only the width moved. The gap above it, the round corners and the small curves at the edge jumped at once, and the capsule's body was
  drawn a moment later than what is on it (rosa's "goo", which melts blobs together, was told the new size after the frame).
- Now one clock has all of it (`between` and `hang` in `qi/yemi/notchsize/size.js`; `shape` in `IslandWindow.qml`), 0.48 s, soft at both ends, no
  bounce: the small curves go in, it comes away from the edge and its top corners get round, and it gets narrower all the way; the bot stays at its
  end. Back is the same the other way round. No movement (Reduce motion, Game mode): at once.
- The capsule is drawn by the same exact body as the notch. The goo is there only while something melts into the island (a bubble beside it).
- In code: `shaped` in `qi/tools/qi-yemi.py`. Test: `tests/qml/notchshape.sh` measures the island in pictures, frame by frame.

## The small bot (built 2026-12-29)

The owner's picture (Halo: a small face at the left end, five dots or sound bars at the right): "that's how I want the bot on the notch to
look like"; the large face in the middle goes. On the capsule: "we're not putting it on the left and right side". And: "you do not need to put
the blush on everything ... when it's smiling", the rest is eyes and mouth.

- **Notch and capsule:** the bot (21 x 15) at the right end, nothing else. Later the same day the owner had the five dots that stood there
  taken off ("remove the recording icon ... the bot sits there, do the same on the capsule too"); they were never live. They are in commit
  `f6b8e98d` (`SoundDots.qml`), should they come back.
- `qi/yemi/notchbot/`: `bot.js` (the drawing, measured on the picture; its test `notchbot.test.js`), `BotFace`, `ClosedBot`.
  The names of the 28 expressions, the scripts and when it shows are still the face's own (`qi/yemi/notchface/faces.js`). "Calm" and "Happy" are
  the picture's two faces; the other 26 are drawn after them. Blush: happy, excited, cheeky, in love, kiss, flirty, starstruck.
- It has its own page: Settings → Bot (`BotPage.qml`), with a switch (`Flags.islandBot`) and its scripts.
- **Open, the owner's rules needed:** the bot on the capsule comes up only at certain times ("a smart thing", "some rules and some logic behind
  it so that it won't distract" from what else goes on there).

## The bot's rules (the owner's, begun 2026-12-29)

"I'll be giving the first main logic behind it. Then as we build for each other component, we adjust the logic."

1. **The bot makes way.** When a message needs the island (a pop-up, a notification), the bot does not just vanish: it goes down inside the
   notch and covers itself with a blanket ("just a cute fancy quick animation"). Then the message comes down. The same on the capsule.
2. **Low battery shows on the island too**, also in the Mac style, where the bar already says it: "just for attention sake, the user should
   know battery is truly low". (Until now the island kept quiet there: `bar/speak.js` quiet.) The layout is the owner's picture (the iOS sheet
   and `8293fe92`), on notch and capsule alike, at the small size: "Low Battery" white at the left; at the right a red number, then the battery at
   the very end. Measured in H: text 0.36, battery 0.80 x 0.43 with corners 0.14, 0.13 between number and battery, ends 0.38 and 0.30.

Blanket preview shown 2026-12-29 ("that's nice but that's a whole custom low battery animation"), not built. Mine in it, to be confirmed: startled first; the blanket in the accent colour with
dots; it peeks once over the edge; 1.75 s until the message, which stays 3.6 s; afterwards the bot peeks out and smiles (the owner did not say
how it comes back).

3. **Charging and low battery share one layout** (the owner, 2026-12-29, over rule 2's one row): "we would keep that layout of the charging as the
   main, anything that has to do with charging, so the low battery would take that position too, battery at the left and percentage at the right".
   It is the Kishi charging picture: the island grows to its middle size (notch 440 x 97, capsule 344 x 78). Notch: a small row (battery left, % right),
   under it the large battery, name and time, large %. The capsule has only the large row. Green charging, red low.
   In H, the notch: small battery 0.84 x 0.41 at 0.43 from the left; large 1.64 x 0.90, its middle at 1.80; words at 2.62, sizes 0.42 and 0.34; numbers
   0.44 and 0.69, ending 0.46 from the right. The capsule: battery at 0.78, words at 2.95, the number ends 0.86 from the right.
4. **How it gets there: a flip**, round the middle where the notch rests, while it grows; "or we could make just the bot flip on the left and
   percentage drops in as soon as the notch or the capsule expand". The capsule is smaller: adjusted slightly. Three previews shown: (1) the island turns round like a door, (2) it flips over downwards, hinged at the screen's edge, (3) only the bot
   rolls to the left, turns over and is the battery, and the number drops in. Afterwards it shrinks to the small row for a second, and the bot is back.

   The owner's answer (2026-12-29): "I love the last one way better, but my flip wasn't the one you did, I don't mean the entire notch or pill to
   flip ... the flip kind but the notch is still where it is". So: **the outline never turns, it only grows; what is inside flips.** Way 3 is the
   base. Four more previews shown: (A) way 3, with the words and numbers turning over in their places instead of dropping, (B) the
   inside turns over like a card, (C) it folds at the middle like a flip clock, (D) it rolls up like a drum.

5. **All four, at random** (the owner, 2026-12-29: "All 4 of them are perfect, build it and we add a script that makes them display on random, hope
   that won't be too much for the shell ... That's how we design some of the rest notification"). **Built** (`quickshell/qi/yemi/notchflip/`; the
   window through the patches `flips`, `rosaflippill`, `rosaflipwindow` at the end of `qi-yemi.py`):
   - `flip.js`: the times, and `pick`: any of the four but never the same twice in a row; two screens show the same one.
   - `FlipMessage.qml`: when it comes and goes. Only the picked flip is made (`FlipRoll`, `FlipCard`, `FlipClock`, `FlipDrum`) and thrown away
     afterwards; nothing runs while it stands still. `FlipSay` is the message's side, `FlipBot` the bot's. A message is plain data (title, line under
     it, number, level, tone, the bot's mood: `notchpower.js` `message`), so the next notifications can use the same four flips.
   - Measured (2026-12-29, the real island on an invisible screen): the memory went up by about 10 MB with the first message and stayed there over
     eight, all four flips among them; the processor does about 13 % of one core more while a message is there, nothing afterwards.
   - All of the battery's messages show on the island in the Mac style too (the charger in, out and full, the levels); the bar's button goes on
     saying them as well. 5 % stays until the charger is in, and lets a volume change or a
     notification by; plugged in while it warns, it turns green where it is. A press opens Home, and hides 5 % for a minute.
   - If something else was on the island (music, a clock), that is what comes back, not the bot. No movement (Reduce motion, Game mode): it is there at once.
   - Mine, to be confirmed: charging is there 3.3 s, 20 % 4 s, 10 % 6 s; the small row stays a second; the bot is excited for the charger, uneasy
     for a low battery, glad when it is back; the words "Full in 1 h 5 min", "Plug in soon", at 5 % "Plug in now".
   - The Saver key of the old card is not in the owner's picture, so it left the island with the card (`quickshell/attic/old-battery-card`): power
     saver still comes on by itself 30 s after an ignored 10 % or 5 % warning, and it is on the bar's Battery card.
   - The blanket (rule 1) is not used here: the flip takes its place. Kept as an idea for another message.

## One design for each thing (the owner, 2026-12-29)

"The four distinct cards we made are, to me, just a waste of time. I gave you the design layouts for everything. We'll be having one distinct for everything."
- Every message and every running thing has **one** design, laid out as in the pictures above, and **one fitting animation** ("not exactly like the flip,
  but with a nice fitting animation"). The four flips are the battery's.
- The several designs each thing had are **packed away, not thrown away** (`quickshell/attic/`, one folder each with a README), as their one design
  replaces them. Done: charging and low battery (`old-charge-faces`), the first face (`old-face`), the first battery card (`old-battery-card`).
- Order: battery (done), the bot's own page (done), **music (drawn first)**, then the rest one by one.
- The battery's words: the charger out says nothing, only the percentage. Above 20 % a level is news, in amber ("Half Battery"), once, and only when the
  battery came down to it. The levels are picked in Settings → Dynamic Island → Battery messages (`notchpower.js`: `LEVELS`, `speaks`).

### Music (drawn, approved and built 2026-12-29: `qi/yemi/notchtune`)

- Small: the cover at the left (0.64 H), five bars in the cover's colour at the right, the middle empty. Paused: the bars lie down to dots.
- It starts: the bot's two eyes become two of the bars, the cover rolls in from the left end like a record, and the island opens to its middle size
  for about 5 s: song, artist, two round keys (pause, next). Notch: the small row stays, the words and keys under it. Capsule: one row.
- The next song: the new cover pushes the old one out, the names change, the bars take the new colour, and it stays small: **it opens only when
  music starts** (owner, 2026-12-29: "the queue will not keep repeating and mounting over and over again"). It stops: the bars are the bot's eyes again.
- Claude's picks, for the owner to correct: with next pressed on the open island it stays open 3 s more to read the new name; a player that is away for
  less than 10 s between two songs has not stopped. Not again for the same song, and not after a volume change, a battery message or the dashboard.
  The pointer on it keeps it open. A press on a key does only that; a press anywhere else opens the dashboard as before.
  Paused, the dots stay 6 s, then the bot is back. With a timer, a call or a recording on the island the music stays the circle beside it.
- The bot looks excited for a second before it makes way (Settings → Bot, "Music plays"; it was excited 1 s and whistling 5 s).
- Not decided: hover opens the middle size (now a press opens the dashboard and hover does nothing).

### Notifications and the bells (owner, 2026-12-29)

- An arriving notification sits **straight on the island, without a tile of its own**: it is a quick message, not a card of the dashboard
  (`qi/yemi/notchnotifpop`, looks drop and glance). It is 18 px lower than before. Only the look "stack" keeps its tiles, as the cards lie on each other.
- Claude's picks, to correct: without the tile there is no coloured edge; a favourite shows its filled star, an urgent message a red title.
- **A bell only for a notification.** A bell was the picture for "I do not know this": the circle at the left when an app opens (now the app's own
  icon, on a dark ground on the notch too), and for a moment every message that left, such as the workspace (now it leaves as what it was).

### Workspaces (built 2026-12-29, `qi/yemi/notchdesk`)

The island stands still and the strip of numbers is gone (packed in `attic/old-workspace-strip`). The bot changes the number beside it, at its left, on
the notch and the capsule; the number stays about 2 s. The owner saw four and said "the preview you gave me is okay, go ahead and build": all four are in,
at random, never the same twice running: a spell, a bomb, a bump (the bot bumps the old number away; going back, the new one bumps it over to the
bot), a swallow (it swallows the old one and blows the new one in a bubble).

- Several changes quickly after each other are one trick, and the number follows. The same trick on every screen.
- A message, the battery, the dashboard or an open song takes the island at once, and no trick comes over them.
- Claude's picks, to correct: over the clock, the timer or small music the bot comes, does it and goes; with the bot switched off only the number shows,
  in the middle; a workspace with a name shows its name, cut when it is long; reduce motion: the number is there, and gone, at once.
- Settings → Dynamic Island → Workspace pop-up switches it off, as before.

### The light round the edge (owner, 2026-12-29: "I love it, but I don't see it that often"; `qi/yemi/notchlining`)

- The silver light (rosa's `IslandRim`, "shimmer") ran only while a wallpaper was being applied and on the full hour. Now it runs once round the island each
  time something it had to say is over and it is back in its own shape: a wallpaper, a notification, the battery, music that began, and other messages.
- Claude's picks, to correct: not after volume, brightness, caps lock, the keyboard layout or a workspace (you do those many times in a row); one lap for
  several messages; a new message ends it; not after closing the dashboard. Reduce motion and Game mode: no light. It keeps its colour, the wallpaper's.

### Volume and brightness (built 2026-12-30, `qi/yemi/notchlevel`)

Owner: "A should be the default, and D should be when I'm on low battery mode or power saving mode, or I dial down the animation myself."

- **A, the straw**, for volume, brightness and the microphone, from the keys, the bar or a device, on the notch and the capsule. The outline does not move.
- **D, the toss**, instead of it while Power saver is on, or on battery at 20 % or less, or when the animations are turned down in Settings → Rendering:
  Animation duration below 1.0×, or Looping effects off (its "Power saving" profile does both). It is looked at when the strip comes, never half way.
- Measured (one core, 2026-12-30): the straw 8 % while it is up, 14 % while you press; the toss 0.4 % and 10 %. Neither exists when it is not shown.
- Claude's picks, to correct: muted, or at 0, the bot sleeps ("Off" when muted); above 100 % the strip is full and orange; over the clock or a timer the bot
  comes and goes with it; with the bot switched off the strip runs to the end; Reduce motion and Game mode: it is there, and gone, at once.
- Held open, the island stays as it is and the bar at the screen's edge shows the level (docs/ISLAND-DASHBOARD.md). B and C were not chosen. The four ideas as drawn 2026-12-29:

Owner: a thin rectangular strip comes out, with a fluid in it, or with the bot as two small ants that drag something along it; unsure what
to show when it goes down. It should play with the bot, clean and neat, in the reference layouts. The owner picks from the drawings (a film, notch and
capsule). The island keeps its size in all four; icon and number left, the strip in the middle, the bot right:

- **A, the straw:** a fluid in the strip, a straw from it to the bot. Up: it drinks and the fluid comes to it. Down: it blows, bubbles push the fluid back.
- **B, the two small ones (the owner's ants):** the bot's two eyes jump down, grow legs and pull a ball along the line. Down: they push it back. Then they jump home.
- **C, the ride:** the bot sits on the line as its knob. Up: it rides along and leaves light behind. Down: it slides back. On the notch the number is at the right.
- **D, the toss:** a press up, the bot throws one drop in (a spark; a note for volume). A press down: one comes out and it eats it.

### The 38 designs (approved and built 2026-12-30, `qi/yemi/notchshow`)

The owner: one design for each thing the island shows. Drawn on 2026-12-30 (`docs/island-drawings/`), then "Now build them". The first faces and strips are in
`quickshell/attic/old-rest-faces`. Small is the closed island (356 x 36, capsule 196 x 36), middle is 440 x 97 (344 x 78); the outline only grows, what is inside moves.

- **What keeps running (1 to 11, small; middle for about 3 seconds when it starts):** clock, timer, stopwatch, Pomodoro, meeting soon, screen recording, camera and mic,
  downloads and copies, Do Not Disturb, stay awake, running hot.
- **Messages (12 to 38):** timer finished, alarm, reminder, phone call*, screenshot, copied, download finished, command finished, printing*, updates ready, recording saved,
  an app did not open, file tray, caps lock, keyboard language, sound output, a mouse's or keyboard's battery, new wallpaper colors, weather, welcome back, Wi-Fi, Bluetooth,
  messages waiting*, VPN, USB stick, your screen is shared*, second screen. (* stays small afterwards.) Copied, tray, caps, language, output, device battery, colors,
  Wi-Fi, VPN and messages waiting never open the island. Wi-Fi, Bluetooth and messages waiting are for the island used alone: on the Mac style the bar says them.

**The files:** `show.js` the rules and the words (which one, how long, what is said, where the round keys are), `designs.js` each design, `draw.js` the icons, the bot and the
progress line, `NotchShow.qml` the stage (one Canvas), `ShowFeed.qml` what is going on now, `ShowNews.qml` new messages (USB, a second screen, a share, a saved recording).
To add one: a line in `KINDS`, its words in `data`, its drawing in `designs.js`, a sample in `tests/qml/notchshow.sh`.

**The line that shows progress** (the owner): on the notch it starts at the very top of the left side and goes down, along the foot and up the right side.

**Claude's picks, for the owner to correct:**

- A press on a small one that has keys opens its middle size; the next press goes where it always went (its page, or Home).
- The bot leaves while something runs, and stays for the clock, Do Not Disturb and messages waiting. The clock opens by itself only when the hour strikes.
- Order: messages first; then no internet, meeting, Pomodoro, timer, stopwatch, screen share, camera and mic, running hot, progress; and, only without music, printing, Do Not
  Disturb, stay awake, messages waiting, clock.
- On the capsule the line starts at the left tip and goes over the top. Recording can really pause (the parts are joined at the end). Printing counts documents, not pages.
  The X on a download only puts it away; it goes on. While a recording runs under something else, a small red dot stays.
- Each thing has its own color, not the accent. In Settings, Island designs, each line is now On or Off.
- On a little battery, power saver or animations turned down, nothing moves by itself; with reduce motion nothing moves at all.

### Music beside something that stays (owner, 2026-12-29: to do, a picture is coming)

When the battery, the volume, a timer or anything else that stays long is on the island while media plays, the media player moves to the **right of
the island** (not "small again afterwards", which was Claude's rule). The owner sends the player's picture; do not design it before that.

## The owner's to say

- Which states, and in what order. Replace the present faces, or one more look beside them.
- Whether hover is the middle size and a click the dashboard, as in Needt (picture 24).
- Whether a floating pill grows into the card, or stays with a card under it (both are in the pictures).
- Black, or the wallpaper's tint as now. The clock on running activities, or not. The face on the empty middle, or not.
- Lifted cards inside the island as now, or the pill itself as the card.
