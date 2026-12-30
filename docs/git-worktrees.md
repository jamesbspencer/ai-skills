# `git-worktrees`

> **Skill definition:** [`skills/git-worktrees/SKILL.md`](../skills/git-worktrees/SKILL.md)  
> **Origin:** Adapted from [`obra/superpowers`](https://github.com/obra/superpowers) (`using-git-worktrees`)

---

## What does it do?

`git-worktrees` creates, verifies, and cleans up isolated Git worktrees so parallel feature branches or subagent tasks never pollute your primary checkout.

1. **Deterministic location:** Reuses existing `.worktrees/` / `worktrees/`, defaults to `.worktrees/<branch-slug>`, or falls back to a sibling `../<repo>-worktrees/<branch-slug>`.
2. **Ignore safety:** Confirms project-local worktree directories are ignored by Git (`git check-ignore`) before creating a worktree.
3. **Baseline verification:** Runs setup and baseline tests inside the new worktree *before* edits start, so pre-existing failures are caught immediately.
4. **Safe cleanup:** Inspects `git worktree list` and worktree status before removing worktrees or pruning metadata.

---

## When to use it?

- Starting an isolated feature branch while keeping `main` clean.
- Running multiple agents or tasks concurrently on the same repository.
- Reviewing or testing a branch/PR side-by-side with your current work.

---

## Usage Scenario

**Situation:** You want to implement an auth refactor on a new branch without disturbing uncommitted notes in your main checkout.

1. You say: *"Create a worktree for `feat/auth-refactor` and run the baseline tests."*
2. The agent checks `.gitignore` for `.worktrees/`, creates `.worktrees/feat-auth-refactor` on branch `feat/auth-refactor`, runs the baseline suite, and confirms green before starting edits.
3. After shipping via [`cpr`](./cpr.md), it removes the worktree and runs `git worktree prune`.
