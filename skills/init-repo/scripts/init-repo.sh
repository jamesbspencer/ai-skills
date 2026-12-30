#!/usr/bin/env bash
#
# init-repo.sh - Initialize a new repository with baseline agent guidance files
#
# Usage:
#   ./skills/init-repo/scripts/init-repo.sh [OPTIONS] [TARGET_DIR]
#
# Options:
#   -f, --force   Overwrite existing regular files (symlinks are still refused)
#   -h, --help    Show this help message and exit
#   --            Treat remaining arguments as positional (allows paths starting with '-')
#
# Creates in TARGET_DIR (default: current directory):
#   - Git repository (if TARGET_DIR is not already a repository root)
#   - .gitignore (baseline secret and artifact exclusions)
#   - AGENTS.md (starter guidance for AI coding agents)
#   - CLAUDE.md (copy of AGENTS.md for Claude-specific tooling)
#   - README.md (starter repository documentation)

set -euo pipefail

if [[ -t 1 ]]; then
    GREEN=$'\033[0;32m'
    BLUE=$'\033[0;34m'
    NC=$'\033[0m'
else
    GREEN=''
    BLUE=''
    NC=''
fi

if [[ -t 2 ]]; then
    RED=$'\033[0;31m'
    YELLOW=$'\033[1;33m'
    NC_ERR=$'\033[0m'
else
    RED=''
    YELLOW=''
    NC_ERR=''
fi

print_status() {
    printf '%s>>>%s %s\n' "$BLUE" "$NC" "$1"
}

print_success() {
    printf '%s✓%s %s\n' "$GREEN" "$NC" "$1"
}

print_warning() {
    printf '%s⚠%s %s\n' "$YELLOW" "$NC_ERR" "$1" >&2
}

print_error() {
    printf '%s✗%s %s\n' "$RED" "$NC_ERR" "$1" >&2
}

usage() {
    cat << 'EOF'
Usage: init-repo.sh [OPTIONS] [TARGET_DIR]

Initialize a new repository with baseline .gitignore, AGENTS.md, CLAUDE.md,
and README.md files.

Options:
  -f, --force   Overwrite existing regular files (symlinks are still refused)
  -h, --help    Show this help message and exit
  --            Treat remaining arguments as positional
EOF
}

