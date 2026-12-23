#!/usr/bin/env bash
# Bootstrap this machine from the dotfiles: macOS, Linux, or a Coder workspace.
# Safe to run again. Coder runs it on every workspace start (10 minute limit),
# so on Coder the slow tool install continues in the background.
#
#   ./install.sh               link the dotfiles, then install tools (macOS, Coder)
#   ./install.sh --tools       also install tools on a Linux desktop
#   ./install.sh --link-only   only link the dotfiles
#   ./install.sh --macos-defaults   also apply macos/.setup.sh (restarts the Dock)
set -euo pipefail

DOTFILES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
export DOTFILES_DIR
OS=$(uname -s)
INSTALLERS="$DOTFILES_DIR/dev-macos/Installers"
BREWFILE="$DOTFILES_DIR/dev-macos/.config/homebrew/Brewfile"
LOG="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-install.log"

want_tools=false link_only=false mac_defaults=false background=false
[[ "$OS" == Darwin || -n "${CODER:-}" ]] && want_tools=true
for arg in "$@"; do
  case "$arg" in
    --tools) want_tools=true ;;
    --link-only) link_only=true ;;
    --macos-defaults) mac_defaults=true ;;
    --background) background=true ;;
    *) echo "install.sh: unknown option $arg" >&2; exit 2 ;;
  esac
done

say() { printf '==> %s\n' "$*"; }
warn() { printf '!!  %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }
sudo_() { if [[ $EUID -eq 0 ]]; then "$@"; else sudo -n "$@"; fi; }

load_brew() {
  local b
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [[ -x $b ]] && eval "$("$b" shellenv)" && return 0
  done
  return 1
}

ensure_stow() {
  have stow && return
  say "Installing stow"
  if [[ "$OS" == Darwin ]]; then
    "$INSTALLERS/homebrew.sh" && load_brew && brew install stow
  elif have apt-get; then
    sudo_ apt-get update -qq && sudo_ apt-get install -y -qq stow
  elif have pacman; then
    sudo_ pacman -S --needed --noconfirm stow
  else
    warn "Install GNU Stow, then run this again."; exit 1
  fi
}

# Move files that block stow into a backup folder, then link.
link() {
  local dots="$DOTFILES_DIR/dev/.local/bin/dots" out path
  if ! out=$("$dots" check 2>&1); then
    local backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
    while IFS= read -r path; do
      [[ -n $path && ( -e $HOME/$path || -L $HOME/$path ) ]] || continue
      say "Backing up ~/$path to $backup"
      mkdir -p "$backup/$(dirname "$path")" && mv "$HOME/$path" "$backup/$path"
    done < <(printf '%s\n' "$out" | sed -En \
      -e 's/.*over existing target (.*) since .*/\1/p' \
      -e 's/.*existing target is [^:]*: (.*)/\1/p')
  fi
  "$dots" sync
}

# /home/linuxbrew is outside the persistent home, so Homebrew lives in
# ~/.linuxbrew and the default prefix is a link to it, recreated on each start.
link_linuxbrew() {
  [[ "$OS" == Linux && ! -e /home/linuxbrew/.linuxbrew ]] || return 0
  mkdir -p "$HOME/.linuxbrew"
  sudo_ mkdir -p /home/linuxbrew && sudo_ ln -s "$HOME/.linuxbrew" /home/linuxbrew/.linuxbrew
}

ensure_brew() {
  # Coder sets USER to the Coder username, which is not the workspace account.
  USER=$(id -un) && export USER
  link_linuxbrew || warn "Could not link /home/linuxbrew."
  load_brew && return
  say "Installing Homebrew"
  if [[ "$OS" == Darwin ]]; then
    "$INSTALLERS/homebrew.sh"
  else
    sudo_ true || { warn "Homebrew on Linux needs sudo."; return 1; }
    have apt-get && sudo_ apt-get install -y -qq build-essential curl git file procps
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  load_brew
}

# Use Homebrew's zsh on macOS and any zsh on Linux.
set_login_shell() {
  local zsh current
  have zsh || return 0
  zsh=$(command -v zsh)
  if [[ "$OS" == Darwin ]]; then
    current=$(dscl . -read "$HOME" UserShell | awk '{print $2}')
    [[ $current == "$zsh" ]] && return 0
    grep -qx "$zsh" /etc/shells || echo "$zsh" | sudo tee -a /etc/shells >/dev/null ||
      { warn "Could not add $zsh to /etc/shells."; return 0; }
    chsh -s "$zsh" || warn "Could not set $zsh as login shell."
  elif [[ "$(basename "${SHELL:-}")" != zsh ]]; then
    sudo_ chsh -s "$zsh" "$(id -un)" || warn "Could not set zsh as login shell."
  fi
}

install_tools() {
  ensure_brew || return 1
  # The Brewfile's uv entries need uv first.
  "$INSTALLERS/uv.sh" || warn "uv installer failed."
  export PATH="$HOME/.local/bin:$PATH"
  say "Installing Homebrew packages"
  brew bundle --file="$BREWFILE" || warn "Some Homebrew packages failed. Rerun to retry."
  # An upgraded dependency (simdjson) can leave node linked to a missing .so, which fails every node hook.
  if have node && ! node -v >/dev/null 2>&1; then brew reinstall node || warn "node reinstall failed."; fi

  local f
  for f in oh-my-zsh rustup aspire; do
    "$INSTALLERS/$f.sh" || warn "$f installer failed."
  done
  if [[ "$OS" == Darwin ]]; then
    for f in aws-cli dotnet go; do "$INSTALLERS/$f.sh" || warn "$f installer failed."; done
    # Builds from source, so only when missing.
    [[ -x "${XDG_DATA_HOME:-$HOME/.local/share}/netcoredbg/bin/netcoredbg" ]] ||
      "$INSTALLERS/netcoredbg.sh" || warn "netcoredbg build failed."
  fi
  for f in cargo-tools dotnet-tools go-tools; do
    "$INSTALLERS/$f.sh" || warn "$f installer failed."
  done

  # pstack for the non-Claude harnesses. Claude profiles get it from their
  # settings.json; open-pstack's claude step ignores CLAUDE_CONFIG_DIR.
  if have open-pstack; then
    local harnesses=() h
    for h in codex agy; do have "$h" && harnesses+=("$h"); done
    if ((${#harnesses[@]})); then
      say "Installing pstack into ${harnesses[*]}"
      open-pstack --only "$(IFS=,; echo "${harnesses[*]}")" --yes || warn "pstack install failed."
    fi
  fi

  local tpm="$HOME/.config/tmux/plugins/tpm"
  if have tmux; then
    [[ -d $tpm ]] || git clone --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
    "$tpm/bin/install_plugins" || warn "tmux plugins failed."
  fi

  set_login_shell
  if $mac_defaults && [[ "$OS" == Darwin ]]; then bash "$DOTFILES_DIR/macos/.setup.sh"; fi
}

ensure_stow
say "Linking dotfiles"
link
$link_only && exit 0
$want_tools || { say "Skipping tools (use --tools to install them)."; exit 0; }

if [[ -n "${CODER:-}" ]] && ! $background; then
  mkdir -p "$(dirname "$LOG")"
  say "Installing tools in the background. Follow: tail -f $LOG"
  setsid nohup "$0" --background "$@" >>"$LOG" 2>&1 </dev/null &
  exit 0
fi

mkdir -p "$(dirname "$LOG")"
exec 9>"${TMPDIR:-/tmp}/dotfiles-install.lock"
if have flock && ! flock -n 9; then say "Another install is running."; exit 0; fi
install_tools
say "Done."
