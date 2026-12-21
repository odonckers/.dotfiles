#!/usr/bin/env zsh

# If not running interactively, don't do anything
[[ -o interactive ]] || return

if [[ -d "$HOME/.oh-my-zsh" ]]; then
  export ZSH="$HOME/.oh-my-zsh"

  ZSH_THEME=robbyrussell
  ZSH_DISABLE_COMPFIX=true

  plugins=(1password archlinux brew bun dotnet eza fzf gh git ng terraform tmux tmuxinator vi-mode vscode zoxide zsh-interactive-cd)

  # https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/vi-mode#settings
  VI_MODE_SET_CURSOR=true

  # https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/terraform#prompt-function
  RPROMPT='$(tf_version_prompt_info)'

  # https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/vscode#choosing-an-editor
  if (( $+commands[code-insiders] )); then
    VSCODE=code-insiders
  else
    VSCODE=code
  fi

  source $ZSH/oh-my-zsh.sh
fi

(( $+commands[assume] )) && alias assume=". assume"
(( $+commands[ctags] )) && alias tag="ctags -R ."
if (( $+commands[eza] )); then
  alias l="eza -l --git"
  alias ll="eza -ahl --git"
fi
(( $+commands[lazygit] )) && alias lg=lazygit
if (( $+commands[ng] )); then
  alias ngr="ng serve"
  alias ngf="ng lint --fix"
fi
if (( $+commands[nvim] )); then
  export EDITOR="nvim"
  alias v="nvim"
  alias vs="nvim -S"
fi
(( $+commands[op] )) && [[ -f $XDG_CONFIG_HOME/op/plugins.sh ]] && source $XDG_CONFIG_HOME/op/plugins.sh

source $XDG_CONFIG_HOME/zsh/functions/claude.zsh
source $XDG_CONFIG_HOME/zsh/functions/dev.zsh

[[ -f $HOME/.zshrc.linux ]] && source $HOME/.zshrc.linux
[[ -f $HOME/.zshrc.macos ]] && source $HOME/.zshrc.macos
[[ -f $HOME/.zshrc.local ]] && source $HOME/.zshrc.local

# Drop-in shell config from other setups (for example a private work repo).
for f in $XDG_CONFIG_HOME/zsh/rc.d/*.zsh(N); do source $f; done
unset f
