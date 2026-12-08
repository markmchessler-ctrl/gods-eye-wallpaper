#!/bin/bash
# Run by launchd every 10 min. On battery: quit Plash so the static
# fallback wallpaper shows. On AC: start Plash again.
# Test with: FORCE_POWER=battery scripts/power-check.sh  (or ac)
set -euo pipefail
source "$(dirname "$0")/../config.sh"
mkdir -p "$STATE_DIR"
state_file="$STATE_DIR/power-state"

if [ -n "${FORCE_POWER:-}" ]; then
  now="$FORCE_POWER"
elif pmset -g batt | head -1 | grep -q "Battery Power"; then
  now="battery"
else
  now="ac"
fi
last="$(cat "$state_file" 2>/dev/null || echo unknown)"
[ "$now" = "$last" ] && exit 0

if [ "$now" = "battery" ]; then
  osascript -e 'quit app "Plash"' || true
else
  open -g -a Plash
fi
echo "$now" > "$state_file"
echo "$(date '+%F %T') power=$now (was $last)"
