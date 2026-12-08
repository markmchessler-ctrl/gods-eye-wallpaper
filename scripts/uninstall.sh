#!/bin/bash
# Removes the launchd jobs. Leaves the app clone, Plash and your views alone.
set -euo pipefail
source "$(dirname "$0")/../config.sh"
uid="$(id -u)"
for name in server rotate power update; do
  label="$LABEL_PREFIX.$name"
  launchctl bootout "gui/$uid/$label" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/$label.plist"
  echo "Removed $label"
done
