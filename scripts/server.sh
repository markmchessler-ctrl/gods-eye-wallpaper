#!/bin/bash
# Run by launchd at login. Keeps the God's Eye View server in the foreground.
set -euo pipefail
source "$(dirname "$0")/../config.sh"
cd "$APP_DIR"
export PORT
exec npm run dev
