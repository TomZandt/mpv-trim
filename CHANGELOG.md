# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project
uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.2] - 2026-11-28

### Fixed
- Exporting never overwrites a file. A second trim of the same video is saved as `name - trimmed 2.ext`, then `3`, and so on (it used to replace the first). ffmpeg also runs with `-n` as a second safeguard.

### Changed
- README controls table now matches the in-app key list, and a new "What's on screen" section explains the display.

## [1.0.1] - 2026-11-28

### Added
- Buy Me a Coffee link in the README and a GitHub Sponsor button (`.github/FUNDING.yml`).

### Fixed
- Hide uosc's own volume slider, which appeared when the pointer neared the right edge. Volume is on `Up` / `Down` and the scroll wheel.

### Changed
- README screenshots are now real captures instead of a test pattern.

## [1.0.0] - 2026-11-28

### Added
- Lossless trim: mark an in and out point, press `E`, and the clip is saved beside the original with
  ffmpeg stream copy (no re-encode).
- Timeline with hover thumbnails and timecode, drag-to-scrub, and draggable In / Out markers.
- `hh:mm:ss:ff` timecodes, a readout line with clock, in, out and trim length.
- Keyboard shuttle (`J` / `K` / `L`) with 2x, 4x and 8x, plus slow forward and reverse
  (0.5x, 0.25x, 0.125x); frame stepping and 10-frame steps on the arrow keys and `,` `.`;
  volume on `Up` / `Down` and the scroll wheel; mute on `M`.
- `Tab` shows a key list; the interface hides itself 3 seconds after the last key or mouse movement.
- Omarchy theme support: colours and font follow the current theme and update live.
- App icon, installed for the menu entry.
- One-line installer with pinned, checksum-verified downloads of uosc and thumbfast, an optional
  `--default` and `--hyprland-rule`, and an uninstaller.

[Unreleased]: https://github.com/TomZandt/mpv-trim/compare/v1.0.2...HEAD
[1.0.2]: https://github.com/TomZandt/mpv-trim/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/TomZandt/mpv-trim/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/TomZandt/mpv-trim/releases/tag/v1.0.0
