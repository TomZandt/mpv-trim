#!/bin/sh
# mpv-trim installer.
# One-line install (no clone needed):
#   curl -fsSL https://raw.githubusercontent.com/TomZandt/mpv-trim/main/install.sh | sh
#   (add options with: ... | sh -s -- --default --hyprland-rule)
# From a clone:
#   ./install.sh [--default] [--hyprland-rule]
#     --default        make Trim the default app for mp4/mkv/webm/mov
#     --hyprland-rule  add a floating-window rule for Trim to ~/.config/hypr/hyprland.lua (Omarchy)
# Environment: TRIM_DEST (install dir), TRIM_APPS_DIR (where trim.desktop goes), TRIM_ICON_DIR (icon dir)
set -eu

UOSC_VERSION=5.13.0
UOSC_URL="https://github.com/tomasklaen/uosc/releases/download/$UOSC_VERSION/uosc.zip"
UOSC_SHA256=4be9da3289285300fa374496c3f1bfd7bb20ac08e890d25bd5a06b28eebe4882
THUMBFAST_COMMIT=3b02f84d6f1fd2fd94110357e06b989883420a8c
THUMBFAST_URL="https://raw.githubusercontent.com/po5/thumbfast/$THUMBFAST_COMMIT/thumbfast.lua"
THUMBFAST_SHA256=6f695a6ca40e0e34be11f67d64f184be34aebd104747420b84bd6e0af7464212

VERSION=1.0.1
REPO=TomZandt/mpv-trim

# Piped from curl (or run without the repo next to it): fetch this release and run its installer.
HERE=$(dirname "$(readlink -f "$0" 2>/dev/null || echo "$0")")
if [ ! -f "$HERE/src/trim.lua" ]; then
    for cmd in curl tar; do
        command -v "$cmd" >/dev/null 2>&1 || { echo "Missing dependency: $cmd" >&2; exit 1; }
    done
    SRC=$(mktemp -d)
    echo "Downloading mpv-trim v$VERSION ..."
    curl -fsSL "${TRIM_TARBALL_URL:-https://github.com/$REPO/archive/refs/tags/v$VERSION.tar.gz}" \
        | tar -xz -C "$SRC" --strip-components=1
    rc=0; sh "$SRC/install.sh" "$@" || rc=$?
    rm -rf "$SRC"
    exit $rc
fi
DEST=${TRIM_DEST:-$HOME/.local/share/mpv-trim}
APPS=${TRIM_APPS_DIR:-$HOME/.local/share/applications}
ICONS=${TRIM_ICON_DIR:-$HOME/.local/share/icons/hicolor/scalable/apps}
SET_DEFAULT=0; HYPR_RULE=0
for a in "$@"; do
    case "$a" in
        --default) SET_DEFAULT=1 ;;
        --hyprland-rule) HYPR_RULE=1 ;;
        -h|--help) sed -n '2,12p' "$0" 2>/dev/null; exit 0 ;;
        *) echo "Unknown option: $a" >&2; exit 2 ;;
    esac
done

missing=""
for cmd in mpv ffmpeg curl unzip patch sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || missing="$missing $cmd"
done
if [ -n "$missing" ]; then
    echo "Missing:$missing" >&2
    if command -v pacman >/dev/null 2>&1; then
        echo "Install them with:  sudo pacman -S --needed mpv ffmpeg curl unzip patch coreutils" >&2
    elif command -v apt >/dev/null 2>&1; then
        echo "Install them with:  sudo apt install mpv ffmpeg curl unzip patch coreutils" >&2
    elif command -v dnf >/dev/null 2>&1; then
        echo "Install them with:  sudo dnf install mpv ffmpeg curl unzip patch coreutils" >&2
    elif command -v zypper >/dev/null 2>&1; then
        echo "Install them with:  sudo zypper install mpv ffmpeg curl unzip patch coreutils" >&2
    else
        echo "Install these with your package manager, then run this again." >&2
    fi
    exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fetch() { # url sha256 outfile
    curl -fsSL "$1" -o "$3"
    echo "$2  $3" | sha256sum -c --quiet - || { echo "Checksum mismatch for $1" >&2; exit 1; }
}

echo "Downloading uosc $UOSC_VERSION and thumbfast ..."
fetch "$UOSC_URL" "$UOSC_SHA256" "$TMP/uosc.zip"
fetch "$THUMBFAST_URL" "$THUMBFAST_SHA256" "$TMP/thumbfast.lua"
unzip -q "$TMP/uosc.zip" -d "$TMP/uosc"

echo "Patching uosc (marker dragging, always-visible markers, timecode tooltip) ..."
( cd "$TMP/uosc/scripts/uosc" && patch -s elements/Timeline.lua < "$HERE/patches/uosc-timeline.patch" )

echo "Installing to $DEST ..."
mkdir -p "$DEST/mpv/scripts" "$DEST/mpv/script-opts" "$DEST/mpv/fonts"
rm -rf "$DEST/mpv/scripts/uosc"
cp -r "$TMP/uosc/scripts/uosc" "$DEST/mpv/scripts/uosc"
cp "$TMP"/uosc/fonts/* "$DEST/mpv/fonts/"
cp "$TMP/thumbfast.lua" "$DEST/mpv/scripts/thumbfast.lua"
cp "$HERE/src/trim.lua" "$DEST/trim.lua"
cp "$HERE/bin/trim" "$DEST/trim"; chmod +x "$DEST/trim"
cp "$HERE/config/mpv.conf" "$DEST/mpv/mpv.conf"
cp "$HERE/config/thumbfast.conf" "$DEST/mpv/script-opts/thumbfast.conf"

mkdir -p "$APPS" "$ICONS"
cp "$HERE/assets/mpv-trim.svg" "$ICONS/mpv-trim.svg"
cat > "$APPS/trim.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Trim
Comment=Lossless trim: I = in, O = out, E = export
Exec=$DEST/trim %f
Icon=mpv-trim
Terminal=false
Categories=AudioVideo;
MimeType=video/mp4;video/x-matroska;video/webm;video/quicktime;
DESKTOP
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" 2>/dev/null || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t -f "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

if [ "$SET_DEFAULT" = 1 ]; then
    xdg-mime default trim.desktop video/mp4 video/x-matroska video/webm video/quicktime
    echo "Trim is now the default for mp4, mkv, webm and mov."
fi

if [ "$HYPR_RULE" = 1 ]; then
    HYPR="$HOME/.config/hypr/hyprland.lua"
    if [ -f "$HYPR" ] && ! grep -q 'o.window("trim"' "$HYPR"; then
        cp "$HYPR" "$HYPR.bak.trim"
        cat >> "$HYPR" <<'RULE'

-- Trim (lossless video trimmer): large centred floating window.
o.window("trim", { float = true })
o.window("trim", { center = true })
o.window("trim", { size = { 1840, 1040 } })
RULE
        echo "Added a window rule to $HYPR (backup: $HYPR.bak.trim)."
    else
        echo "Skipped the Hyprland rule (file missing or rule already present)."
    fi
fi

echo "Done. Right-click a video > Open with > Trim, or run: $DEST/trim <file>"
