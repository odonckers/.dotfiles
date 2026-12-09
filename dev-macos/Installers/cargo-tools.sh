#!/usr/bin/env bash

export PATH="$HOME/.cargo/bin:$PATH"

if ! command -v cargo &>/dev/null; then
  echo "🦀 Cargo is missing, run rustup.sh first"
  exit 1
fi

# leaf-reader installs the `leaf` command
for crate in leaf-reader cargo-generate; do
  if cargo install --list | grep -q "^$crate "; then
    echo "🦀 $crate is already installed"
  else
    echo "🦀 Installing $crate..."
    cargo install --locked "$crate"
  fi
done
