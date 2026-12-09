#!/usr/bin/env bash

export PATH="$HOME/.dotnet/tools:$PATH"

if ! command -v dotnet &>/dev/null; then
  echo "🔵 .NET is missing, install it first"
  exit 1
fi

# `update` installs a missing tool and upgrades an installed one.
echo "🔵 Installing .NET global tools..."
for tool in dotnet-ef easydotnet ilspycmd lazydotnet; do
  dotnet tool update -g "$tool"
done
# Fails harmlessly when a newer preview is already installed.
dotnet tool update -g roslyn-language-server --prerelease || true
