#!/usr/bin/env bash
set -euo pipefail

dots=$(cd "$(dirname "$0")/.." && pwd)/dev/.local/bin/dots
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" DOTFILES_DIR="$tmp/repo"
cd "$tmp"
mkdir -p "$HOME" "$DOTFILES_DIR"/{dev/.codex,dev-macos,desktop-macos,dev-linux,desktop-linux,copies/.codex/rules}
echo linked > "$DOTFILES_DIR/dev/.codex/hooks.json"
src="$DOTFILES_DIR/copies/.codex/rules/example.rules"
dst="$HOME/.codex/rules/example.rules"
echo original > "$src"
echo extra > "$DOTFILES_DIR/copies/another file"

"$dots" check
[[ ! -e "$HOME/.codex" ]]
"$dots" sync
[[ -f "$dst" && ! -L "$dst" && ! -L "$HOME/.codex" ]]
[[ -L "$HOME/.codex/hooks.json" ]]
cmp "$src" "$dst"
cmp "$DOTFILES_DIR/copies/another file" "$HOME/another file"

echo local > "$dst"
"$dots" check
[[ $(cat "$dst") == local ]]
"$dots" sync
cmp "$src" "$dst"

ln -sf "$DOTFILES_DIR/dev/.codex/rules/example.rules" "$dst"
"$dots" sync
[[ -f "$dst" && ! -L "$dst" ]]
cmp "$src" "$dst"

echo untouched > "$tmp/other"
ln -sf "$tmp/other" "$dst"
echo updated > "$src"
"$dots" sync
[[ ! -L "$dst" && $(cat "$tmp/other") == untouched ]]
cmp "$src" "$dst"
"$dots" sync
cmp "$src" "$dst"

# Exclude Homebrew from this isolated doctor's PATH.
mkdir "$tmp/bin"
ln -s "$(command -v stow)" "$tmp/bin/stow"
export PATH="$tmp/bin:/usr/bin:/bin"
git -C "$DOTFILES_DIR" init -q
git -C "$DOTFILES_DIR" config core.fsmonitor false
git -C "$DOTFILES_DIR" add .
"$dots" doctor > "$tmp/report" 2>&1 || true
grep -F 'ok    regular files match copies/' "$tmp/report"
echo drift > "$dst"
if "$dots" doctor > "$tmp/report" 2>&1; then exit 1; fi
grep -F 'missing or changed copy ~/.codex/rules/example.rules' "$tmp/report"
[[ $(cat "$dst") == drift ]]

# A folded directory must never turn a sync into a write to the checkout.
mv "$HOME/.codex/rules" "$tmp/rules"
ln -s "$tmp/rules" "$HOME/.codex/rules"
if "$dots" sync; then exit 1; fi
[[ $(cat "$tmp/rules/example.rules") == drift ]]
