# Dynamic island: the owner's list of changes

Started 2026-12-17. This is the to-do list for the island bar style (`barStyle = "island"`, code in
`quickshell/modules/island/`). **Nothing here is built yet.** The owner is still giving the list; build only once
it is complete and agreed.

How to read it: each item says what the owner asked, how I read it, and any open question. Open questions are
answered by the owner before that item is built.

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

## 3. More items

The owner will add the rest of the list here.

## Things to decide that follow from the rule

- **Keybinds that open pill screens** (launcher, clipboard, calendar, power, wallpaper, mixer, recorder...): in
  island mode they would open nothing once the pill windows stop running. Each needs either an island version or
  to be off in island mode. List to be agreed.
- **Notifications** already go through the shell's notification service and show only on the island; that stays.
- **Volume and brightness popups** already come from the island; that stays.
