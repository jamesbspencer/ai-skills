---
name: init-repo
description: >-
  Initialize a new repository with baseline .gitignore, AGENTS.md, CLAUDE.md,
  and README.md files. Use when bootstrapping a new repo or setting up
  standard agent guidance files.
---

# Initialize Repository

Bootstrap a new repository with a Git repo, baseline secret-exclusion `.gitignore`, and starter agent guidance files via [`init-repo.sh`](./scripts/init-repo.sh).

## Workflow

1. Run the script against the target directory (defaults to `.`):
   ```bash
   ./skills/init-repo/scripts/init-repo.sh [TARGET_DIR]
   ```
   - Use `-f` / `--force` only when intentionally overwriting existing regular files.
   - Use `--` before a path starting with `-`.
   - Run with `-h` / `--help` to see all options.
2. The script performs these steps safely:
   - Initializes a Git repository if `TARGET_DIR` is not already its own repo root (handles nested directories inside a parent repo).
   - Creates `.gitignore` with baseline secret, key, backup, and cache exclusions.
   - Creates `AGENTS.md`, `CLAUDE.md` (matching copy), and `README.md` parameterized with the target directory name.
   - Refuses symlinks, skips existing files by default, and writes atomically via temp file + `mv`.
3. Verify the created files and customize `AGENTS.md` (and `CLAUDE.md`) with the new repository's real test and verification commands.

## Reference Material

- For repository standards, see [Repository Standards](./references/standards.md).
- For implementation details, see [init-repo.sh](./scripts/init-repo.sh).
