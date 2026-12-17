# Dynamic island: the owner's list of changes

Started 2026-12-17. This is the to-do list for the island bar style (`barStyle = "island"`, code in
`quickshell/modules/island/`). **Nothing here is built yet.** The owner is still giving the list; build only once
it is complete and agreed.

How to read it: each item says what the owner asked, how I read it, and any open question. Open questions are
answered by the owner before that item is built.

## Order of work

1. **First major step: item 1, the island's own bar strip** (it sits over the apps today with no reserved space).
2. Then the rest of the list, one item at a time.

## Rule for the whole island: the pill is the pill

The island must not use anything from the pill: no pill screens, no pill settings, no pill launcher. The pill stays
exactly as it is, where it is. The island is its own thing.

What that changes from today:
- Today, in island mode, the pill's windows keep running hidden and the island opens them (the gear opens the
  pill's Settings; the launcher, clipboard and other keybinds still open pill screens).
- After this change, island mode runs **no pill windows at all**. Anything the island needs (its settings, and
  anything else on the list) is built inside the island.

## 1. The island gets its own bar strip

- **Asked:** the island overlaps the top of the windows under it, like an overlay. Apps cannot use their own
  header (title bar, tabs) under it. Make the island its own bar section that windows do not go under.
- **Seen by the owner (2026-12-17):** the island sits on top of the window layer, over the apps, so there is no
  space for a bar section at all. Confirmed: this item stays.
- **How I read it:** the island reserves a strip at the top of the screen, the same way the pill bar does today,
  so tiled windows start below it. The strip is as tall as the small island plus its gap (about 44 px at UI scale
  1).
- **Open question:** when the island opens (hover, a notification banner), it is taller than the strip. Should it
  open **over** the windows below for that moment (like macOS), or should the strip be tall enough that it never
  covers anything (a much taller empty strip)? My pick: open over the windows, strip only as tall as the small
  island.

## 2. The island has its own settings

- **Asked:** the island should have its own settings, not the pill's.
- **How I read it:** a Settings screen inside the island (for example a tab or the gear button opening an
  island settings page), with the island's own options. It must include **Bar style** (Pill / Island), so the
  island can switch back to the pill without the pill's Settings.
- **Open question:** you said to "use our already existing sections of our own settings from the pills" inside
  the island. I read that as: **the same settings options the pill has today** (Appearance, Look, Keybinds,
  Idle/Lock, Backups, Updates...), **shown in the island's own design**, without opening the pill. Is that right,
  and which of those sections do you want in the island?

## 3. Strict mode: island on means pill off

- **Asked:** even in island mode, the keybinds still open and toggle the pill. The two designs are different, so
  when the island is switched on, the pill design must be turned off completely. Nothing of the pill works.
- **How I read it:** `barStyle = "island"` loads only the island. No pill bar, no pill windows, no pill screens,
  no pill toasts or popups. Switching back to Pill loads the pill and unloads the island the same way. This
  replaces today's "surfaces-only" pill in island mode.

## 4. All keybinds work for the island

- **Asked:** every keybind works for the dynamic island when it is on.
- **How I read it:** the same keys you press today (launcher, clipboard, calendar, settings, media, power,
  wallpaper, mixer, recorder, notifications...) open the island's own version of that thing when the island is on,
  and the pill's when the pill is on. The compositor binds stay the same; the shell decides which design answers.
- **Open question:** some pill screens have no island version yet (for example launcher, power menu, wallpaper
  picker, mixer, recorder, keybinds editor). For each one: build an island version, or leave that key doing
  nothing in island mode until it is built? I will list them all with what exists today before anything is
  built.

## 5. Launcher and wallpaper picker from the owner's reference repo

- **Asked:** the pill has things that make the desktop complete that the island does not: a launcher, a wallpaper
  section and a settings card. The island's launcher will be **different** from the pill's. The owner has another
  repo to use as the reference, and takes **exactly two things** from it: the **launcher** and the **wallpaper
  section**.
- **Needed from the owner:** the repo link (or local path). The owner will paste it.
- **When it arrives:** read the launcher and wallpaper parts only, check their licence, and write down here how
  they would fit the island (what they need, which of our services they would use) before building.
- **Settings card:** the island's settings are item 2. (The pill's own settings card is being remade by the owner
  separately; that is pill work, see `docs/FEATURES.md` section 5.)

## 6. More items

The owner will add the rest of the list here.

## Things to decide that follow from the rule

- **Keybinds that open pill screens:** now item 4.
- **Notifications** already go through the shell's notification service and show only on the island; that stays.
- **Volume and brightness popups** already come from the island; that stays.
