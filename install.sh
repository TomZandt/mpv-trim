#!/bin/sh
# mpv-trim installer.
#   ./install.sh [--default] [--hyprland-rule]
#     --default        make Trim the default app for mp4/mkv/webm/mov
#     --hyprland-rule  add a floating-window rule for Trim to ~/.config/hypr/hyprland.lua (Omarchy)
# Environment: TRIM_DEST (install dir), TRIM_APPS_DIR (where trim.desktop goes)
set -eu

UOSC_VERSION=5.13.0
UOSC_URL="https://github.com/tomasklaen/uosc/releases/download/$UOSC_VERSION/uosc.zip"
UOSC_SHA256=4be9da3289285300fa374496c3f1bfd7bb20ac08e890d25bd5a06b28eebe4882
THUMBFAST_COMMIT=3b02f84d6f1fd2fd94110357e06b989883420a8c
THUMBFAST_URL="https://raw.githubusercontent.com/po5/thumbfast/$THUMBFAST_COMMIT/thumbfast.lua"
THUMBFAST_SHA256=6f695a6ca40e0e34be11f67d64f184be34aebd104747420b84bd6e0af7464212

HERE=$(dirname "$(readlink -f "$0")")
DEST=${TRIM_DEST:-$HOME/.local/share/mpv-trim}
APPS=${TRIM_APPS_DIR:-$HOME/.local/share/applications}
SET_DEFAULT=0; HYPR_RULE=0
for a in "$@"; do
    case "$a" in
        --default) SET_DEFAULT=1 ;;
        --hyprland-rule) HYPR_RULE=1 ;;
        -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
        *) echo "Unknown option: $a" >&2; exit 2 ;;
    esac
done

for cmd in mpv ffmpeg curl unzip patch sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Missing dependency: $cmd" >&2; exit 1; }
done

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

mkdir -p "$APPS"
cat > "$APPS/trim.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Trim
Comment=Lossless trim: I = in, O = out, E = export
Exec=$DEST/trim %f
Icon=video-x-generic
Terminal=false
Categories=AudioVideo;
MimeType=video/mp4;video/x-matroska;video/webm;video/quicktime;
DESKTOP
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" 2>/dev/null || true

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
