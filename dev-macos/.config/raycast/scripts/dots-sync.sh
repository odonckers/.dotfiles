#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Dotfiles: Sync
# @raycast.mode compact

# Optional parameters:
# @raycast.icon 🔗
# @raycast.packageName Dev
# @raycast.description Restow the dotfiles packages for this machine

set -euo pipefail
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

dots sync >/dev/null && echo "Dotfiles synced"
