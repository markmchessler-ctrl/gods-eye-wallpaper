# Settings for gods-eye-wallpaper. Sourced by every script.
APP_DIR="$HOME/gods-eye-view"                       # God's Eye View clone
KIT_DIR="$HOME/gods-eye-wallpaper"                  # this folder
PORT=4173
BASE_URL="http://localhost:$PORT"
LABEL_PREFIX="com.godseye-wallpaper"
STATE_DIR="$HOME/Library/Application Support/gods-eye-wallpaper"
LOG_DIR="$HOME/Library/Logs/gods-eye-wallpaper"
FALLBACK_IMAGE="$HOME/Pictures/gods-eye-wallpaper/fallback.png"
ROTATE_SECONDS=900        # 15 min
POWER_CHECK_SECONDS=600   # 10 min
# Folder that holds the node and npm binaries. install.sh fills this in.
NODE_BIN_DIR="__NODE_BIN_DIR__"
export PATH="$NODE_BIN_DIR:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
