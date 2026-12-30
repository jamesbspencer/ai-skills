# `gitea`

> **Skill definition:** [`skills/gitea/SKILL.md`](../skills/gitea/SKILL.md)  
> **Supporting files:** [`scripts/check-gt.sh`](../skills/gitea/scripts/check-gt.sh), [`references/authentication.md`](../skills/gitea/references/authentication.md), [`references/gt-commands.md`](../skills/gitea/references/gt-commands.md), [`references/workflows.md`](../skills/gitea/references/workflows.md)  
> **Origin:** Custom skill targeting official [`gt` CLI (`gitea-cli` v2.x)](https://gitea.com/gitea/cli)

---

## What does it do?

`gitea` gives AI agents a complete, accurate operational playbook for managing self-hosted or cloud **Gitea** instances from the command line using the official `gt` CLI (`gitea-cli` v2.x, replacing legacy `tea`).

It covers:

- **Pre-flight Health Checks & Authentication:** Runs [`check-gt.sh`](../skills/gitea/scripts/check-gt.sh) or `gt doctor`, verifies `gt auth status`, supports stdin token login (`--with-token`), git credential integration (`gt auth setup-git`), multi-instance setups, and warns to prefer a custom CA certificate over `--insecure` TLS flags (which expose tokens and data to MITM attacks).
- **Context Detection & Global Flags:** Uses `git remote -v` (preferring `upstream` over `origin`) with overrides like `-R OWNER/REPO`, `--host`, `--user`, `-y/--yes`, and `--no-input`.
- **Machine-Readable Output:** Documents built-in `--json`, `-q/--jq` (no external `jq` needed), `--csv`, `--template`, and `GITEA_CLI_ERROR_FORMAT=json`.
- **Core Workflows:**
  - **Issues:** list, filter, view, create (with labels, assignees, milestones, deadlines, `--blocked-by`/`--blocking`), edit, comment, close, reopen.
  - **Pull Requests:** list, view, diff, checks, create (`--fill`, `--draft`), edit, ready, review/approve, merge (`--squash`, `--auto`, `--delete-branch`), checkout, clean.
  - **Repositories & Releases:** list, view, clone, create, fork, edit, set-default, delete (with user confirmation); release CRUD with notes files and assets.
  - **Gitea Actions:** list/view/run/enable/disable workflows, inspect/watch run logs, list secrets and variables.
  - **Direct API Access:** `gt api` under `/api/v1` with `{owner}`/`{repo}`/`{branch}` substitution, pagination, typed/raw fields, and `--dry-run`.
  - **Additional Built-ins:** labels, milestones, projects, branches, tags, wikis, webhooks, notifications, time tracking, orgs, teams, SSH/GPG keys, packages, admin, and aliases.

---

## How is it useful?

- **Prevents legacy `tea` hallucinations:** Many agents default to deprecated `tea` syntax; this skill ensures they use modern `gt` v2.x commands and flags accurately.
- **Safe, non-interactive automation:** Encourages `--with-token` via stdin, `--no-input`, `-y` where appropriate, and user confirmation before destructive commands like `gt repo delete` or `gt release delete`.
- **Structured data extraction:** Built-in `--json` and `-q/--jq` eliminate brittle text scraping when inspecting PRs, issues, or Actions runs.
- **Integrates with other skills:** Used directly by [`cpr`](./cpr.md) for PR creation/updates and [`plan`](./plan.md) for publishing specs and tracer-bullet tickets on Gitea.

---

## When to use it?

Use `gitea` when:

- Interacting with a self-hosted or cloud Gitea repository from the CLI.
- Creating, reviewing, checking, or merging Pull Requests on Gitea.
- Managing issues, milestones, blocking relationships, releases, or Actions workflow runs.
- Running authenticated `/api/v1` requests against Gitea with `gt api`.

---

## Usage Scenario

**Situation:** Your homelab CI workflow on a self-hosted Gitea instance just failed on PR #15, and you want to inspect the logs, check out the branch, push a fix, and enable auto-merge once checks pass.

1. The agent runs `./skills/gitea/scripts/check-gt.sh` to verify `gt` is installed, authenticated, and targeting the right host/repo.
2. It runs `gt pr checks 15` and `gt run list --json id,status,name` to locate the failing Actions run, then fetches logs via `gt run view <run-id> --log`.
3. It checks out the PR branch with `gt pr checkout 15`, fixes the failing step, commits, and pushes.
4. It verifies the updated status check with `gt pr checks 15` and sets `gt pr merge 15 --auto --squash --delete-branch` so the PR merges automatically as soon as CI turns green.
