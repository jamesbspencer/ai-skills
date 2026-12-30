# `init-repo`

> **Skill definition:** [`skills/init-repo/SKILL.md`](../skills/init-repo/SKILL.md)

---

## What does it do?

`init-repo` bootstraps a new repository with a Git repo, baseline secret-exclusion `.gitignore`, and starter agent guidance files (`AGENTS.md`, `CLAUDE.md`, `README.md`).

1. **Safe Git initialization:** Checks that `git` is installed and initializes `TARGET_DIR` if it is not already its own repository root (including when nested inside a parent repo).
2. **Baseline secret exclusions:** Creates a `.gitignore` covering `.env`, `.env.*` (except `.env.example`), `.env.passwords`, `.bws`, keys/certs, backups, temp files, and common caches.
3. **Generic agent guidance:** Creates `AGENTS.md`, `CLAUDE.md` (matching copy), and `README.md` parameterized with the target directory name—no dangling references to other repositories.
4. **Safe file writes:** Refuses symlinks, skips existing files by default (pass `-f` / `--force` to overwrite regular files), and writes atomically via a temporary file and `mv`.

---

## When to use it?

- Bootstrapping a brand-new repository or standalone project.
- Adding baseline `.gitignore`, `AGENTS.md`, `CLAUDE.md`, and `README.md` files to an empty or uninitialized directory.

---

## Usage

```bash
# Initialize the current directory
./skills/init-repo/scripts/init-repo.sh

# Initialize a specific directory (created if missing)
./skills/init-repo/scripts/init-repo.sh path/to/my-repo

# Overwrite existing regular files (symlinks are still refused)
./skills/init-repo/scripts/init-repo.sh --force path/to/my-repo

# Show help
./skills/init-repo/scripts/init-repo.sh --help
```

After running, replace the verification placeholder in `AGENTS.md` (and `CLAUDE.md`) with the new repository's actual test and secret-audit commands.
