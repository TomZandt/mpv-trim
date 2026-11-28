#!/bin/sh
# Removes mpv-trim. Leaves your videos and any "- trimmed" files alone.
set -eu
DEST=${TRIM_DEST:-$HOME/.local/share/mpv-trim}
APPS=${TRIM_APPS_DIR:-$HOME/.local/share/applications}
rm -rf "$DEST"
rm -f "$APPS/trim.desktop"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" 2>/dev/null || true
echo "Removed $DEST and $APPS/trim.desktop."
echo "If you used --hyprland-rule, delete the trim rule from ~/.config/hypr/hyprland.lua (a .bak.trim backup was made)."
echo "If you used --default, set your default video app again with xdg-mime."
