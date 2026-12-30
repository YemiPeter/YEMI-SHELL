# Drawings for the island (2026-12-30)

Drawings only, not used by the shell: 38 designs, each with its own animation, on the notch and the capsule, at the island's exact sizes. **Approved and built** ("Now build them", 2026-12-30):
the real ones are in `quickshell/qi/yemi/notchshow/` (docs/ISLAND-PILL.md, "The 38 designs"). These stay as the drawings the owner approved.

- `scenes.js`: 1 to 11, what keeps running (clock, timer, stopwatch, Pomodoro, meeting, recording, camera and mic, downloads, Do Not Disturb, stay awake, running hot).
- `msgs.js`: 12 to 38, the messages (`L`, in order; `small: true` never opens the island, `stays: true` stays small afterwards).

Each draws one moment `t` (seconds) on a QML Canvas: `draw(c, W, H, i, t)`.

**The owner's correction:** the line along the notch's edge starts at the very top of the left side and moves towards the right (`rim`): down the left
side, along the foot, up the right side. It grows with the time that has passed. Claude's pick: on the capsule it starts at the left tip and goes over the top.
