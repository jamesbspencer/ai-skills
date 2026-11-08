#!/usr/bin/env bash
# Collects git status, changed files, and diff stats to scope a multi-agent code review in any git repository.
set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: Not inside a Git repository. Working directory: $(pwd)" >&2
  ls -la
  exit 1
fi

BASE_REF="${1:-HEAD}"

# Prevent command-line option/argument injection
if [[ "${BASE_REF}" =~ ^- ]]; then
  echo "Error: BASE_REF cannot start with a hyphen: ${BASE_REF}" >&2
  exit 1
fi

echo "=== REPOSITORY ROOT ==="
git rev-parse --show-toplevel

echo ""
echo "=== CURRENT BRANCH & STATUS ==="
git status -sb

echo ""
echo "=== CHANGED FILES (vs ${BASE_REF}) ==="
git diff --name-status "${BASE_REF}" -- || true

echo ""
echo "=== WORKING TREE & UNTRACKED FILES ==="
git status --short

echo ""
echo "=== DIFF STAT (vs ${BASE_REF}) ==="
git diff --stat "${BASE_REF}" -- || true

echo ""
echo "=== RECENT COMMITS ==="
git log -n 5 --oneline || true
