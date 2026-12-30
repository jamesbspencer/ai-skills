---
name: gitea
description: >-
  Manage Gitea repositories, issues, pull requests, releases, Actions runs, and
  API requests via the official gt CLI (gitea-cli). Use when interacting with
  self-hosted or cloud Gitea instances from the command line.
version: 2.0.0
author: community, Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [gitea, gt, gitea-cli, git, devops, ci-cd, code-hosting, self-hosted]
---

# Gitea (`gt` CLI / gitea-cli)

Manage Gitea repositories, issues, pull requests, releases, Actions workflows, and API requests using the official [`gt` CLI](https://gitea.com/gitea/cli) (`gitea-cli` v2.x, replacing legacy `tea`).

## Environment & Installation

- **CLI Binary**: `gt` (commonly installed via package manager or release binary on `PATH`)
- **Server URL**: Configure via `gt auth login` or `GITEA_INSTANCE_URL` / `--host`
- **TLS Note**: Prefer trusting your instance's custom CA certificate. Only pass `--insecure` (or `GITEA_INSTANCE_INSECURE=true`) when necessary for self-signed dev instances, as disabling TLS verification exposes tokens and data to MITM attacks

## Before Any Operation

Run the health check script ([check-gt.sh](./scripts/check-gt.sh)) or `gt doctor`:

```bash
# From repository root:
./skills/gitea/scripts/check-gt.sh

# Or from global installation:
~/.gemini/config/skills/gitea/scripts/check-gt.sh

# Or directly:
gt --version && gt auth status && gt doctor
```

If not authenticated, log in interactively or via token on stdin:

```bash
printf '%s\n' "$GITEA_TOKEN" | gt auth login --host "${GITEA_INSTANCE_URL}" --with-token
# For self-signed TLS:
printf '%s\n' "$GITEA_TOKEN" | gt auth login --host "${GITEA_INSTANCE_URL}" --insecure --with-token
# Configure git credential helper to use gt:
gt auth setup-git
```

For multi-instance auth, OAuth, SSH key signing, and environment variables, see [references/authentication.md](references/authentication.md).

## Context Detection & Global Flags

Inside a git repository, `gt` auto-detects the Gitea instance and repository from git remotes (preferring `upstream` over `origin` when both exist, like `gh`). Override with global flags before or after the command name:

- `-R, --repo OWNER/REPO` — target a specific repository (`OWNER/REPO`, `HOST/OWNER/REPO`, or URL)
- `--host URL` — target a specific Gitea instance
- `--user name` — select an account on the instance
- `--remote name` — git remote for repo discovery
- `--cwd directory` — working directory for repo discovery
- `-y, --yes` — accept confirmations without prompting
- `--no-input` — disable prompts and implicit editor/browser interactions

```bash
git remote -v 2>/dev/null
gt auth status
```

## Output Formatting

`gt` supports machine-readable output directly on commands:

- `--json fields` — output JSON with specified comma-separated fields (`gt schema` lists available fields)
- `-q, --jq expression` — filter JSON output with a built-in jq expression (no external `jq` required)
- `--csv fields` — output CSV with specified comma-separated fields
- `--template template` — format JSON output with a Go template

For structured error output on stderr, set `GITEA_CLI_ERROR_FORMAT=json`.

## Core Workflows

### Issues

```bash
gt issue list                                 # open issues in current repo
gt issue list --state closed --label bug      # filter by state/label
gt issue view 42                              # inspect an issue
gt issue create --title "Bug: login fails" --body "Steps to reproduce..." --label bug --assignee alice
gt issue edit 42 --title "New title" --add-label enhancement --add-assignee bob
gt issue comment 42 --body "Fixed in abc123"
gt issue close 42
gt issue reopen 42
```

Flags on `gt issue create`: `-t/--title`, `-b/--body`, `-F/--body-file`, `-l/--label`, `-a/--assignee` (`@me` for self), `-m/--milestone`, `--deadline`, `--blocked-by`, `--blocking`, `--attachment`.

### Pull Requests

```bash
gt pr list                                    # open PRs
gt pr list --state closed --json number,title,state
gt pr view 15                                 # view PR details (defaults to current branch)
gt pr diff 15                                 # show PR diff
gt pr checks 15                               # show status checks
gt pr create --title "Add auth" --body "Implements OAuth2" --base main --head feature-branch
gt pr create --fill                           # title/body from single-commit branch
gt pr create --draft --title "WIP auth"       # create draft PR
gt pr edit 15 --title "New title" --add-reviewer alice
gt pr ready 15                                # mark draft ready for review
gt pr review 15 --approve                     # approve / review PR
gt pr merge 15 --squash --delete-branch       # --merge, --rebase, --squash, or --method <style>
gt pr merge 15 --auto --squash                # merge once required checks pass
gt pr checkout 15                             # check out PR branch locally
gt pr clean 15                                # delete branches of merged/closed PR
```

For fork-based PRs, use `--head OWNER:BRANCH`.

### Repositories

```bash
gt repo list                                  # list repositories
gt repo view owner/repo
gt repo clone owner/repo                      # clone from Gitea
gt repo create my-project --public --description "A new project" --license MIT
gt repo fork owner/repo                       # fork repository
gt repo edit --description "Updated" --default-branch main
gt repo set-default owner/repo                # set default repo for directory
gt repo delete owner/repo                     # destructive — confirm with user first
```

### Releases

```bash
gt release list
gt release view v1.0.0
gt release create v1.0.0 --title "v1.0.0" --notes "Release notes" --target main
gt release create v1.0.0 --notes-file CHANGELOG.md --asset ./dist/binary.tar.gz
gt release create v2.0.0-rc1 --prerelease --draft
gt release edit v1.0.0 --title "Patch Release"
gt release delete v1.0.0 --yes   # destructive — confirm with user first
```

### Actions (Workflows & Runs)

```bash
gt workflow list
gt workflow view ci.yml
gt workflow run ci.yml --ref main
gt workflow enable ci.yml
gt workflow disable ci.yml

gt run list
gt run view 42
gt run view 42 --log
gt run watch 42
gt secret list
gt variable list
```

### Direct API Access

`gt api` calls endpoints under `/api/v1` and auto-replaces `{owner}`, `{repo}`, and `{branch}`:

```bash
gt api repos/{owner}/{repo}
gt api -X PUT repos/{owner}/{repo}/topics/ci
gt api -X GET repos/{owner}/{repo}/commits -f sha=main
gt api -X POST repos/{owner}/{repo}/issues/42/comments -f body="Looks good"
gt api --paginate --slurp repos/{owner}/{repo}/issues
gt api --dry-run -X DELETE repos/{owner}/{repo}/topics/old-topic
```

- `-f/--raw-field` sends a string value; `-F/--field` sends a typed JSON value (`@FILE` / `@-`).
- For `GET`/`HEAD`, fields become query parameters. For other methods, they become a JSON body.

### Other Built-in Commands

- `gt label`, `gt milestone`, `gt project`, `gt branch`, `gt tag`, `gt wiki`, `gt webhook`
- `gt notification`, `gt time`, `gt org`, `gt team`, `gt ssh-key`, `gt gpg-key`, `gt package`
- `gt search`, `gt activity`, `gt status`, `gt browse`, `gt admin`, `gt config`, `gt alias`, `gt doctor`

## Troubleshooting

- **Not logged in / 401**: Run `gt auth status` and `gt doctor`. Re-authenticate with `gt auth login --host <URL> --with-token` (or `gt auth refresh` for OAuth).
- **Wrong host or repo**: Check `git remote -v` and `gt doctor`. Override with `--host <URL>` and `-R OWNER/REPO`.
- **Self-signed TLS error**: Re-run `gt auth login --host <URL> --insecure` or set `GITEA_INSTANCE_INSECURE=true`.
- **Command or flag lookup**: Run `gt <command> <subcommand> --help` or `gt help environment` / `gt help formatting`.

## Additional References

- [references/authentication.md](references/authentication.md) — `gt auth` setup, credential stores, multi-instance & env vars
- [references/gt-commands.md](references/gt-commands.md) — command overview across `gt` v2.x categories
- [references/workflows.md](references/workflows.md) — common multi-step workflows and `gt api` patterns
