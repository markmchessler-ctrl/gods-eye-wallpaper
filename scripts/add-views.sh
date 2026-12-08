#!/bin/bash
# Adds every view in views.txt to Plash, in order.
set -euo pipefail
source "$(dirname "$0")/../config.sh"
if grep -q PASTE_SHARE_HASH_HERE "$KIT_DIR/views.txt"; then
  echo "views.txt still has placeholders. Paste your share links first." >&2
  exit 1
fi
open -g -a Plash
sleep 3
grep -v '^#' "$KIT_DIR/views.txt" | grep -v '^[[:space:]]*$' | while IFS='|' read -r title url; do
  enc_url="$(node -e 'process.stdout.write(encodeURIComponent(process.argv[1]))' "$url")"
  enc_title="$(node -e 'process.stdout.write(encodeURIComponent(process.argv[1]))' "$title")"
  open -g "plash:add?url=$enc_url&title=$enc_title"
  echo "Added: $title"
  sleep 2
done
