#!/bin/bash
# Run by launchd Mondays 9:00. Updates God's Eye View; rolls back if the
# server does not come back healthy.
# Test with: DRY_RUN=1 scripts/update.sh        (no changes)
#            FORCE_FAIL=1 scripts/update.sh     (proves rollback, even with no new commits)
set -euo pipefail
source "$(dirname "$0")/../config.sh"
server_label="$LABEL_PREFIX.server"

notify() {
  osascript -e "display notification \"$1\" with title \"Gods Eye wallpaper\"" || true
  echo "$(date '+%F %T') $1"
}
restart_server() {
  launchctl kickstart -k "gui/$(id -u)/$server_label" || true
}
healthy() {
  local url="$BASE_URL/?embed=1"
  [ -n "${FORCE_FAIL:-}" ] && url="$BASE_URL/__force_fail_${RANDOM}"
  for _ in $(seq 1 60); do
    if curl -fsS -o /dev/null --max-time 5 "$url"; then return 0; fi
    sleep 2
  done
  return 1
}
reload_plash() {
  if pgrep -xq Plash; then open -g "plash:reload"; fi
}

cd "$APP_DIR"
prev="$(git rev-parse HEAD)"
git fetch --quiet origin
next="$(git rev-parse '@{u}')"
if [ "$prev" = "$next" ] && [ -z "${FORCE_FAIL:-}" ]; then
  echo "$(date '+%F %T') up to date at ${prev:0:7}"
  exit 0
fi
if [ -n "${DRY_RUN:-}" ]; then
  echo "DRY_RUN: would update ${prev:0:7} -> ${next:0:7}"
  exit 0
fi

if git pull --ff-only --quiet && npm ci --no-audit --no-fund; then
  npm run doctor || echo "doctor reported problems (not fatal; health check decides)"
  restart_server
  if healthy; then
    notify "Updated to $(git rev-parse --short HEAD)"
    reload_plash
    exit 0
  fi
fi

# Something failed: go back to the version that worked.
git reset --hard --quiet "$prev"
npm ci --no-audit --no-fund || true
restart_server
unset FORCE_FAIL
if healthy; then
  notify "Update failed. Rolled back to ${prev:0:7}."
else
  notify "Update failed and rollback is not healthy. Check $LOG_DIR."
fi
reload_plash
exit 1
