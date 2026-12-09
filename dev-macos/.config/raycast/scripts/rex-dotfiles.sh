#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Rex: Open Dotfiles
# @raycast.mode silent

# Optional parameters:
# @raycast.icon icons/rex.png
# @raycast.packageName Rex
# @raycast.description Show the dotfiles Rex session, or start one running Neovim in ~/.dotfiles

set -euo pipefail

osascript - "dotfiles" "$HOME/.dotfiles" "nvim" <<'APPLESCRIPT'
on run argv
  set {sessionName, folderPath, startCommand} to argv
  tell application "Rex"
    set matches to (every session whose name is sessionName)
    if (count of matches) > 0 then
      show item 1 of matches
    else
      new session named sessionName at folderPath running startCommand
    end if
    activate
  end tell
end run
APPLESCRIPT

echo "Rex: dotfiles"
