# Contributing

Thanks for helping. This is a small project, so the process is light.

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org): `feat:`, `fix:`, `docs:`,
`refactor:`, `chore:`, with `!` or a `BREAKING CHANGE:` footer for breaking changes.

## Versions

[Semantic Versioning](https://semver.org): `fix` is a patch, `feat` is a minor, a breaking change is a major.

To cut a release:
1. Update `VERSION` in `install.sh` and add an entry to `CHANGELOG.md`.
2. Commit (`chore(release): vX.Y.Z`), then tag it `vX.Y.Z` and push the tag.
3. Create a GitHub release for the tag.

The one-line installer downloads the tag that matches `VERSION`, so the tag must exist before the
change reaches `main`.

## Testing a change

Install into a throwaway folder and open a short video:

```sh
TRIM_DEST=/tmp/trim-test TRIM_APPS_DIR=/tmp/trim-apps ./install.sh
/tmp/trim-test/trim some-video.mp4
```

Check the keys listed in the README, and that exporting with `E` writes a `- trimmed` file.

## Changing the uosc patch

`patches/uosc-timeline.patch` is applied to uosc's `elements/Timeline.lua` at install time. If you
bump the pinned uosc version, regenerate the patch against the new file and update the SHA-256 in
`install.sh`.
