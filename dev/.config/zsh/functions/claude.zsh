#!/usr/bin/env zsh

# Claude Code account handling.
#
# A profile is any ~/.claude-<name> directory. Plain `claude` follows
# ~/.claude, the same profile selected for Claude Desktop. Each profile also
# gets a `claude-<name>` command, a one-off override that does not change the
# desktop selection. Profiles other than personal come from private setups,
# so none are named here.
#
# Claude Desktop writes its own Claude Code sessions under ~/.claude and has no
# way to be told otherwise. The macOS package's claude-desktop.zsh symlinks it
# alongside the app's data dir, reusing the helpers below.

# Yes/no prompt defaulting to no. read -q talks to the terminal rather than
# stdin, so a non-interactive caller can't answer -- it fails, which lands on
# the same "no" the empty answer would, and nothing destructive proceeds.
_claude_confirm() {
  local reply
  read -q "reply?$1 [y/N] "
  print
  [[ "$reply" == [yY] ]]
}

# Names of the profiles on this machine: ~/.claude-personal -> personal.
_claude_profiles() {
  local dir
  for dir in "$HOME"/.claude-*(N/); do
    dir="${dir:t}"
    print "${dir#.claude-}"
  done
}

# Prompts for one of the profiles. $1 is a symlink whose target is marked
# "(current)" in the menu -- omit it where nothing is linked and there is no
# current profile to speak of. $2 skips the prompt entirely, giving callers a
# non-interactive form for free.
_claude_pick_profile() {
  local link="$1" preset="$2"
  local -a profiles=(${(f)"$(_claude_profiles)"})

  if (( ! $#profiles )); then
    print -u2 "claude: no profiles found (expected ~/.claude-<name> directories)"
    return 1
  fi

  if [[ -n "$preset" ]]; then
    if (( ${profiles[(Ie)$preset]} )); then
      print "$preset"
      return 0
    fi
    print -u2 "claude: unknown profile '$preset' (expected one of: ${(j:, :)profiles})"
    return 1
  fi

  # readlink is only meaningful on a symlink; anything else has no current profile
  local current=""
  [[ -L "$link" ]] && current="${$(readlink "$link"):t}"

  local choice
  choice=$(
    for profile in $profiles; do
      # Match against the tail of the link target so this works for both
      # ~/.claude -> .claude-personal and .../Claude -> Claude-Personal
      if [[ -n "$current" && "${current:l}" == *"$profile" ]]; then
        print "$profile (current)"
      else
        print "$profile"
      fi
    done | fzf --prompt="Select Claude profile > " --height=~10 --layout=reverse
  )

  [[ -z "$choice" ]] && { print -u2 "claude: no selection made"; return 1 }
  print "${choice%% *}"
}

# Points $1 (the default path) at $2, a profile directory sitting beside it.
# A pre-existing real directory is moved aside rather than removed, so no state
# is ever destroyed -- only a symlink is unlinked.
_claude_link_profile() {
  local link="$1" profile="$2"
  local parent="${link:h}"

  [[ -d "$parent/$profile" ]] || {
    print -u2 "claude: $parent/$profile does not exist"
    return 1
  }

  if [[ -L "$link" ]]; then
    rm "$link" || return 1
  elif [[ -e "$link" ]]; then
    local backup="$link.bak-$(date +%Y%m%d%H%M%S)"
    mv "$link" "$backup" || return 1
    print "claude: moved existing $link to $backup"
  fi

  # Relative target -- resolves inside $parent, so the link survives the whole
  # tree being moved (and reads cleanly in `ls -l`)
  ln -s "$profile" "$link" || return 1
  print "claude: $link -> $profile"
}

if (( $+commands[claude] )); then
  # Keep every entry point consistent and forward every argument unchanged.
  _claude_run_profile() {
    local config_dir="$1"
    shift
    CLAUDE_CONFIG_DIR="$config_dir" command claude "$@"
  }

  claude() {
    _claude_run_profile "$HOME/.claude" "$@"
  }

  # One claude-<name> per profile directory present when the shell starts.
  () {
    local name
    for name in ${(f)"$(_claude_profiles)"}; do
      [[ "$name" =~ '^[a-z0-9_-]+$' ]] || continue
      functions[claude-$name]="_claude_run_profile ${(q):-$HOME/.claude-$name} \"\$@\""
    done
  }
fi

# howto <plain-English request> -- ask Haiku (the personal account) for
# a single shell command, copy it to the clipboard, and print it. Never runs it.
if (( $+commands[claude] )); then
  howto() {
    emulate -L zsh -o extended_glob

    if (( $# == 0 )); then
      print -u2 "usage: howto <what you want to do>"
      return 1
    fi

    local os="$(uname -s)"
    local system_prompt="You convert a request into a shell command for zsh on ${os}. \
Reply with ONLY the command: no explanation, no markdown, no code fences, no \
leading \$. Prefer a single line; chain with && or pipes if needed. If the \
request is ambiguous, pick the most common interpretation."

    # The personal account when this machine has it, else the default profile.
    local config_dir="$HOME/.claude-personal"
    [[ -d "$config_dir" ]] || config_dir="$HOME/.claude"

    local cmd
    cmd="$(CLAUDE_CONFIG_DIR="$config_dir" command claude -p "$*" \
      --model haiku \
      --system-prompt "$system_prompt" \
      --tools "" \
      --strict-mcp-config \
      --setting-sources "" \
      --no-session-persistence </dev/null)" || return 1

    # Strip any code fences Haiku sneaks in anyway, plus surrounding blank lines.
    cmd="$(print -r -- "$cmd" | sed -e '/^```/d' -e 's/^\$ //')"
    cmd="${cmd##[[:space:]]#}"
    cmd="${cmd%%[[:space:]]#}"
    [[ -z "$cmd" ]] && { print -u2 "howto: empty response"; return 1 }

    if (( $+commands[pbcopy] )); then
      print -rn -- "$cmd" | pbcopy
    elif (( $+commands[wl-copy] )); then
      print -rn -- "$cmd" | wl-copy
    elif (( $+commands[xclip] )); then
      print -rn -- "$cmd" | xclip -selection clipboard
    fi

    print -r -- "$cmd"
  }
  # noglob so a trailing "?" or "*" in the request isn't treated as a glob.
  alias howto="noglob howto"
fi
