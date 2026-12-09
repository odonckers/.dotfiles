#!/usr/bin/env bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Rex: Open Session
# @raycast.mode silent

# Optional parameters:
# @raycast.icon icons/rex.png
# @raycast.packageName Rex
# @raycast.description Show or create a Rex session for a repo under ~/dev
# @raycast.argument1 { "type": "text", "placeholder": "repo" }
# @raycast.argument2 { "type": "dropdown", "placeholder": "start", "optional": true, "data": [{"title": "Claude", "value": "claude"}, {"title": "Shell", "value": "shell"}] }

set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"

query="$1"
start="${2:-claude}"

repos=$(fd -HI '^\.git$' "$HOME/dev" --prune \
    --exclude node_modules --exclude .venv --exclude venv \
    --exclude target --exclude dist --exclude build --exclude vendor \
    --exclude Pods --exclude .terraform --exclude .next --exclude .nuxt \
    --exclude bin --exclude obj --exclude .cache --exclude DerivedData \
  | sed -E 's:/\.git/?$::' | sort -u)

# Prefer an exact folder-name match, then the shortest path containing the query.
repo=$(awk -F/ -v q="$query" 'tolower($NF) == tolower(q)' <<<"$repos" | head -n1 || true)
if [[ -z "$repo" ]]; then
  repo=$(grep -i -- "$query" <<<"$repos" | awk '{ print length, $0 }' | sort -n | head -n1 | cut -d' ' -f2- || true)
fi
if [[ -z "$repo" ]]; then
  echo "No repo matching \"$query\" in ~/dev"
  exit 1
fi

name=$(basename "$repo")
if [[ "$repo" == "$HOME/dev/worktrees/"* ]]; then
  name="$(basename "$(dirname "$repo")")/$name"
fi
command=""
[[ "$start" == "claude" ]] && command="claude"

# Reuse a session that already has this name; otherwise create one in the repo.
osascript - "$name" "$repo" "$command" <<'APPLESCRIPT'
on run argv
  set {sessionName, repoPath, startCommand} to argv
  tell application "Rex"
    set matches to (every session whose name is sessionName)
    if (count of matches) > 0 then
      show item 1 of matches
    else if startCommand is "" then
      new session named sessionName at repoPath
    else
      new session named sessionName at repoPath running startCommand
    end if
    activate
  end tell
end run
APPLESCRIPT

echo "Rex: $name"
