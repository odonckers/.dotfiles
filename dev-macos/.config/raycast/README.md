# Raycast

Raycast keeps its settings in an encrypted database, so most of it can't live
here. The split is:

| Where | What |
| --- | --- |
| This folder | Script Commands, snippets, and quicklinks (code and lists) |
| Raycast Cloud Sync | Hotkeys, aliases, extension preferences, AI commands, MCP servers, window management |

Don't commit a `.rayconfig` export: it's an opaque binary and can contain
extension API tokens.

## Setup on a new Mac

`dots sync` links this folder to `~/.config/raycast/`. Then in Raycast:

1. **Script Commands:** Settings → Extensions → `+` → Add Script Directory →
   `~/.config/raycast/scripts`.
2. **Snippets:** run *Import Snippets* and pick `~/.config/raycast/snippets.json`.
3. **Quicklinks:** run *Import Quicklinks* and pick `~/.config/raycast/quicklinks.json`.
4. Sign in and turn on **Cloud Sync** for everything else.

Snippet and quicklink imports are one-way. Edit the JSON here and re-import it;
changes made in Raycast don't come back to these files (use *Export Snippets* /
*Export Quicklinks* to pull them back).

### What the quicklink import keeps

Raycast's importer reads only `name`, `link`, `icon` and `openWith`:

- **It skips any quicklink whose `link` already exists.** To pick up a renamed
  link or a new icon, delete the old quicklink in Raycast first.
- **`icon` must be one of Raycast's built-in icon names** (`brand-gitlab`,
  `magnifying-glass`, ...). Anything else, including `default`, becomes a blank
  document, so favicons can't be set from the file.
- **`tags` are ignored.** They're kept in the JSON as the source of truth; add
  them by hand with *Edit Quicklink* after importing.

Arguments are URL-encoded, so a `/` becomes `%2F`. For arguments that are part
of the path, like `group/repo`, add the `raw` modifier:
`{argument name="group/repo" | raw}`.

## Naming

Everything is named `Source: Action` in title case (`MDN: Search`,
`Rex: Open Session`), so typing the source in Raycast lists all its commands.
Script icons live in `scripts/icons/`.

Quicklink tags come from this list, so filtering by tag stays predictable:

| Tag | Use for |
| --- | --- |
| `bethel` | Bethel-internal sites |
| `git` | Anything on a git host |
| `repo` | Links that open or list repositories |
| `gitlab` | Bethel GitLab links |
| `code` | Repos, code search, and code review |
| `review` | Pull or merge requests waiting on you |
| `docs` | Documentation sites |
| `search` | Links that take a search query |
| `ai` | AI answers (Claude, Sourcebot Ask) |
| `people` | Finding people |
| `directory` | Bethel Directory |
| `web` | Web platform and frontend docs |
| `dotnet`, `auth` | .NET and identity docs |
| `infra` | Infrastructure docs (Terraform) |
| `spec` | Standards and RFCs |

## Scripts

| Script | What it does |
| --- | --- |
| `rex-session.sh` | Finds a repo under `~/dev` by name and shows its Rex session, or creates one there (named after the repo) running `claude` or a plain shell. Talks to Rex over AppleScript. |
| `rex-dotfiles.sh` | Shows the `dotfiles` Rex session, or creates one in `~/.dotfiles` running Neovim. |
| `rex-run.sh` | Runs a command in a new tab of the Rex session you used last. |
| `dots-sync.sh` | Runs `dots sync`. |

New scripts need the `@raycast.*` header comments and must be executable
(`chmod +x`). Raycast picks them up from the directory automatically.

Rex can also be scripted with `rex://` links and its AppleScript dictionary
(`new session`, `run command`, `show`, `perform` for any Rex action, including
ones defined in `~/.config/rex/init.lua`). Open Script Editor → File → Open
Dictionary → Rex to see it all.
