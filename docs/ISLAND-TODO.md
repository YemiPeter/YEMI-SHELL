# Island dashboard: what is left (owner's list, 2026-12-24)

The owner's working list for rosa's island (the YEMI-SHELL-style dashboard island). Work goes one item at
a time: a preview first, the owner's OK, then the build, a live recording, and a tick here. When one item
is done, the next one is proposed from this list.

## The plan after the island (owner, 2026-12-26)

v1.0.0-beta.2 is the island release, not finished yet. The order from here: (1) finish the island (this list),
(2) the whole Mac-style desktop, (3) redesign Settings, (4) back to the original pill bar and its
redesign. Then the setup is complete.

**Update (owner, 2026-12-28), the order now:** (1) the bar, almost done: the owner gives a series of things to polish and a series of
rules (logic) for how it behaves; (2) polish the island itself; (3) Settings, page by page: the owner tells how each thing behaves and
moves, and the page gets the buttons for it. Nothing is polished or decided ahead of the owner's list.

## The one design for the whole island

Every card and pop-up on the island follows the **Widget Strip design** (look C, owner 2026-12-24; details
in `docs/ISLAND-DASHBOARD.md`, "Widget strip"), so the island looks like one thing, not a mix:

1. **Raised, not flat:** each card is lit from the top (lighter top, darker bottom) with a soft shadow all
   round it, a little deeper below.
2. **Rectangles with rounded corners, never ovals:** 20 on a card, 30 on the island behind it.
3. **One calm stage:** a darker grey island (#17181b) with the same space on every side (22 px).
4. **One card language:** the same card height, a small grey title top-left, one accent icon top-right,
   the main thing big in the middle, pills or one round key at the bottom.
5. **The owner's colours:** the accent comes from the wallpaper.
6. **Notch mode merges with the screen top** (owner, 2026-12-25): with rosa's surface mode "notch", nothing
   on the island may round its top corners or draw an outline at the top; rosa's wings (the flares into the
   screen edge) take the island's own colour (patches `rosanotchmergedash`, `rosanotchmergepop`). Check new
   cards in notch mode too, not only as a floating capsule.

Shared values (colours, corners, spacing, shadows, the text-size scale): `qi/yemi/islandstyle.js`; read them,
do not hard-code. Code to reuse: `qi/yemi/notchwidgets/LiftCard.qml` (one lifted card), `RaisedKey.qml` (a round key), `notchwidgets.js squircle()`,
`notchhome.js liftView()` (add a view there to give it the grey island and smaller corners), the grey island
and corners in `qi/tools/qi-yemi.py` (`rosawidgetgrey`, `rosawidgetcorners`).

## 1. Redesign what is already the owner's (into the Widget Strip design)

- [x] Widget Strip (the design itself)
- [x] Home (layout A, 2026-12-24: six lifted cards, the grey island; Home and Calendar 34 px taller)
- [x] Stats (layout A, 2026-12-25: every tile a lifted card, the grey island, margins fixed when scaled)
- [x] Calendar (layout B, 2026-12-25: the month, a date card with the day's weather, the day's plan)
- [x] Music (layout B, 2026-12-25: a big artwork card beside the player card, raised keys, grey island)
- [x] Pop-ups: volume and brightness, power (charging, full, low), Bluetooth, Wi-Fi (look A, 2026-12-25: the notch turns grey, icons on raised keys, details on lifted pills)

## 2. Rosa's dashboard pages not replaced yet

- [x] **Extensions** (replaces rosa's Command Center, 2026-12-25): Droppy's sliding row of big 3D app
      icons (`qi/yemi/extensions/`). The owner's list: Screen record, Colour picker, (Text grab, removed 2026-12-26), Pomodoro,
      Timer, Stopwatch, Stay awake (opens the Stay awake page), Calculator, Notes, Clipboard, Emoji, Night light, Do not disturb,
      Settings. A tool opens on its own (the row steps away): a header with a back key, the tool's icon and
      name, over its lifted card; back returns to the row (owner, 2026-12-25).
      Left: no way yet to reorder the icons on the island (the order is saved in `Flags.islandExtensions`).
- [x] **Weather** (layout C, 2026-12-25, replaces rosa's forecast page 1; `qi/yemi/notchweather/`): a "now"
      card with rosa's moving sky (sun glare, drifting clouds, fog, snow, stars; the island draws its own
      falling rain), the next 4 hours; four tiles (feels like, humidity with the dew point, wind in words,
      the next sunrise or sunset); the week as a list with cold-to-warm bars on one scale. Opens from the
      Widget Strip's weather card, Home's weather card and the weather on Calendar's date card (the city
      line on Home still changes the place).
