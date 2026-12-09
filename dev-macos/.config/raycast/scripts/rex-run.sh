#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Rex: Run Command
# @raycast.mode silent

# Optional parameters:
# @raycast.icon icons/rex.png
# @raycast.packageName Rex
# @raycast.description Run a command in a new tab of the Rex session you used last
# @raycast.argument1 { "type": "text", "placeholder": "command" }

set -euo pipefail

osascript - "$1" <<'APPLESCRIPT'
on run argv
  tell application "Rex"
    run command (item 1 of argv)
    activate
  end tell
end run
APPLESCRIPT

echo "Rex: $1"
