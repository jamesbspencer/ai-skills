# `gt` Command Reference (`gitea-cli` v2.3.0)

Quick overview of built-in command groups in `gt`. For exact flags on any command, run `gt <command> <subcommand> --help` or `gt schema`.

## Core Commands

| Command | Subcommands |
|---|---|
| `gt auth` | `login`, `logout`, `refresh`, `setup-git`, `status`, `switch`, `token` |
| `gt repo` | `clone`, `create`, `delete`, `edit`, `fork`, `list`, `set-default`, `view`, etc. |
| `gt issue` | `attachment`, `close`, `comment`, `create`, `delete`, `edit`, `list`, `lock`, `move`, `pin`, `reopen`, `timeline`, `unlock`, `unpin`, `view` |
| `gt pr` | `attachment`, `backport`, `checkout`, `checks`, `clean`, `close`, `comment`, `create`, `delete`, `diff`, `edit`, `list`, `lock`, `merge`, `pin`, `queue`, `ready`, `reopen`, `review`, `status`, `timeline`, `unlock`, `unpin`, `update-branch`, `view` |
| `gt release` | `list`, `view`, `create`, `edit`, `delete` (use `--yes` to skip confirmation) |
| `gt org` | Manage organizations |
| `gt browse` | Open the repository in the browser |

## Actions Commands

| Command | Purpose |
|---|---|
| `gt run` | View and manage Actions workflow runs |
| `gt runner` | Manage Actions runners |
| `gt secret` | Manage Actions secrets (repo, org, or user) |
| `gt variable` | Manage Actions variables (repo, org, or user) |
| `gt workflow` | View, run, enable, and disable Actions workflows |

## Additional Commands

| Command | Purpose |
|---|---|
| `gt api` | Make authenticated `/api/v1` requests (`-X`, `-f`, `-F`, `--paginate`, `--slurp`, `--dry-run`) |
| `gt branch` | Manage remote branches and protection rules |
| `gt tag` | Manage tags and tag protection rules |
| `gt commit` | Work with commits of a repository |
| `gt label` | Manage labels |
| `gt milestone` | Manage milestones |
| `gt project` | Manage projects |
| `gt wiki` | Manage repository wiki pages |
| `gt webhook` | Manage webhooks |
| `gt notification` | Read and triage notifications |
| `gt time` | Track time spent on issues and pull requests |
| `gt team` | Manage organization teams and access |
| `gt package` | Manage packages |
| `gt ssh-key` / `gt gpg-key` | Manage SSH and GPG keys |
| `gt search` / `gt activity` / `gt status` | Search and inspect activity across repos |
| `gt doctor` | Check `gt` setup for the current directory |
| `gt config` / `gt alias` / `gt extension` | Settings, aliases, and extensions |
| `gt schema` | Print the JSON fields commands output |
| `gt admin` | Instance administration |
| `gt completion` / `gt upgrade` / `gt version` | Shell completions, self-update, and version |

## Help Topics

```bash
gt help environment
gt help formatting
gt help exit-codes
gt help extensions
```
