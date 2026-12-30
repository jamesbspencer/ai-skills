---
name: cpr
description: >-
  Commit, push, and PR workflow: pre-commit PII/secrets auditing, documentation
  synchronization, verification-before-completion gate, conventional commits,
  branch-disposition finishing menu, remote push, and GitHub (`gh`) or Gitea
  (`gt`) Pull Request creation or update. Use whenever committing, pushing,
  finishing a branch, or opening/updating a PR for code or documentation changes.
version: 2.2.0
author: Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [git, cpr, pr, pull-request, pre-commit, pii-audit, secrets, conventional-commits, workflow]
---

# CPR: Commit, Push, and PR Workflow

End-to-end procedure for auditing, verifying, documenting, committing, pushing, and finishing a branch (or opening/updating a PR).

---

## Workflow Overview

```mermaid
graph TD
    A["1. Inspect & PII Audit"] --> B{"Leaks Found?"}
    B -- "Fixable" --> C["2. Auto-Sanitize"]
    B -- "Unfixable" --> D["HALT: Notify User"]
    B -- "No" --> E["3. Documentation Sync"]
    C --> E
    E --> F["4. Verification Gate, Stage & Commit"]
    F --> G{"Feature Branch & Unspecified?"}
    G -- "Yes" --> H["5. Choose Disposition (PR / Merge / Keep / Discard)"]
    G -- "No" --> I["6. Push & Create/Update PR"]
    H -- "Push / PR" --> I
    H -- "Merge / Local / Discard" --> J["Done"]
```

---

## Phase 1: Review Uncommitted Changes for PII & Secrets

1. Inspect changed and untracked files:
   ```bash
   git status -s && git status -u
   ```
2. Run the bundled scanner:
   ```bash
   ./skills/cpr/scripts/check-pii.sh
   # Or global install: ~/.gemini/config/skills/cpr/scripts/check-pii.sh
   ```
3. Manually inspect `git diff -U0` and `git diff --cached -U0` for:
   - **Credentials & secrets:** passwords, bearer tokens, API keys (`sk-...`, `ghp_...`, JWTs), private keys (`.key`, `.pem`).
   - **PII:** real names, addresses, phone numbers, personal emails.
   - **Public IPs & personal domains:** replace public WAN IPs and personal ingress domains with `${VAR_NAME}` or `example.com`. Private RFC 1918 / loopback IPs and internal `.lan` hostnames are allowed when standard for the repo.
   - **Sensitive config files:** `.env`, `.env.*`, `acme.json`, live token configs (must be gitignored with `.example` templates).

For exhaustive patterns and remediation steps, see [references/pii-remediation.md](references/pii-remediation.md).

---

## Phase 2: Fix PII Leaks & Remediation Protocol

1. **Parameterize secrets:** Move literals to `.env` (gitignored) and reference `${VARIABLE_NAME}`.
2. **Template sanitization:** Copy sanitized config to `<file>.example` with `<PLACEHOLDER>` values, add `<file>` to `.gitignore`, and untrack via `git rm --cached <file>`.
3. **Domain & IP sanitization:** Replace hardcoded personal domains/IPs with `${VAR_NAME}` or `example.com`.

### CRITICAL HALT RULE: Unfixable Leaks
If a leak cannot be safely remediated without risk of data loss, breakage, or ambiguity: **STOP immediately**, do **not** commit or push, and notify the user with file path, line number, redacted value, reason it cannot be auto-fixed, and a prompt for instructions.

---

## Phase 3: Ensure All Documentation is Up to Date

Audit each changed file against related docs before committing:
- **Catalog & guides:** Update `README.md`, `docs/`, routing/architecture tables, Mermaid diagrams, and environment variable documentation when behavior, skills, flags, services, routes, or auth rules change.
- **Integrity:** Ensure all relative markdown links and symbol references resolve cleanly.

---

## Phase 4: Verification Gate, Selective Staging & Conventional Commit

### 0. Verification-Before-Completion Gate
Before committing, pushing, or claiming work is ready:
- Run the repository's relevant verification command(s) (tests, lint, typecheck, build) **in the current turn** after the final edit — never rely on earlier or assumed passes.
- Inspect the exit code and summary output directly. If verification fails or was skipped, report the exact failure or gap instead of claiming completion.

### 1. Stage Changes Selectively
Never run a blind `git add .` without checking untracked files:
```bash
git add <file1> <file2> ...   # or git add -u for reviewed tracked edits
git diff --cached --stat
```

### 2. Commit Using Conventional Commits
```bash
git commit -m "$(cat <<'EOF'
<type>(<scope>): <imperative summary>

<Detailed body explaining WHY, WHAT, and impact>

- Key changes, documentation updates, and verification run
EOF
)"
```
See [references/conventional-commits.md](references/conventional-commits.md) for commit types and scopes.

---

## Phase 5: Branch Disposition (Feature Branches Only)

When working on a non-default branch (e.g., `feature/<slug>`):
- **If the user already asked to push or open/update a PR**, proceed directly to **Phase 6**.
- **If integration method is unspecified**, ask **before pushing** so unwanted/discarded branches are never published:
  1. **Push & open/update a Pull Request** (recommended for shared/protected branches)
  2. **Merge locally** into the base branch and re-run verification (no push)
  3. **Keep branch as-is** (ask whether to push or keep local-only)
  4. **Discard branch** *(explicit confirmation required — also remove its worktree via [`git-worktrees`](../git-worktrees/SKILL.md), use `git branch -D` if unmerged, and run `git push origin --delete <branch-name>` only if already pushed)*

---

## Phase 6: Push & Create/Update Pull Request (PR)

### 1. Push to Remote (Options 1, 3-pushed, or direct default-branch commit)
```bash
git branch --show-current && git remote -v
git push                      # or git push -u origin <branch-name>
git status
```

### 2. Create or Update PR (Option 1)
Detect the host from `git remote -v` (preferring `upstream` over `origin` when both exist) and use `gh` (GitHub) or `gt` (`gitea-cli` v2.x; see [`skills/gitea/SKILL.md`](../gitea/SKILL.md)).

Follow [references/pr-workflow.md](references/pr-workflow.md) for the PR body template (`Summary`, `Evidence`, `Merge Danger`) and exact `gh` / `gt` commands.

### Skip PR When Pushing Directly to Default Branch
When committing directly to `main`/`master` (no branch protection and no feature branch requested), skip PR creation and report the commit SHA and status.

### Final Output
Include the verification command result, commit SHA, branch/disposition, PII audit result, and clickable PR URL (when created/updated).

---

## Attribution

- PR body template (`Summary`, `Evidence`, `Merge Danger`): adapted from [`mattpocock/skills` (`skills/engineering/pr`)](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/pr) (MIT License, commit `558baad`), originally inspired by Dex Horthy / Humanlayer [`show-me`](https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md).
- Phase 4 verification-before-completion gate and Phase 5 branch-disposition menu: adapted from [`obra/superpowers`](https://github.com/obra/superpowers) (`verification-before-completion`, `finishing-a-development-branch`, MIT License). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