- [x] **Notifications** (layout B, 2026-12-25, replaces rosa's list page 4; `qi/yemi/notchnotif/`): apps down
      the left with their counts (newest first), Do not disturb and Clear all under them; the chosen app's
      notifications on a lifted card (the newest open with its message, picture, reply box, Open and its
      buttons; tap another to open it; swipe or X to dismiss; Open app, Clear).
- [x] Notifications layout C, "stacks" (2026-12-25, `NotifStacks.qml`): a card stack per app on a sliding row
      (newest card on top, two peeking, "+N"); a tap spreads it out wide, the others slide away; Back folds.
      Chosen by `Flags.islandNotifLook` ("apps" = B, the default; "stacks" = C).
- [ ] Settings switch for the Notifications look (B or C) (owner: later).
- [x] **Camera mirror** (layout A, 2026-12-25, replaces rosa's page 5; `qi/yemi/notchcamera/`): one lifted card;
      the camera stays off until "Open camera" and goes off on Stop or when the island closes; a green
      "Camera on" dot while live; keys Mirror (mirrored / true view), Light (a ring light round the picture),
      Snapshot (saved to Pictures) and Stop. Opened from the Widget Strip's camera card.
- [x] **File tray** (2026-12-25, replaces rosa's tray page 6; `qi/yemi/notchtray/`): three looks, all built:
      B "big" (default) the chosen file big with Open/Look/Copy/Share/ZIP/Remove keys and every file as a
      tile; A "shelf" a row of lifted file cards with pills; C "list" a file list, the chosen file's keys and a
      drop well. Every file keeps rosa's tap, drag out, drop on folder and right-click menu. The look is
      `Flags.islandTrayLook` (`big` / `shelf` / `list`).
- [ ] **Settings: switch the File tray look** (owner, 2026-12-25: "we'll put a way to switch between them in
      settings later; put it in the to-do so we won't forget"): a choice of Big file (B) / File shelf (A) /
      File list (C) in Settings that sets `Flags.islandTrayLook`.
- [ ] **Settings: switch the Sound sources look** (owner, 2026-12-25: "add a button just like the rest
      later"): Devices + apps (B) / Mixing desk (A) / App list (C), setting `Flags.islandSoundLook`. Same kind of switch for the other cards
      with looks (Calendar month looks, Notifications B/C, music look).
- [x] **Sound sources** (2026-12-25, replaces rosa's page 10; `qi/yemi/notchsound/`): every app's volume and
      mute, apps using a mic, rosa's 200 % boost and reset, plus where the sound goes and the all-sound volume.
      Three looks, all built: B "devices" (default) device card + app rows; A "desk" a mixing desk of fader
      cards; C "list" app rows that fill like bars + Output, Microphone, Boost, Reset tiles. The look is
      `Flags.islandSoundLook`. Opened from the new Sound icon in the Extensions row.
- [x] **Clipboard** (2026-12-25, replaces rosa's clipboard page 7; `qi/yemi/notchclip/`): filters (all, favourites,
      colours, links, pictures, code, text) and search; layout C "board" (the default): pinned clips on a wide
      card, the rest as a board of small tiles (hover: pin, favourite, remove); layout A "row": a sliding row of
      cards with Copy, pin, favourite, remove. A tap copies and marks the clip "Copied". Clear all (tap twice:
      "Tap again to clear") empties the whole history, pinned clips too. `Flags.islandClipLook`.
- [ ] A button to switch the Clipboard look (board or row) (owner: later).
- [x] **Live activities** (2026-12-25, replaces rosa's page 11; `qi/yemi/notchlive/`): what runs now from the
      shell's services (recording, timer, focus, stopwatch, music, the next meeting, downloads, other apps,
      stay awake, night light, Do not disturb, the file tray), most urgent first, each with its own keys.
      Layout B "list" (default): slim rows; a tap opens a row into a full card that grows from it, Back folds.
      Layout C "hero": one big card, small cards beside it; a tap on a small card makes it the big one.
      `Flags.islandLiveLook`.
- [ ] A switch for the Live activities look (B or C) (owner: later, with the other look switches).
- [x] **Storage** (2026-12-25, replaces rosa's page 14; `qi/yemi/notchstorage/`): a disk card (used, free of
      total, rosa's dotted bar, warm when nearly full), the biggest folders (measured with du, read only; a tap
      opens the folder), and tiles for rosa's Clean up review (caches and logs to Trash), Previews (clear) and
      Apps (list, uninstall after a confirm). Opened from the Widget Strip's storage card.
- [x] **Stay awake** (2026-12-25, replaces rosa's page 12; `qi/yemi/notchawake/`), on the shell's one keep-awake
      switch (the bar's coffee cup too). Look A "ruler" (default): the countdown and rosa's drag ruler, quick times,
      Start / Stop. B "dial": a dial you turn (one turn is two hours), - and + by five minutes. C "cup": a coffee
      cup that empties as the time runs out, and Today (how long it stayed awake today, counted by
      qi/services/KeepAwake.qml in ~/.local/state/yemi-shell/awake-today.json). While on, a new time restarts it.
      The one main Stay awake card (owner): the Widget Strip's card (its switch still toggles), the Extensions icon
      and Live activities' Open all open it.
      `Flags.islandAwakeLook`.
- [ ] A switch for the Stay awake look (A, B or C) (owner: later, with the other look switches).
- [x] **Widget detail pages removed** (owner, 2026-12-26): rosa's "open this widget bigger" page (page 13) is gone,
      with the rosa widgets never converted (stocks, sales, break reminders). A system-stats activity opens Home's
      Stats view instead.
- [x] **AI page** (owner, 2026-12-26, in place of rosa's AI stats; `qi/yemi/notchai/`, on rosa's spare page 9):
      Claude's 5-hour and weekly limits, and the coding agents (Claude Code, OpenCode, Kilo, Goose, Amp) read by
      `scripts/agent-sessions.py` (read only). Three looks, all built: A "sessions" (default) Claude card + every
      agent's latest sessions; B "agents" a Claude strip + one card per agent; C "today" Claude card + today's
      numbers + the latest sessions. The look is `Flags.islandAiLook`. Opened from the AI icon in Extensions.
- [ ] A switch for the AI page look (A, B or C) (owner: later, with the other look switches).

## 3. Rosa's pop-ups on the island not redesigned yet

- [x] **Notifications arriving** (2026-12-26, `qi/yemi/notchnotifpop/`, in place of rosa's notification card; the
      corner banners are off while rosa's island runs, so every notification comes through the island). Three looks,
      all built, `Flags.islandNotifPop`: A "drop" (default) the notch drops into one lifted card (who, the message,
      a reply box for chat apps or Open and the app's buttons, X, "+N more"); B "glance" one line (icon, words) that
      grows into the card on hover or a tap; C "stack" the card with the others peeking behind, arrows, "2 of 3",
      Clear all. The notch turns the island's grey like the other pop-ups.
- [ ] Settings switch for the notification pop-up look (drop / glance / stack) (owner: later).
- [x] Calls (incoming, ongoing)
- [x] Timer, alarm and reminder
- [x] Screenshot taken (2026-12-26, `qi/yemi/notchevents/ShotPop.qml`): the picture (tap opens, drag out),
      "Saved to <folder>", Edit (satty, else swappy), Copy, Folder.
- [x] Screen recording
- [x] Print job sent / done
- [x] Clipboard "copied" (text, image, files)
- [x] Command finished (a long terminal command)
- [x] Device battery low (mouse, keyboard; rosa's card is buggy)
- [x] Weather alert ("rain soon")
- [x] Caps lock and keyboard layout
- [x] Workspace switch
- [x] Audio output changed (headphones, speakers)
- [x] Do not disturb on / off
      (2026-12-26, `qi/yemi/notchevents/`, in place of rosa's ActivitySurface; patch `rosaevents*`): the quick ones are a
      pill in the grey notch (icon key + words; the workspace switch a row of numbers with the new one lit and named);
      the others one lifted card (icon key, the main thing big, what it is under it, its key: Pause, Stop, Dismiss,
      Weather; a call Decline / Accept; a device a charge bar; the timer +1 min; a sound output change a card with
      Switch back; Do not disturb off "· 3 held back", counted by qi/yemi/notchevents/EventMemory.qml).

## 3b. New notification cards (owner, 2026-12-26: "go with the build")

- [x] **Code card** (`notifpop.js findCode`): a notification with a sign-in code (code, OTP, verification, PIN, 2FA,
      sign in, log in + 4 to 8 digits) shows the code big with Copy code (copied only on the key).
- [x] **While you were away** (`notchevents/EventMemory.qml`): coming back after 5 minutes idle (the lock screen
      too) with new notifications shows "Welcome back · 9 new" with a pill per app and Open (the Notifications page).
- [x] Progress card: apps that send a progress value (the "value" hint) show a bar on the card that fills as the
      notification is replaced.
- [x] Remind me later: the clock key on a card offers 15 min, 1 hour, Tonight (20:00); it comes back on the island
      then (kept until the shell restarts).
- [x] Favourite people (`Flags.islandFavourites`): the star on a card adds or removes the sender; their notifications
      get through Do not disturb with a warm edge. A list to edit in Settings comes with the look switches.
- [x] System updates: checkupdates (read only) 2 minutes after start and every 6 hours; a new count shows
      "12 updates ready · linux, mesa, firefox +9"; Update opens kitty, which shows `sudo pacman -Syu` and runs it
      only after Enter (the owner types the password).

## 4. Left over from earlier work

- [x] **Island material** (2026-12-26): `Flags.islandMaterial` "solid" (the island's grey) or "dynamic" (the default:
      the grey leaning 45 % toward the wallpaper's dominance scheme, like the original pill). Read through
      `singletons/IslandTint.qml`; the resting island is no longer black.
- [ ] Island material later (owner): "transparent" (with colour), "glass"; and a Settings switch for the material.
- [ ] **Later (owner, 2026-12-26): Home's edit layout, with agent widgets.** Home's cards become widgets the user
      picks in an edit layout. One widget box per coding agent found on the machine (Claude, OpenCode, Kilo, Goose,
      Amp, Codex, Gemini, and any added later), so the user chooses which agent sits on Home instead of always
      Claude. The pieces exist: `notchai.js` `agentCard()` gives one agent's numbers, `chips()` lists the agents on
      the machine. Today the Home Claude card only opens the AI page on Claude.
- [ ] **Revisit (owner, 2026-12-25): low battery tap.** A tap hid the old card, but Home showed about 3 s later. The card is gone
      (2026-12-29, it flips in now, without a Saver key). Test again: one tap, does Home open at once?
- [x] Music: long titles scroll (on hover) and more than 4 speakers scroll (both were already built); switch
      between players (2026-12-26: a pill left of the controls when two or more players are open)
- [ ] Music: tiny music view in the closed notch; word-by-word karaoke lyrics
- [x] Stats (2026-12-26): ping in the network footer; a Power tile (tap: Saver, Balanced, Performance) in place
      of Load (the load is under the uptime); a quit key on each busy app (tap, "Quit?", tap again)
- [ ] Stats: heat warning on the closed island
- [x] Brightness and volume controls on the island (2026-12-26): a Display card (brightness, Night light, warmth,
      quick levels) and a Volume card (volume, mute, outputs, mic, apps playing) on rosa's page 13, from two new
      Extensions icons. Three looks each, C the default (Display `horizon`, Volume `wave`; A `dial`, B `faders`).
      On by default (`Flags.islandDisplayCard` / `islandVolumeCard`).
- [x] Power card (2026-12-26, look B "tiles" only, the owner's pick): Lock, Sleep, Restart, Shut down on four
      tiles (Restart and Shut down need a hold: a red ring fills), the battery ring, the power mode (Battery saver,
      Balanced, Performance) and Log out (hold). From a Power icon in Extensions; on by default (`Flags.islandPowerCard`).
      Also a Power button on Home, behind the arrow next to the battery (owner, 2026-12-26).
- [x] Settings: a switch to turn the Display, Volume and Power cards off (2026-12-27), and to pick their look (the edit key). The owner
      wants them for the single-island style above all; in the Mac style they are on now but can be turned off
      once the switch exists. The single-island style (modules/island) should get the same cards when it is worked on.
- [ ] Volume: a setting to choose the volume pop-up (strip or edge pill; Auto today)
- [ ] From the references: live activities in the closed notch (music bars, timer, "meeting in 4m"); a
      full Claude card; a devices card
- [ ] Settings switches the owner said "later" to: the music look (3D / clay / glass), the volume display

## After the island (owner, 2026-12-26: "document it for later, after we're done with the island")

- [ ] **Rename everything.** The shell is the owner's own now: remove the borrowed names (Rosa, Quickintosh and the
      others) from files, folders, settings and words on screen. Quickintosh was only a reference and a starting
      framework. **Quickintosh: done 2026-12-28** (`qi/tools/rename.py`; only the licence credits keep it). Left: Rosa,
      latto, pibble, NotchBar.
- [ ] **Three styles, kept apart.** (1) The **pill**: the owner's original, very first YEMI-Shell. (2) The **single
      island**: the island only, no left or right bars (ported). (3) The **Mac-style desktop**: the full desktop with
      the dynamic island and the empty left and right bars the owner will redo in their own style (ported; worked on
      next). Put each feature in the style it is for; don't double a control a style already has.
- [ ] **The single-island style gets the Display, Volume and Power cards** (it has no other way to change brightness
      or volume); in the Mac style they are on now but can be turned off once the switch exists.
- [ ] **"Solid" is not black** (owner, 2026-12-29: an earlier session turned everything under Solid to solid black, which they did not want; they went for an
      ash gray background, and for the dynamic colour, which is on now). What it is today: Solid is a very dark gray (`#17181b`, `islandstyle.js`),
      Dynamic is that gray leaning to the wallpaper. To ask when the materials get their Settings page: is this gray light enough, or a lighter ash?
- [ ] **Island material:** add "transparent" (with colour) and "glass" to `Flags.islandMaterial` (solid and dynamic
      are built), and a Settings switch for it.
- [ ] **Later (owner, 2026-12-26): the edit key appears on its own** when the pointer goes up to the open island's top
      right corner, instead of always showing (`qi/yemi/notchdesign/DesignKey.qml`).
- [ ] **Settings: a smart way to switch between the app view and the desktop view** (owner, 2026-12-28: "Keep a system reminder when
      building settings. I'll put a smart way to switch between App tab and desktop."). App view: Alt+Tab (`modules/altswitcher`).
      Desktop view: Mission Control (`qi/workspaceoverview`). The owner designs how it works: wait for it, then build the row. No
      setting exists yet. The keys belong to the same question (Mission Control has none).
- [ ] **Settings redesign: a way to pick the design for everything that was built in two or three looks** (owner,
      2026-12-26: "for everything I make three or two, keep a reminder that we visit it later when we are working on
      the settings"). Every one below is already a saved setting; Settings only needs the buttons. Keep adding to this
      list whenever a new feature comes in more than one look.
      **Built 2026-12-27 (owner's pick of three templates: "a list that opens"):** Settings → Dynamic Island → Island designs
      holds every `islandRest*` design below and `islandNotifPop`, each with a picture and Off
      (`qi/yemi/settingspages/islanddesigns.js`: add a new closed-island design there). The open cards' looks are on the
      island's edit key (`carddesigns.js`). **The whole page built 2026-12-27** (owner: "build the entire page"): General, Battery and
      timer, Pop-ups, Calls and privacy, Cards on the open island, Animations (Full / Calm / Minimal) and a small Advanced
      (`qi/yemi/settingspages/`, logic in `islandpage.js`). Since 2026-12-28 also Face, a row that opens a page. Still without a
      button: `islandMaterial`.
      | What | Setting | Choices (default first) |
      |---|---|---|
      | Date and time on the island, not the bar (Mac style) | `islandTime` | off, on (Settings → Dynamic Island → Date and time) |
      | Date and time on the bar | `barClock` | twotone, tiles, light, badge, split, plain (Settings → Menu Bar → Date and time) |
      | Its font, without a pill | `barClockFont` | grotesk, oxanium, condensed, mono (same page, shows for plain only) |
      | A pill behind the bar's controls | `barBackground` | on, off (Settings → Menu Bar → Background) |
      | The number inside the bar's battery | `barBatteryPercent` | on, off (Settings → Menu Bar → Battery percentage) |
      | Who says the quick messages: Wi-Fi, Bluetooth, charger, low battery (Mac style; **asked for by the owner on 2026-12-29, not built yet**) | (none yet) | the bar's controls button, the island |
      | How a message flips in on the closed island (charging, low battery; more to come) | (none yet: always at random, as the owner asked) | at random, the bot rolls, card, flip clock, drum |
      | The open apps on the bar's left side | `barAppIcons` | on, off (Settings → Menu Bar → Open apps) |
      | The app in use shows its name there | `barAppName` | on, off (Settings → Menu Bar → App name) |
      | The controls panel's buttons | `barControlsAnimated` | animated, simple (Settings → Menu Bar → Animated buttons) |
      | Resting island clock | `islandRestClock` | on, off (one design each since 2026-12-30; Island designs) |
      | The bot on the island (Mac style) | `islandBot` | on, off (its own page: Settings → Bot) |
      | The bot: what it does when something happens (docs/BAR.md) | `islandFaceScripts` | eight scripts of up to ten expressions (28 to pick from); Settings → Bot |
      | How the bot changes the workspace (no setting yet: at random) | none (`want` in `qi/yemi/notchdesk/NotchDesk.qml`) | spell, bomb, bump, swallow, random |
      | Volume and brightness on the closed island (no setting yet: the toss by itself to save power) | none (`easy` in `qi/yemi/notchlevel/level.js`) | straw, toss, by itself |
      | When the battery speaks on the island | `batteryLevels`, `batteryOnPlug`, `batteryOnUnplug`, `batteryOnFull` | 80, 50, 30, 20, 10, 5 % (5 always); charger in, out, full (Settings → Dynamic Island → Battery messages) |
      | Resting island battery | `islandRestBattery` | off (for now: the clock only), on |
      | Smart battery (pops up now and then) | `islandRestSmartBattery` | off, on |
      | Resting island while a timer runs | `islandRestTimer` | on, off (one design each since 2026-12-30; Island designs) |
      | Timer's last 10 seconds pulse red | `islandRestTimerUrgent` | on, off |
      | Resting island while the stopwatch runs | `islandRestStopwatch` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while a Pomodoro runs | `islandRestPomodoro` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island when a meeting is about to start | `islandRestMeeting` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while running hot | `islandRestHot` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while the screen is recorded | `islandRestRecord` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while the camera or mic is in use | `islandRestMicCam` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while Do Not Disturb is on | `islandRestDnd` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while Stay awake is on | `islandRestAwake` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while something is in progress | `islandRestProgress` | on, off (one design each since 2026-12-30; Island designs) |
      | Resting island while notifications wait | `islandRestWaiting` | on, off (one design each since 2026-12-30; Island designs) |
      | Island material (and everything else in the one look) | `islandMaterial` | dynamic, solid (later: transparent, glass) |
      | Notifications page | `islandNotifLook` | apps, stacks |
      | Notification pop-up | `islandNotifPop` | drop, glance, stack |
      | File tray | `islandTrayLook` | big, shelf, list |
      | Sound sources | `islandSoundLook` | devices, desk, list |
      | Clipboard | `islandClipLook` | board, row |
      | Live activities | `islandLiveLook` | list, hero |
      | Stay awake | `islandAwakeLook` | ruler, dial, cup |
      | AI page | `islandAiLook` | sessions, agents, today |
      | Calendar | `islandCalendarLook` | clean (and the others built) |
      | Wi-Fi card | `islandWifiLook` | radar, list, glow |
      | Bluetooth card | `islandBluetoothLook` | device, list, tiles |
      | Display card | `islandDisplayLook` | horizon, dial, faders |
      | Volume card | `islandVolumeLook` | wave, dial, faders |
      | Display / Volume / Power cards on or off | `islandDisplayCard`, `islandVolumeCard`, `islandPowerCard` | on, off |
      | Music card look | (in notchmusic.js LOOKS, no setting yet) | depth (3D), clay, glass |
      | Volume and brightness pop-up | (not built yet) | by where it was changed (now), always the island, always the side bar |
- [ ] **The notch version** of the resting island (when the island sits attached to the screen's top edge): later
      (owner, 2026-12-26: the pill version stays as it is).
- [ ] **The resting island, one state at a time** (owner, 2026-12-26: the A/B/C previews "don't sit well" with what
      the owner wants; the owner describes each look, Claude draws it, then builds). The list:
      1. Resting: nothing happening. (Battery redone 2026-12-26: bold, the level inside like the iPhone, a liquid
         charging fill with a shine and a pulsing bolt; smart battery. **Later:** a gesture or key to show the battery.)
         **Built 2026-12-26:** the time (four clocks: two-tone default, day, tiles,
         light; `Flags.islandRestClock`) and the battery on the right (`Flags.islandRestBattery`)
      2. Music playing. **Built 2026-12-26:** five faces (clock with a spinning disc (default), song with a still
         cover, spinning record with a progress ring, glow (the album colour), small). **One design since 2026-12-29**
         (docs/ISLAND-PILL.md, Music; `qi/yemi/notchtune`); the five are packed away
      3. Timer running. **Built 2026-12-26:** ring (default), chip (the clock stays), liquid (flat, with bubbles; the
         owner's 3D preview was too much for now), tiles; and the red pulse of the last 10 seconds. `Flags.islandRestTimer`,
         `Flags.islandRestTimerUrgent`
      4. Stopwatch running. **Built 2026-12-26:** ring (default; fills once a minute), chip (the clock stays), flip
         tiles, all teal (the owner picked 1, 2 and 4 of six). `Flags.islandRestStopwatch`
      5. Pomodoro (focus / break). **Built 2026-12-26:** ring with the round dots (default), chip (the clock stays),
         bar along the bottom; focus coral, breaks blue (the owner picked 1, 2 and 4 of six). It comes before the
         music face. `Flags.islandRestPomodoro`
      6. Meeting soon (calendar). **Built 2026-12-26:** ring (default), Join button, the app's colour, big minutes;
         purple before, green once started; a tap joins (the owner picked 1, 3, 4 and 5 of six). `Flags.islandRestMeeting`
      7. Charging / full. **Built 2026-12-26:** clock + bolt (default), clock + bold battery, ring, liquid (green, bubbles
         rising and popping; the owner wants it richer, like bubbling acid, **when the cards get 3D**), time to full
         (the owner picked 1, 2, 3, 5 and, for now, 4). `Flags.islandRestCharge`. **Packed away 2026-12-29** (`attic/old-charge-faces`), low battery too
      8. Low battery. **Built 2026-12-26:** the charging faces again (the owner: "the same ones I took for the
         charging"), amber at 20 %, red at 10 %, with a horizontal battery (owner) and the time left. `Flags.islandRestLow`.
         Open: the owner also mentioned these faces for normal battery mode (the battery is hidden for now)
      9. Running hot. **Built 2026-12-26:** clock + flame chip with the degrees (default), gauge, embers rising behind
         the clock, the fan turning with the real one; amber from 85, red from 95. `Flags.islandRestHot`. Try it for
         20 s: `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland heat 86`
      10. Screen recording. **Built 2026-12-26:** the time and a Stop key (default), red dot, the clock with a red chip,
         camcorder. `Flags.islandRestRecord`. The owner: they "look good" but do not match their taste yet; they will
         improve these designs later
      11. Camera or mic in use. **Built 2026-12-26:** a lens or mic with the app and voice bars (default), the clock with
         badges, a tinted capsule, the app with a Mute key. `Flags.islandRestMicCam`; try it:
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland miccam both` (pretend, 20 s)
      12. Do not disturb on. **Built 2026-12-26:** a night sky with a light for each notification held back (default), a
         Turn off key, a switch with a moon, a sleeping bell with the held ones behind it. `Flags.islandRestDnd`; try it:
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland dnd 3` (pretend, 20 s)
      13. Stay awake on. **Built 2026-12-26:** a steaming cup that empties with the time (default), the island filled with
         coffee, a Turn off key, a ring round a cup. `Flags.islandRestAwake`; try it:
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland awake 42` (pretend, 20 s; 0 = until turned off)
      14. Something in progress (a download, a copy, updates). **Built 2026-12-26:** bits falling into a tray (default), a ring,
         a parcel on its way, the file with a bar. `Flags.islandRestProgress`; try it:
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland progress 64` (pretend, 20 s; -1 = percentage not known)
      15. Notifications waiting. **Built 2026-12-27:** the apps' icons, the clock and a red count (default), the newest one in
         words, how many wait with a Clear key. Clear only marks them seen; a tap opens the Notifications page, and seeing it
         ends the state. **It comes and goes (2026-12-28):** after the card has gone it shows in the centre for 6 seconds and
         leaves; the next one brings it back, counting them all (`qi/services/Waiting.qml`, `WAITING_MS`). `Flags.islandRestWaiting`; try it:
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland waiting 5` (pretend, 20 s)
      16. Two or more at once. **Built 2026-12-28 (the owner's own design: "like before I started redesigning the island"):**
         music goes to the original round circle at the right of the island while something else runs (timer, stopwatch,
         recording, meeting, Pomodoro, camera or mic, in progress, running hot, low battery, a pop-up); a running timer goes to
         the round circle at the left when a pop-up, a call or a meeting takes the island. A recording with music or another
         activity is a red dot by the time (alone it keeps its chosen look). A press opens Home; for 30 seconds after the
         timer rang, the stopwatch stopped, a Pomodoro part ended or a recording was saved it opens that tool
         (`qi/services/JustDone.qml`). A waiting notification and a meeting keep their own press. Charging, Do Not Disturb,
         Stay awake and notifications waiting still give way to music. No setting: one behaviour. Try it (pretend, 20 to 30 s):
         `qs ipc -p ~/.config/quickshell/shell.qml call rosaIsland song true`, `... finished timer`, `... tap` (says where a
         press would go), `... sides` (what is where)
- [ ] **Home's edit layout** with agent widgets (above).
- Order after the island (docs, memory): the whole Mac-style desktop, then the Settings redesign, then back to the
  original pill.

## The Mac style's bar (owner, 2026-12-28: one side at a time, right side first)

**The owner's own bar (2026-12-28; `docs/BAR.md` has their decisions and what is built).** Right side: one controls button and the
date and time. The controls open a panel of their own under the bar, not on the island. **The left side has the
open apps; the Y button waits for the owner: do not design it for them.** The live bar is `quickshell/qi/yemi/bar/Bar.qml`; the old one, whole, is in
`quickshell/attic/old-bar/` (README there; the working version is commit `79cfb90`). What the notes below say about other bar
buttons is history. Gone from the bar with no other place yet: app tray icons, app menus, the logo menu.

**The rule for every button on the bar: what the bar shows, the closed island does not repeat.** The imported "Menu Bar"
Settings page is gone; the page of that name, Settings → Menu Bar, now holds the settings of the owner's own bar.

- [x] Date and time (2026-12-28): `Flags.islandShowsTime`, tested in `tests/qml/bartime.sh`.
- [x] The date and time in the island's design (owner's picks 1, 3, 4, 5, 6, 7 of seven, 2026-12-28; 7 with four fonts):
  `qi/yemi/barclock/`, picked on their own page: Settings → Menu Bar → Date and time.
- **Rule for every bar button (owner, 2026-12-28):** a Settings page shows one row per feature (`look/LinkRow.qml`: name,
  current pick, arrow); its designs, previews and options live on a page of their own behind that row (catalog.json, `parent`). A bar
  button's row goes on the Menu Bar page (`BarPage.qml`), never on the island's.
- [x] The controls button and its panel (2026-12-28): `qi/yemi/bar/ControlsButton.qml`, `qi/yemi/barpanel/`.
- [x] The battery on that button charges with the owner's own animation, without the growing part (2026-12-28): `qi/yemi/bar/BarBattery.qml`.
- [x] Settings → Menu Bar holds the new bar's settings (2026-12-28), beside Dynamic Island in one section of the sidebar.
- [x] Control Center removed (owner, 2026-12-28: "wasted space and wasted code"): the button, panel, editing gallery, Settings page,
  saved layout and pictures. `qi/tools/qi-yemi.py` (CONTROL_CENTER) removes them again after an import. The menus of the bar's
  Wi-Fi, Bluetooth and wired icons stay (`statusarea/controlcenter/panels/`). Open: what takes its place on the right, if anything
  (offered 2026-12-28: a controls page on the island, a panel of its own, or a second island growing from the right pill).
- [x] Assistant (question mark) button removed (owner, 2026-12-28: "of no use"), and its "IA" switch on the Menu Bar page.
- [ ] Notifications: the date no longer opens the notification centre at all (owner, 2026-12-28); the island's Notifications
  page has them. A button on the bar only if the owner asks for one.
- [x] The open apps on the left (2026-12-28): `qi/yemi/bar/BarApps.qml`, with Settings rows Open apps and App name.
- [ ] The Y button on the left, from the owner's description: it works with the desktop overlay (widgets, other features, maybe
  Settings). Its Settings row (Menu button) comes with it.
- [ ] A key that opens the controls: none is set. `qs ipc -p ~/.config/quickshell/shell.qml call rice controls` opens them.

## The owner's testing round (owner, 2026-12-26: "I'll be testing each and every of these components one at a time later on to see any bug or design offness")

**Reminder: offer this once the resting states are built.** One component at a time: put it on the island, the owner
looks, bugs and design notes go under its line, then tick it. Every look of a component is checked, not only the
default (the looks are in the Settings table above). Add a line here for each new component built.

Resting island:
- [ ] **Edit key (layouts)**: the pencil in the open island's top right corner; it opens the card's layouts along the top (Notifications, File tray, Clipboard, AI, Sound, Live, Stay awake, Display, Volume, Wi-Fi, Bluetooth). Not covered yet: the closed island's faces and how a notification arrives; the month calendar keeps its own key
- [ ] **Settings → Menu Bar**: each switch changes the bar at once; Date and time, Colours and Buttons open their page and the arrow at the top comes back.
- [ ] **Settings → Dynamic Island**: everything where it was before the bar was built, and one row more (Face); turn a pop-up off and make it happen; Short / Long; each call look in a real call; the open-island cards; Animations; Position left / right; Reset (two taps)
- [ ] **Island designs in Settings**: each of the 16 lines opens; a tap on a picture changes the real island; Off; the pictures
  match the island. (Low battery is off on the owner's laptop: turn it on here.)
- [ ] **Date and time, bar or island** (Mac style): the bar has them and the closed island shows no clock, also with music, a
  timer, charging...; a click on the bar's date opens the board, a second click closes it; no click on it
  opens notifications; Settings → Dynamic Island → Date and time moves them to the island and back.
- [ ] **The drawer** (press the controls button, the date, then one after the other): it comes out of the button itself, spreads at the
  top, runs down, and goes back the same way; no line or gap where it is joined; quick presses in the middle turn it round.
- [ ] **The tiles in both drawers** (every card of the controls, the calendar, single messages and stacks): raised like the island's own tiles,
  lighter than the drawer, no shadow cut off at the side while a list is rolled, grey text easy to read, also after a new wallpaper.
- [ ] **The board** (press the date, or the bell when a message is waiting): today big, its month beside it, your own events with their
  dots; press other days, the arrows, Today. Get messages from two apps: a stack each; press one, it spreads; answer one, Open one (it goes
  to its window), the x, Clear, Clear all. Leave it open while a message comes: it lands in the list, the bell stays away. With many, only the
  messages scroll.
- [ ] **Date and time designs on the bar**: the row opens their page and Back returns; each of the six pictures changes the bar; No pill shows the four fonts;
  the pills on light and dark wallpapers; a click on each still opens the Calendar.
- [ ] **The bar's controls button**: the Wi-Fi arcs follow the signal; plug in a network cable or a phone (a cable shows); mute (the
  speaker is crossed out); on battery at 20 % or less; Settings → Menu Bar → Background off leaves only the icons.
- [ ] **The open apps on the bar**: open and close an app, change workspace, use another one (its name moves there); a press on each;
  an app with two windows, pressed twice; many apps at once; Open apps, App name and Background off; the names and icons are right.
- [ ] **The bar's battery, charging**: plug in: it is green at once and does not grow; the shine passes and the bolt beats; full: green
  and still; unplug: back to the bar's colour at once; also with the controls open, Background off and Colours Dark.
- [ ] **The controls panel**: open it with the button and close it with a press outside, the button and Esc; press each button (it grows
  into its card, Back returns), hold each one (it switches); Animated buttons off: the simple buttons and sliders. The cards: join a
  Wi-Fi network, also one with a password; connect the earbuds; brightness and Night light; volume and another output; Stay awake;
  Do not disturb; Battery, plugged in (it glows) and not (the water moves).
- [ ] **The face's scripts** (Settings → Bot): change what it does for one event, Play it, make it happen.
- [ ] 1. Resting clock. Nothing running.
- [ ] 2. Music. Play a song; pause it; a long title; no cover.
- [ ] 3. Timer. Start a short one; watch the last 10 seconds and the pop-up at the end.
- [ ] 4. Stopwatch. Start, pause, past one hour.
- [ ] 5. Pomodoro. Focus, break, paused, the round dots.
- [ ] 6. Meeting soon. Needs a real calendar event with a Meet or Zoom link. **Never seen live.**
- [x] Notch to island and back (2026-12-29), in Settings: one smooth change both ways. The owner, live: "It's smooth".
- [ ] The flips (2026-12-29): plug in and out a few times, a different one each time; low battery at 20, 10 and 5 %; a press opens Home.
- [ ] The side bar (2026-12-30): drag the brightness and the volume on the island: the bar at the right edge follows the cursor all the way, the sun becomes a
      moon at the bottom, the speaker loses its waves, and nothing comes on the island afterwards. With the island open, the keys show it there too;
      closed, the island shows the keys and the bar's controls.
- [ ] The silver light (2026-12-29): it runs once round the island after a notification, a new wallpaper, a battery message, and when music has begun.
- [ ] Battery messages (2026-12-29): take the charger out (only the percentage), let it fall past 50 %; switch levels off in Settings and see them stay quiet.
- [ ] The Bot page (2026-12-29): the bot off and on; change a script and see it happen.
- [ ] 7. Charging and full. Plug in. **Never seen live**, the liquid (redrawn 2026-12-26) above all.
- [ ] 8. Low battery. On battery at 20 % and at 10 %. **Never seen live.**
- [ ] 9. Running hot. Pretend heat for 20 s: `call rosaIsland heat 86` (amber), `heat 97` (red); then a real hot moment.
- [ ] 10. Screen recording. Record an area; press Stop on the island; the video opens. The owner wants to improve this
  design: ask what is off.
- [ ] 11. Camera or mic in use. Start a voice message or a call: the app shows; the Mute key mutes and unmutes; a browser
  using the camera is named too.
- [ ] 12a. Alarm (Extensions → Alarm, built 2026-12-28): set one a few minutes ahead; it rings until Stop or Snooze (5 min).
- [ ] 12b. Do Not Disturb levels (Extensions → Do not disturb, built 2026-12-28): Quiet, Do not disturb, Game mode, Silence
      (`Flags.dndLevel`, `qi/yemi/dnd/`). Send yourself a message in each; in Game mode the desktop loses its gaps and animations.
- [ ] 12. Do Not Disturb. Turn it on; let a notification come in (a light appears); open the Notifications page (the lights
  go); with the button or the switch look, turn it off from the island.
- [ ] 13. Stay awake. Turn it on for 15 minutes (the coffee goes down), then until turned off (the cup stays full); with the
  button look, turn it off from the island.
- [ ] 14. In progress. Download something big (the MB so far), copy a file over 20 MB from a file manager and with cp to
  another disk (a percentage), run a system update (packages done).
- [ ] 15. Notifications waiting. Let one or two come in and wait for the pop-up to go: the icons and the count, gone after
  6 seconds, back with a higher count at the next one; tap the island
  (the Notifications page opens, the count goes); with the clear look, press Clear (they stay on the page).
- [ ] 16. Two or more at once. Play a song and start a timer: the song goes to the circle at the right; change the volume: the
  timer goes to the circle at the left. Press the island: Home. Let the timer ring, silence it, press within 30 seconds: the
  Timer tool. Record the screen with a song playing, then with a timer: a red dot by the time.
- [ ] 17. The face (Mac style, with the time on the bar). Leave the island alone: its eyes and mouth change every few seconds. Play
  a song: excited, whistling, then the cover. Turn on Do not disturb, get a notification, let a short timer ring and stop it:
  it reacts each time, then makes way. Open the bar's controls: it looks at them.
- [ ] 18. The exact size (docs/ISLAND-PILL.md). Whatever goes on, the closed notch or capsule stays the same width and height; after a
  message or the volume it goes back to it. Settings, Dynamic Island: change Capsule to Notch and back.
- [ ] Workspaces: change workspace with the keys, once, quickly several, and back: the bot changes the number, the island does not move
- [ ] Volume, brightness and mute with the keys, once and held, up and down: the bot drinks and blows through its straw; then with Power saver on: it
      throws and eats drops; both on the notch and the capsule
- [ ] 19. It stands still (docs/ISLAND-PILL.md). Open a terminal, change workspace, rest the pointer on it, press it: the notch does not
  bounce, swell or lean. Open and close the dashboard: straight to its size and back.
- [ ] 20. The small bot (docs/ISLAND-PILL.md). Notch and capsule: small, at the right end, nothing else. Only smiling faces blush.
- [ ] **The 38 designs** (2026-12-30, docs/ISLAND-PILL.md), in place of 1 to 6 and 9 to 15 above. Notch and capsule. **Never seen live.**
      - Running: start a timer (10 seconds is enough), the stopwatch, a Pomodoro; record the screen, pause it, go on, stop: one whole video; join a call (camera, mic, Mute);
        download or copy something big; Do Not Disturb; Stay awake; pretend heat (`call rosaIsland heat 86`). Each opens for a moment, then stays small; a press opens it again.
      - Messages: a timer that ends, an alarm, a calendar reminder, a screenshot (its keys), a long command in the terminal, a print, updates, a file to the tray, caps lock, the
        keyboard language, headphones in, a mouse low on battery, a new wallpaper, rain on its way, coming back to the computer.
      - A real USB stick (open, eject), a real second screen (extend, mirror), a real screen share (Stop): **these three were only tested with pretend ones.**
      - Two at once: a message over a timer, the timer comes back by itself; music and a timer; a recording under a timer (small red dot).
- [ ] Power card: Hibernate (hold). **Never tried on this laptop**: save everything first, then check the apps come back.

The rest of the island: every ticked card, page and pop-up in sections 1 to 3b above, in that order.

## Settings: plans the owner gave (2026-12-26)

- **Later: the pill's settings move into the Settings window.** The owner's original Pill design has its own settings in
  the centre pill. Tapping Settings there will open the Settings window instead, and the pill's settings move into it.
  Not now: Settings is worked on for the Mac style first.
- **Now: Mac first.** Settings work targets the Mac style; what changes there also changes the Dynamic Island style.
  Some features will stay available but **off by default in the Mac style**, because the Mac sidebars will cover them.

## Later: animations follow the power mode (owner, 2026-12-26)

- [x] (2026-12-30) First piece: the volume and brightness strip takes its light animation by itself (`easy` in `qi/yemi/notchlevel/level.js`). The rest can ask the same.
- [ ] **Low power mode = bare-minimum animations; Performance = full animations.** The owner found the island's slow
      morph came from being in low power mode. Add one mechanism (a script or a shared setting the whole shell reads):
      on Battery saver / low power the animations drop to the bare minimum so everything runs light; on Balanced they
      are normal; on Performance they pick up fully. It should cover the island (morph springs, idle crab, breathing,
      glow), the Settings window's moving pictures and the rest of the shell, from one place (like the one look layer).
