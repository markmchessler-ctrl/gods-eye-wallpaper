#!/bin/bash
# Installs the 4 launchd jobs. Safe to run again.
set -euo pipefail
KIT="$(cd "$(dirname "$0")/.." && pwd)"

node_path="$(command -v node || true)"
if [ -z "$node_path" ]; then
  echo "node not found. Install Node 24 LTS first." >&2
  exit 1
fi
node_dir="$(dirname "$node_path")"
sed -i '' "s|^NODE_BIN_DIR=.*|NODE_BIN_DIR=\"$node_dir\"|" "$KIT/config.sh"
source "$KIT/config.sh"

mkdir -p "$LOG_DIR" "$STATE_DIR" "$HOME/Library/LaunchAgents"
chmod +x "$KIT"/scripts/*.sh
uid="$(id -u)"

# write_plist NAME SCRIPT SCHEDULE_XML
write_plist() {
  local name="$1" script="$2" schedule="$3"
  local label="$LABEL_PREFIX.$name"
  local plist="$HOME/Library/LaunchAgents/$label.plist"
  cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array><string>/bin/bash</string><string>$KIT/scripts/$script</string></array>
  <key>StandardOutPath</key><string>$LOG_DIR/$name.log</string>
  <key>StandardErrorPath</key><string>$LOG_DIR/$name.log</string>
$schedule
</dict>
</plist>
PLIST
  plutil -lint "$plist" >/dev/null
  launchctl bootout "gui/$uid/$label" 2>/dev/null || true
  launchctl bootstrap "gui/$uid" "$plist"
  echo "Loaded $label"
}

write_plist server server.sh "  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>"
write_plist rotate rotate.sh "  <key>StartInterval</key><integer>$ROTATE_SECONDS</integer>"
write_plist power power-check.sh "  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>$POWER_CHECK_SECONDS</integer>"
write_plist update update.sh "  <key>StartCalendarInterval</key>
  <dict><key>Weekday</key><integer>1</integer><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>"

echo "Done. Server log: $LOG_DIR/server.log"
