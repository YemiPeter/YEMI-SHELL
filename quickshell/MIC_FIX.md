# Internal Mic — diagnosis & fix (runtime state, not in git)

> Date: 2026-10-05  ·  Host: HDA Intel PCH (CS8409/CS42L42)  ·  Stack: PipeWire + WirePlumber

Symptom: the quickshell mixer showed the mic stuck at `0` with no way to raise
it, and `wpctl set-volume @DEFAULT_AUDIO_SOURCE@` had no effect.

Root cause was **stacked**: there was no usable mic source at all, for three
independent reasons.

## 1. Card profile was output-only

`alsa_card.pci-0000_00_1f.3` was bound to `output:analog-stereo`, which exposes
0 capture sources. So PipeWire had no `alsa_input.*` node to offer the mixer.

```bash
pactl set-card-profile alsa_card.pci-0000_00_1f.3 'output:analog-stereo+input:analog-stereo'
```

Verified:
```
Active Profile: output:analog-stereo+input:analog-stereo
536762 alsa_output.pci-0000_00_1f.3.analog-stereo.monitor
536763 alsa_input.pci-0000_00_1f.3.analog-stereo   <- now present
```

## 2. Default source was the output *monitor*, not the mic

`pactl get-default-source` returned `alsa_output.pci-0000_00_1f.3.analog-stereo.monitor`
— the monitor of the speakers, whose software volume is always `0`. That is
exactly "stuck on 0, no way to activate."

```bash
wpctl set-default @DEFAULT_AUDIO_SOURCE@  # or set-default <alsa_input id>
```

## 3. Capture port was bound to the empty 3.5 mm jack

Two capture ports exist:

| port | jack | state |
|------|------|-------|
| `analog-input-internal-mic` | Internal Mic Phantom Jack = on | availability unknown |
| `analog-input-mic` | Mic Jack = off | **not available** |

PipeWire had picked `analog-input-mic` (the unplugged 3.5 mm jack). It
returned rail-pinned garbage (100 % of samples pinned at full scale,
`max_volume: 0.0 dB` clipping regardless of gain), making it *look* like the
mic was hot when it was actually dead.

```bash
pactl set-source-port alsa_input.pci-0000_00_1f.3.analog-stereo 'analog-input-internal-mic'
```

## 4. ALSA `Mic` ADC control was muted at -97 dB

```
numid=5, 'Mic Capture Volume': values=-97  mute=1
```

```bash
amixer -c 0 cset numid=5 unmute
amixer -c 0 cset numid=5 0          # 0 dB ADC gain
```

(The `Internal Mic` gain and `Internal Mic Boost` controls are **not** on the
active capture path — see caveats.)

## 5. Reload quickshell

`services/Audio.qml` binds the mixer to `Pipewire.defaultAudioSource` and
refreshes on `onSourceChanged`, so the new source appears live. Reload anyway:

```bash
~/.config/quickshell/scripts/reload-shell.sh
```

## Verification

```
$ pactl get-default-source
alsa_input.pci-0000_00_1f.3.analog-stereo      # was …monitor
$ wpctl get-volume @DEFAULT_AUDIO_SOURCE@
Volume: 1.00
$ wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 50%   # responds: 0.50  <-- mixer now active
```

Capture now yields a real, varying signal (RMS moves with room audio),
confirmed against a silenced sink (capture goes silent when speakers mute).

## What persists across reboot

WirePlumber writes its resolved state to `~/.local/state/wireplumber/`:

- `default-profile`          → `output:analog-stereo+input:analog-stereo`
- `default-routes`           → `["analog-output-speaker", "analog-input-internal-mic"]`,
  input route unmuted, channelVolumes 1.0
- `default-nodes`            → `default.configured.audio.source = alsa_input…analog-stereo`

So ① profile, ② port/route, and ③ default source all survive a reboot.

## Caveats

- **The ALSA `Mic`/`Internal Mic` gain controls have no measurable effect on
  the captured level.** Sweeping from +12 dB to -50 dB changed RMS by 0.0 dB.
  The CS8409/CS42L42 codec handles DMIC gain internally and ignores the
  legacy ALSA capture-volume controls. The only working level control is the
  **PipeWire software volume** — i.e. the quickshell mixer slider.
- **The unmuted ALSA `numid=5` level does not persist via git or even
  `alsactl` without root.** `alsactl store` is denied for the user; it must be
  run as root (or relied on the `alsa-restore.service` system service).
  Currently `numid=5` sits at 0 dB / unmuted; if a reboot re-mutes it the
  source is still present and the PipeWire volume still drives the level, so
  the mic remains usable, but run `amixer -c 0 cset numid=5 unmute` if you see
  it drop to -97 dB again.
- The source runs fairly hot (~ -8 dBFS RMS, occasional clipping) because the
  only gain trim is the software slider. Start the mixer around 50 %.
