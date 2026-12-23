#!/usr/bin/env bash
set -euo pipefail

if ! command -v go &>/dev/null; then
  echo "Go is missing, install it first"
  exit 1
fi

bin=$(go env GOBIN)
if [[ -z "$bin" ]]; then
  gopath=$(go env GOPATH)
  bin="${gopath%%:*}/bin"
fi

for package in \
  golang.org/x/tools/gopls \
  golang.org/x/tools/cmd/goimports \
  honnef.co/go/tools/cmd/staticcheck \
  github.com/go-delve/delve/cmd/dlv \
  golang.org/x/vuln/cmd/govulncheck; do
  tool=${package##*/}
  if [[ -x "$bin/$tool" ]]; then
    echo "$tool is already installed"
  else
    echo "Installing $tool..."
    go install "$package@latest"
  fi
done
