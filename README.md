# Trim (mpv-trim)

A small, keyboard-driven **lossless video trimmer** for Linux, built on mpv and made to fit Omarchy.
Open a clip, mark an in point and an out point, press `E`. The cut is a stream copy, so a
multi-minute clip is saved in about a second with no quality loss.

It is mpv + [uosc](https://github.com/tomasklaen/uosc) + [thumbfast](https://github.com/po5/thumbfast)
with a small Lua script on top. Nothing from those projects is stored in this repo: the installer
downloads pinned versions and checks their SHA-256 before use.

## Why

Re-encoding trimmers take minutes on a long recording. Cutting without re-encoding is near-instant,
but most lossless cutters are full editors with a wall of settings. This one has no settings.

## Install

```sh
git clone https://github.com/TomZandt/mpv-trim.git
cd mpv-trim
./install.sh                    # add --default and/or --hyprland-rule if you want them
```

Needs `mpv`, `ffmpeg`, `curl`, `unzip`, `patch` and `sha256sum`. On Arch/Omarchy:
`sudo pacman -S mpv ffmpeg curl unzip patch`.

It installs to `~/.local/share/mpv-trim` and adds a **Trim** entry to "Open with".

| Option | Effect |
|---|---|
| `--default` | Make Trim the default app for mp4, mkv, webm and mov. |
| `--hyprland-rule` | Omarchy only. Adds a rule so Trim opens as a large centred floating window (a backup of your config is made). |

Remove it with `./uninstall.sh`.

## Using it

Open a video with **Open with > Trim** (or `~/.local/share/mpv-trim/trim <file>`).
The saved file appears beside the original as `<name> - trimmed.<ext>`. The original is never touched.
Press `Tab` in the app for this list at any time.

| Key | Action |
|---|---|
| `I` / `O` | Mark in point / out point |
| `[` / `]` | Jump to the in point / out point |
| `E` | Export the trim (stream copy, no re-encode) |
| `Space` or `K` | Play / pause |
| `L` / `J` | Shuttle forward / reverse; tap again for 2x, 4x, 8x |
| `K`, then `L` or `J` | Slow forward / reverse; tap again to halve (0.5x, 0.25x, 0.125x) |
| `Shift`+`L` / `Shift`+`J` | Slow forward / reverse |
| `Left` / `Right`, `,` / `.` | Step one frame back / forward |
| `Shift` + any of those | Step 10 frames |
| `Up` / `Down` or scroll | Volume |
| `M` | Mute |
| `Tab` | Show / hide the key list |

Mouse: hover the timeline for a thumbnail and timecode, click or drag to scrub, and **drag the In / Out
diamonds** to move them. The interface hides itself 3 seconds after the last key press or mouse movement.
Timecodes are `hh:mm:ss:ff` (the last field is the frame within the second).

## Theme

On Omarchy the colours and font follow the current theme and update live when you switch themes.
Elsewhere it falls back to a dark palette with amber accents.

## Things to know

- **Cuts snap to keyframes.** With stream copy the start can land slightly before your in point.
  Recording with more frequent keyframes makes it tighter.
- **Reverse playback is approximate.** mpv cannot play backwards, so reverse seeks through keyframes
  and looks choppy. Use the frame-step keys for exact placement.
- **Keys not listed do nothing** by design: mpv's own shortcuts are switched off in this app.
- mpv releases a held key when a second key is pressed, so slow shuttle is `K` *then* `L`/`J`, not held.
- uosc is patched at install time (`patches/uosc-timeline.patch`) for marker dragging, always-visible
  markers and the timecode tooltip. If you update uosc yourself, re-apply the patch.

## How it works

`bin/trim` regenerates the uosc colour config from your theme and starts mpv with an isolated config
directory, so your normal mpv setup is not affected. `src/trim.lua` adds the key bindings, the readout,
the key list, the live theme watcher and the export, which runs
`ffmpeg -ss <in> -to <out> -i <file> -c copy`.

## Licence

BSD 3-Clause for the code in this repository (see `LICENSE`). uosc and thumbfast are separate
projects under their own licences and are downloaded, not redistributed, by the installer.
