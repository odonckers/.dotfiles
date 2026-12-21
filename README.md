# Owen's Dotfiles

My shared shell, development, and desktop setup for macOS and Linux. The main
way into the repository is `dots`, a small command for keeping the installed
dotfiles in sync.

## Start with `dots`

Run this after pulling changes or adding a config:

```sh
dots sync
```

It selects the packages for the current operating system and refreshes the
links and copies in your home directory. Reload the shell if the command asks you to.

Preview the sync and report conflicts without changing anything:

```sh
dots check
```

Report drift between the machine and the repo, also without changing anything:

```sh
dots doctor
```

It checks that tracked links and copies match the repo, lists dangling symlinks, compares
installed Homebrew packages with the Brewfile, and compares the copies of
skills shared between Claude profiles.

## Files that need real copies

The files under [`copies/`](copies) are the copy list. Each path mirrors your
home directory on every machine. For example, Codex skips individual symlinks
when loading rules, so `copies/.codex/rules/rex.rules` installs as a regular
file at `~/.codex/rules/rex.rules`. This rule allows all `rex` commands
outside the Codex sandbox. Restart Codex after changing rules.

Add a file under `copies/` and keep the same path out of the Stow packages.
Run `dots check` to preview changes, then `dots sync` to install them.
**Sync overwrites local edits** and replaces file symlinks. Edit the repo
copy and commit it to share changes across machines. New copies are private
(mode `0600`). Parent directories must be real directories. Removing a file from
`copies/` leaves the installed copy in place.

## Edit LaTeX

Run `texedit paper.tex` on the main document. VimTeX starts latexmk, which
rebuilds the PDF when you save the main file or an included file. In a résumé
checkout, `texedit resume-web-platform.tex` also adds
`blocks.tex` to the argument list. Use `:next` and `:previous` to switch.
The launcher uses a local `dist/texmf` font tree in the document directory
or its parent when present and puts those builds in `dist/`.

On macOS, Skim opens after compilation. On Linux, VimTeX uses Zathura when
installed or the system PDF viewer. In Neovim, use `\ll` to toggle the build,
`\le` for errors and `\lv` to jump to the PDF with a SyncTeX viewer.
For inverse search in Skim, choose Settings → Sync → Custom. Set Command to
the path from `command -v nvim` and Arguments to
`--headless -c "VimtexInverseSearch %line '%file'"`. Shift-Command-click text
in the PDF to jump back to Neovim.

For a Kitty graphics preview in a second Rex pane, run
`texedit --inline paper.tex` from a Rex shell.
Use `n` and `p` in the preview to turn pages and `q` to close it.
Quitting the editor also closes the preview.

On an existing machine, run `dots sync` and
`brew bundle --file="$HOME/.dotfiles/dev-macos/.config/homebrew/Brewfile"`.
The shared Brewfile supplies TeX Live if system latexmk is absent, Skim on
macOS, Poppler and Chafa. Install Rex separately for inline previews.
Accept Neovim’s VimTeX installation prompt on first launch.

## Appearance

There is no shared theme layer. Ghostty, tmux, Neovim, and the other tools use
their own default colors and follow the system light/dark setting where they
support it. Fonts are set directly in each terminal's config.

## Repository tour

The repository is arranged as GNU Stow packages. Each package mirrors the paths
it owns beneath the home directory.

| Package | What you will find |
| --- | --- |
| [`dev`](dev) | Shared shell setup, `dots`, editors, terminals, tmux, and command-line tools |
| [`dev-macos`](dev-macos) | macOS development settings, Homebrew, and installers |
| [`desktop-macos`](desktop-macos) | Karabiner, Spaceman, and other macOS desktop behavior |
| [`dev-linux`](dev-linux) | Linux-specific shell and terminal settings |
| [`desktop-linux`](desktop-linux) | Sway, Waybar, Wofi, and the Linux desktop environment |
| [`macos`](macos) | `.setup.sh`, the macOS `defaults` settings. Not a Stow package; `install.sh --macos-defaults` runs it |

