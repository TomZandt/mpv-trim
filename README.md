# Trim (mpv-trim)

<img src="assets/mpv-trim.svg" alt="Trim icon" width="96" align="right">

![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue)
![Release](https://img.shields.io/github/v/release/TomZandt/mpv-trim)
![Platform: Linux](https://img.shields.io/badge/platform-Linux-informational)

A small, keyboard-driven **lossless video trimmer** for Linux, built on mpv and made to fit Omarchy.
Open a clip, mark an in point and an out point, press `E`. The cut is a stream copy, so a
multi-minute clip is saved in about a second with no quality loss.

Trim is free to use, and it is built and maintained by one person. If it saves you time on a trim, or you would like to see it keep improving, a small donation genuinely helps me keep working on it. Never expected, always appreciated.

<a href="https://www.buymeacoffee.com/tomzandtvalentine"><img src="https://img.buymeacoffee.com/button-api/?text=Buy%20me%20a%20coffee&emoji=%E2%98%95&slug=tomzandtvalentine&button_colour=FFDD00&font_colour=000000&font_family=Cookie&outline_colour=000000&coffee_colour=ffffff" alt="Buy me a coffee" height="48"></a>

![Trim with an in point, an out point and the kept section shaded on the timeline](docs/screenshot-timeline.png)

## Install

Paste this into a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/TomZandt/mpv-trim/main/install.sh | sh
```

That's all. Now right-click any video, choose **Open with**, then **Trim**.

**If it says something is missing**, install the tools it names and run the line again:

| System | Command |
|---|---|
| Omarchy / Arch | `sudo pacman -S --needed mpv ffmpeg curl unzip patch` |
| Debian / Ubuntu | `sudo apt install mpv ffmpeg curl unzip patch` |
| Fedora | `sudo dnf install mpv ffmpeg curl unzip patch` |

**Extras** (both optional). Add them to the end of the command:

```sh
curl -fsSL https://raw.githubusercontent.com/TomZandt/mpv-trim/main/install.sh | sh -s -- --default --hyprland-rule
```

| Option | What it does |
|---|---|
| `--default` | Opens mp4, mkv, webm and mov files in Trim when you double-click them. |
| `--hyprland-rule` | Omarchy / Hyprland only. Opens Trim as a large centred floating window (your config is backed up first). |

**Update:** run the install line again.

**Uninstall:**

```sh
curl -fsSL https://raw.githubusercontent.com/TomZandt/mpv-trim/main/uninstall.sh | sh
```

**Want to read the script first?** Clone the repo and run it yourself:

```sh
git clone https://github.com/TomZandt/mpv-trim.git && cd mpv-trim && ./install.sh
```

Trim installs into `~/.local/share/mpv-trim` and doesn't need root. The installer downloads pinned
versions of [uosc](https://github.com/tomasklaen/uosc) and
[thumbfast](https://github.com/po5/thumbfast) and checks their SHA-256 before using them.

## Why

Re-encoding trimmers take minutes on a long recording. Cutting without re-encoding is near-instant,
but most lossless cutters are full editors with a wall of settings. This one has no settings.

## Using it

1. Open a video with **Open with > Trim** (or run `~/.local/share/mpv-trim/trim <file>`).
2. Press `I` at the start of the part you want and `O` at the end. Scrub with the timeline or the keys below.
3. Press `E`.

The saved file appears beside the original as `<name> - trimmed.<ext>`. The original is never touched, and nothing is ever overwritten: trimming the same video again saves `<name> - trimmed 2.<ext>`, then `3`, and so on.
Press `Tab` in the app to see this list at any time.

![The key list, shown by pressing Tab](docs/screenshot-keys.png)

| Key | What it does |
|---|---|
| `I` or `O` | Mark in point / out point |
| `[` or `]` | Jump to in point / out point |
| `E` | Export trim (no re-encode) |
| `Space` or `K` | Play / pause |
| `L` or `J` | Shuttle forward / reverse (tap for faster) |
| `K`, then `L` or `J` | Slow forward / reverse (tap again to halve) |
| `Shift`+`L` or `Shift`+`J` | Slow forward / reverse |
| `Left` or `Right` | Step one frame back / forward |
| `Shift`+`Left` or `Right` | Step 10 frames |
| comma or period (`,` `.`) | Step one frame back / forward |
| `Shift`+comma or period (`<` `>`) | Step 10 frames |
| Drag diamonds | Move in / out on the timeline |
| `M` | Mute / unmute |
| `Up` / `Down` or scroll | Volume up / down |
| `Tab` | Show / hide this list |

This table is the same list the app shows when you press `Tab`.

**Shuttle speeds.** Tapping `L` (or `J`) steps through 1x, 2x, 4x and 8x. For slow motion, tap `K` and then
`L` or `J` within a second: that gives 0.5x, and each further tap halves it down to 0.125x. `Shift`+`L` or
`Shift`+`J` does the same in one key. `K` on its own stops the shuttle and pauses.

## What's on screen

- **A line along the bottom:** the current time and the clip length, then `IN`, `OUT` and `TRIM` (the length
  you are keeping). Messages such as the shuttle speed (`>> 2x`), `MUTED`, `VOL 95%` and `SAVED` appear at
  the right end of the same line, followed by a small `Tab keys` reminder.
- **The timeline:** hover it for a thumbnail and timecode, click or drag to scrub, and drag the In and Out
  diamonds to move them. Your In and Out points show as white lines, with the part you are keeping shaded.
- **It gets out of the way.** Everything fades 3 seconds after the last key press or mouse movement, and
  comes back as soon as you press a key or move the mouse. The key list stays up until you press `Tab` again.

Timecodes are `hh:mm:ss:ff`, where the last field is the frame within the second.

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

## Versioning and contributing

Releases follow [Semantic Versioning](https://semver.org) and commits follow
[Conventional Commits](https://www.conventionalcommits.org). See [CHANGELOG.md](CHANGELOG.md) and
[CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

BSD 3-Clause for the code in this repository (see `LICENSE`). uosc and thumbfast are separate
projects under their own licences and are downloaded, not redistributed, by the installer.

If Trim earns its place in your workflow, please consider [supporting its development on Buy Me a Coffee](https://www.buymeacoffee.com/tomzandtvalentine): it is what lets one person keep building it.
