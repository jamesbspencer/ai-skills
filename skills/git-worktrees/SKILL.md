---
name: git-worktrees
description: >-
  Creates, verifies, and cleans up isolated Git worktrees for parallel feature
  development or subagent tasks without polluting the main working tree. Use
  when the user asks to work in a worktree, isolate a branch, run parallel
  branches/agents safely, or clean up finished worktrees.
---

# Git Worktrees

Isolate feature or subagent work in a dedicated Git worktree so the primary checkout stays clean and parallel tasks never collide.

## 1. Choose Location (Deterministic Order)

Pick the first location that applies and store it as `<worktree-root>`:
1. **Existing repo convention:** If `.worktrees/` or `worktrees/` already exists in the repo root, reuse it.
2. **Project-local (default):** `.worktrees` inside the repo root.
3. **External fallback:** If the repo should not hold local worktree directories (or the user asks), use `../<repo-name>-worktrees` (skip Section 2).

## 2. Verify Ignore Safety (Project-Local Only)

Before creating a project-local worktree, confirm Git ignores `<worktree-root>` (**include the trailing slash** so `.gitignore` entries like `.worktrees/` match even before the directory exists):

```bash
git check-ignore -q -- "<worktree-root>/" 2>/dev/null
```

If **not** ignored:
1. Add `<worktree-root>/` to `.gitignore`.
2. Commit or note the `.gitignore` change explicitly before continuing so untracked worktree contents are never staged accidentally.

## 3. Create the Worktree & Branch

Validate `<branch-slug>` as lowercase hyphenated alphanumeric (`^[a-z0-9-]+$`) with no `..`, `/`, or leading `-`. Quote all paths and pass `--` where supported:

```bash
# New branch from current HEAD (or optional [<base-ref>])
git worktree add -b "<branch-name>" -- "<worktree-root>/<branch-slug>" [<base-ref>]

# Existing local branch (fails if already checked out in another worktree)
git worktree add -- "<worktree-root>/<branch-slug>" "<branch-name>"

# Existing remote-tracking branch (avoids detached HEAD)
git worktree add -b "<branch-name>" --track -- "<worktree-root>/<branch-slug>" "origin/<branch-name>"
```

## 4. Setup & Baseline Verification

Inside the new worktree, establish a known-good starting state **before** editing:

1. Install or link project dependencies if needed (detect from lockfile/manifest; never hardcode a single stack).
2. Run the project's fast baseline test suite or build check.
3. Report the worktree path, branch name, and baseline result:
   - **Passing:** Proceed with the task inside the worktree.
   - **Failing:** Stop and report the pre-existing failure rather than masking it inside new changes.

## 5. Handoff & Cleanup

When work finishes (after merging, opening a PR via [`cpr`](../cpr/SKILL.md), or confirming discard):

```bash
# Inspect active worktrees and ensure no uncommitted work is lost
git worktree list
git -C "<worktree-root>/<branch-slug>" status --short

# Remove a finished worktree and prune stale metadata
git worktree remove -- "<worktree-root>/<branch-slug>"
git worktree prune
```

- Only delete a worktree with uncommitted changes (`--force`) after explicit user confirmation.
- Use `git branch -d -- "<branch-name>"` for merged branches; use `git branch -D -- "<branch-name>"` only after explicit user confirmation to discard an unmerged branch.

## Completion Criteria

- Worktree exists at `<worktree-root>/<branch-slug>`, is ignored (via trailing-slash check) if project-local, and sits on the intended non-detached branch.
- Baseline verification result was observed inside the worktree before edits began.
- On cleanup, `git worktree list` no longer lists the removed path.

## Attribution

Adapted from [`obra/superpowers`](https://github.com/obra/superpowers) (`using-git-worktrees`). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
