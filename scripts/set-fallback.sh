#!/bin/bash
# Sets the static fallback image as the macOS wallpaper on every desktop.
set -euo pipefail
source "$(dirname "$0")/../config.sh"
if [ ! -f "$FALLBACK_IMAGE" ]; then
  echo "Missing $FALLBACK_IMAGE. Take the screenshot first (see README)." >&2
  exit 1
fi
osascript -e "tell application \"System Events\" to tell every desktop to set picture to POSIX file \"$FALLBACK_IMAGE\""
echo "Fallback wallpaper set."
