# The launcher (Super+Space)

One full-screen launcher for the **island** and the **Mac** style (owner, 2026-12-28, with two pictures: "repurpose the launcher and put
it on the Mac too"). Code: `quickshell/modules/island/launcher/`. The pill style keeps its own.

## What it is

- Eight apps across, five down; each icon with its name under it. An icon that has a square of its own stands alone; only one that has
  none (a loose drawing, a circle, two letters) gets a dark rounded tile behind it (owner, 2026-12-28). More pages lie side by side, with dots below.
- A narrow search field at the top. Typing marks the first match, Enter opens it.
- Behind it: the desktop, blurred and darker (owner's pick over the wallpaper itself).
- The wheel, a drag, a dot or Left/Right past the last app turn the page; the arrows move a highlight from app to app; it holds the icon
  and the whole name (owner, 2026-12-28).
- Escape, a press beside the apps, or the same key again closes it. Nothing moves with "reduce motion" or Game mode (Mac style).
- The apps opened most come first, then by name (as before).
- In the Mac style it opens with Super+Space, the dock's Launchpad icon, a hot corner, the "launchpad" shortcut and `rice launchpad`. It
  is the only launcher: Spotlight went to `quickshell/attic/old-launcher` (owner, 2026-12-28: "I don't want to have two app launcher running"). The wallpaper picker (Super+W) stays an island thing.

## The owner's decisions (2026-12-28)

- **No date square** in the grid, only apps.
- **Icons:** the owner is getting an icon set and will hand over the files, to be arranged then. Until then: the desktop's icon theme.
- **Folders** (Art, Social, Work... in the picture): not decided; the question was answered with the icons. Not built.
- **Round button at the top right:** the owner adds it. Not built.
- **Another launcher** later, of the owner's own design, not for the Mac style.

## For the next agent

- Sizes: `launchGrid()` in `lib/match.js`. Tests: `tests/qml/launcher.sh` (45 pretend apps), `tests/js/launcher-match.test.js`.
- `LauncherView.qml` is what is in it, `LauncherWindow.qml` only the window, so it can be drawn off-screen.
- `iconShape()` in `lib/match.js` decides about the tile, from the picture itself, so a new icon set needs no list. `Icons.measure` reads
  that picture through a small canvas; it only finds images with the usual fill mode and the size from `Icons.sourceSize`.
- Never draw a theme's icon with `asynchronous: true` (`services/Icons.qml` says why: it crashed the shell).
