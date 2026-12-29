# The small island: how the owner's pictures are laid out (2026-12-29)

A study, not a decision. The owner sent 16 pictures and asked: "study this designs properly and the way things are layout on the pill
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

## The island today, beside that

- The resting faces (`notchrest/*Face.qml`) are one centred row with 11-16 px between things: icon, number and name together, and often the
  clock as a third thing. With a face on it the island is 190 px (5.3 H), which is already in the pictures' range.
- The pop-ups (`notchevents/`, `notchnotifpop/`) put a lifted card *inside* the island (our Widget Strip design); their order is already
  the same: round icon, two lines, action right. Keys are words on the accent.
- The small row does not stay when something opens under it.
- A second activity has a bubble on the *left* (`IslandWindow.qml`, `leftKind`), only for a few kinds.
- Hover opens the dashboard (when that is on); there is no size between small and the dashboard for a running timer, music or recording.
- The island is tinted by the wallpaper (`Flags.islandMaterial`), not black.

## The owner's to say

- Which states, and in what order. Replace the present faces, or one more look beside them.
- Whether the middle size comes on hover, on a press, or both, and what then opens the dashboard.
- Black, or the wallpaper's tint as now. The clock on running activities, or not. The face on the empty middle, or not.
- Lifted cards inside the island as now, or the pill itself as the card.