A few useful stops on the tour:

- [`dev/.local/bin/dots`](dev/.local/bin/dots) is the command used to manage the setup.
- [`dev/.config`](dev/.config) contains the shared application configurations.
- [`desktop-linux/.config`](desktop-linux/.config) contains the Linux desktop setup.
- [`dev-macos/Installers`](dev-macos/Installers) contains optional macOS setup scripts.
- [`dev-macos/.config/raycast`](dev-macos/.config/raycast) holds Raycast script commands, snippets, and quicklinks; see its README for the one-time setup.
- [`dev-macos/.config/rex`](dev-macos/.config/rex) is the Rex config. Its `plugins/` folder is generated and not committed: run `leaf rex install` on a new Mac to bring the leaf plugin back.
- [`dev-macos/.config/rex/coder`](dev-macos/.config/rex/coder) is a Rex plugin for Coder workspaces. **Coder: Set Up Workspace** in the palette starts a workspace and its Rex server, then opens Add Remote Host with the address on your clipboard. **Coder: Start Workspace** and **Coder: Stop Workspace** handle the rest.

## Claude Code profiles

Each `~/.claude-<name>` directory is a Claude Code profile. `claude-<name>` runs
Claude Code with that profile, and on macOS `claude-<name>-link` points
`~/.claude` and Claude Desktop at it. Only the personal profile lives here,
in [`dev/.claude-personal`](dev/.claude-personal). Other profiles come from
their own private setups, so this repo never names them.

Skills that should be in more than one profile are copied into each profile,
not linked across profiles. The personal copies are in
`dev/.claude-personal/skills`. `dots doctor` reports a copy that differs from
another profile's copy, or from the skill a Homebrew cask ships. When it does,
copy the newer `SKILL.md` over the old ones. Plugins, such as pstack and
[`owen`](https://github.com/odonckers/conventions) (`/owen-mode`), are enabled
per profile in each `settings.json`.

## Private add-ons

A private setup can add config without this repo knowing about it:

| Drop-in folder | Loaded by |
| --- | --- |
| `~/.config/zsh/env.d/*.zsh` | `.zshenv` |
| `~/.config/zsh/rc.d/*.zsh` | `.zshrc` |
| `~/.config/dots/Brewfile.d/*` | `dots doctor`, as wanted packages |

Secrets never go in this repo. Keep them in `~/.zshenv.local`, which is not
tracked.

## New machine or Coder workspace

`install.sh` does the whole setup and is safe to run again. It links the
packages (backing up Stow conflicts under `~/.dotfiles-backup`), syncs copies, then
installs tools from the Brewfile and `dev-macos/Installers`.

```sh
git clone https://github.com/odonckers/.dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh                    # macOS, or Linux in Coder
~/.dotfiles/install.sh --tools            # also install tools on a Linux desktop
~/.dotfiles/install.sh --macos-defaults   # also apply macos/.setup.sh
```

In Coder, set the workspace's **Dotfiles URL** to this repository. Coder runs
`install.sh` on every start, links the dotfiles right away, and finishes the
tool install in the background (`tail -f ~/.local/state/dotfiles-install.log`).
Workspaces skip `desktop-linux`.

## First install

Install [GNU Stow](https://www.gnu.org/software/stow/), clone the repository,
then run the installer in link-only mode to set up links and copies without
installing the other tools.

```sh
git clone https://github.com/odonckers/.dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh --link-only
```

## Keeping it in sync

The repo is the record of the machine. When you install or remove something:

1. Edit the Brewfile (or the matching installer) by hand. Don't overwrite it
   with `brew bundle dump`, which drops the comments and `if OS.mac?` guards.
2. Run `dots doctor` and fix what it reports.
3. Commit the change. These are personal configurations, so review the parts you plan to use
and adapt them to your machine.