FORCE=false
TARGET_ARG="."
TARGET_SET=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -f|--force)
            FORCE=true
            shift
            ;;
        --)
            shift
            if [[ $# -gt 0 ]]; then
                if [[ "$TARGET_SET" == true ]]; then
                    print_error "Unexpected extra argument: $1"
                    exit 1
                fi
                TARGET_ARG="$1"
                TARGET_SET=true
                shift
            fi
            if [[ $# -gt 0 ]]; then
                print_error "Unexpected extra argument: $1"
                exit 1
            fi
            ;;
        -*)
            print_error "Unknown option: $1"
            usage >&2
            exit 1
            ;;
        *)
            if [[ "$TARGET_SET" == true ]]; then
                print_error "Unexpected extra argument: $1"
                exit 1
            fi
            TARGET_ARG="$1"
            TARGET_SET=true
            shift
            ;;
    esac
done

if [[ -z "$TARGET_ARG" ]]; then
    print_error "Target directory must not be empty"
    exit 1
fi

if ! command -v git >/dev/null 2>&1; then
    print_error "git is required but was not found in PATH"
    exit 1
fi

TEMP_FILES=()
cleanup() {
    for tmp in "${TEMP_FILES[@]+"${TEMP_FILES[@]}"}"; do
        rm -f -- "$tmp"
    done
}
trap cleanup EXIT

if [[ ! -d "$TARGET_ARG" ]]; then
    mkdir -p -- "$TARGET_ARG"
fi

TARGET_DIR="$(CDPATH="" cd -- "$TARGET_ARG" && pwd -P)"
REPO_NAME="$(basename -- "$TARGET_DIR")"

# Initialize git repository if TARGET_DIR is not already its own repo root
# (avoids skipping git init when nested inside a parent repository).
GIT_TOP="$(git -C "$TARGET_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
if [[ "$GIT_TOP" != "$TARGET_DIR" ]]; then
    print_status "Initializing git repository in ${TARGET_DIR}..."
    git -C "$TARGET_DIR" init
else
    print_status "Git repository already initialized in ${TARGET_DIR}"
fi

# Atomically write stdin to TARGET_DIR/<filename>.
# Refuses symlinks and skips existing files unless --force is set.
write_safe_file() {
    local name="$1"
    local dest="${TARGET_DIR}/${name}"

    if [[ -L "$dest" ]]; then
        cat >/dev/null
        print_error "Refusing to overwrite symlink: ${dest}"
        return 1
    fi

    if [[ -e "$dest" && "$FORCE" != true ]]; then
        cat >/dev/null
        print_warning "Skipping existing ${name} (use --force to overwrite)"
        return 0
    fi

    print_status "Creating ${name}..."
    local tmp
    tmp="$(mktemp "${TARGET_DIR}/.${name}.tmp.XXXXXXXX")"
    TEMP_FILES+=("$tmp")
    cat > "$tmp"
    mv -- "$tmp" "$dest"
    print_success "Created ${name}"
}

GITIGNORE_CONTENT=$(cat << 'EOF'
# Secrets and local environment files
.env
.env.*
!.env.example
.env.passwords
.bws
*.key
*.pem
*.pfx
id_rsa*
id_ed25519*
id_ecdsa*

# Backups and temporary files
*.backup.*
*.tmp
*.bak

# OS and tooling caches
.DS_Store
Thumbs.db
__pycache__/
*.py[cod]
node_modules/
EOF
)

AGENTS_CONTENT=$(
    printf '# AGENTS.md\n\nRepository guidance for AI coding agents working in `%s`.\n' "$REPO_NAME"
    cat << 'EOF'

## Verification

Run the project's tests and secret/PII checks before committing changes.
Replace this placeholder with the exact commands for this repository.

Parameterize tokens, credentials, private keys, personal domains, and public IPs with `${VAR_NAME}` or `example.com`.

<important if="you are writing or modifying bash scripts">
- Use `set -euo pipefail`.
- Use pre-increment (`((++VAR))`) rather than post-increment (`((VAR++))`); incrementing from `0` with post-increment exits `1`.
</important>

<important if="you are adding, renaming, or removing a skill">
- Put each skill in `skills/<name>/SKILL.md` with lowercase hyphenated `name` and a concise third-person trigger `description` (keep body ≤ 200 lines; put deep reference in `references/` or `examples/`).
- Put deterministic, repeatable logic in executable scripts under `scripts/`.
- Keep `README.md`, `docs/`, and tests synchronized with any changes.
</important>
EOF
)

README_CONTENT=$(
    printf '# %s\n\nStarter repository initialized with baseline agent guidance and secret-exclusion defaults.\n' "$REPO_NAME"
    cat << 'EOF'

## Files Created

- `.gitignore` — baseline exclusions for secrets, keys, backups, and caches
- `AGENTS.md` — repository guidance for AI coding agents
- `CLAUDE.md` — copy of `AGENTS.md` for Claude-specific tooling
- `README.md` — this overview

## Suggested Layout

Add directories as needed as the repository grows:

```text
├── docs/       # Human-readable guides
├── skills/     # Optional: skill definitions (<name>/SKILL.md)
└── tests/      # Automated test suite
```
EOF
)

write_safe_file ".gitignore" <<< "$GITIGNORE_CONTENT"
write_safe_file "AGENTS.md" <<< "$AGENTS_CONTENT"
write_safe_file "CLAUDE.md" <<< "$AGENTS_CONTENT"
write_safe_file "README.md" <<< "$README_CONTENT"
