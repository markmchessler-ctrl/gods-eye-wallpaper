#!/bin/bash
# Run by launchd every 15 min: show the next Plash website.
set -euo pipefail
source "$(dirname "$0")/../config.sh"
# Only when Plash is running, so the battery fallback is not undone.
if pgrep -xq Plash; then
  open -g "plash:next"
fi
