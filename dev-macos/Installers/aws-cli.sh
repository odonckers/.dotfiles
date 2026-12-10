#!/usr/bin/env bash

if command -v aws &>/dev/null; then
  echo "🚀 AWS CLI is already installed"
else
  echo "🚀 Installing AWS CLI..."

  pkg="$(mktemp -d)/AWSCLIV2.pkg"
  curl -fsSL "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "$pkg"
  sudo installer -pkg "$pkg" -target /
  rm -rf "$(dirname "$pkg")"
fi
