#!/usr/bin/env bash
#
# test_collect_review_scope.sh - Unit & integration test suite for collect_review_scope.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
SCOPE_SCRIPT="${REPO_ROOT}/skills/code-review/scripts/collect_review_scope.sh"

FAILED_TESTS=0
TOTAL_TESTS=0

assert_eq() {
  local expected="$1"
  local actual="$2"
  local msg="$3"
  ((++TOTAL_TESTS))
  if [[ "$expected" == "$actual" ]]; then
    echo "  ✅ PASS: $msg"
  else
    echo "  ❌ FAIL: $msg (Expected '$expected', got '$actual')"
    ((++FAILED_TESTS))
  fi
}

assert_match() {
  local pattern="$1"
  local content="$2"
  local msg="$3"
  ((++TOTAL_TESTS))
  if echo "$content" | grep -qE "$pattern"; then
    echo "  ✅ PASS: $msg"
  else
    echo "  ❌ FAIL: $msg (Output did not match pattern '$pattern')"
    ((++FAILED_TESTS))
  fi
}

echo "=== Running test_collect_review_scope.sh ==="

# 1. Test failure outside of a git repository
NON_GIT_DIR=$(mktemp -d)
set +e
output=$(cd "$NON_GIT_DIR" && bash "$SCOPE_SCRIPT" 2>&1)
exit_code=$?
set -e
rm -rf "$NON_GIT_DIR"

assert_eq 1 "$exit_code" "Fails with exit code 1 outside git repo"
assert_match "Not inside a Git repository" "$output" "Logs error when outside git repo"

# 2. Test option/argument injection rejection
set +e
output=$(bash "$SCOPE_SCRIPT" "--output=/tmp/injected" 2>&1)
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Rejects hyphen-prefixed BASE_REF with exit code 1"
assert_match "cannot start with a hyphen" "$output" "Logs option injection error"
assert_eq false "$([[ -e "/tmp/injected" ]] && echo true || echo false)" "Does not create injected output file"

# 3. Test execution inside a git repository
TMP_REPO=$(mktemp -d)
(
  cd "$TMP_REPO"
  git init -q -b main
  git config user.email "test@example.com"
  git config user.name "Test Runner"
  echo "hello" > file.txt
  git add file.txt
  git commit -q -m "initial commit"
  echo "world" >> file.txt
  echo "untracked" > new.txt
)

output=$(cd "$TMP_REPO" && bash "$SCOPE_SCRIPT")

assert_match "REPOSITORY ROOT" "$output" "Outputs repository root"
assert_match "CHANGED FILES" "$output" "Outputs changed files section"
assert_match "WORKING TREE & UNTRACKED FILES" "$output" "Outputs untracked files section"
assert_match "DIFF STAT" "$output" "Outputs diff stat section"
assert_match "file.txt" "$output" "Detects modified file"
assert_match "new.txt" "$output" "Detects untracked file"

# 4. Test invalid BASE_REF fails with exit code 1
set +e
bad_output=$(cd "$TMP_REPO" && bash "$SCOPE_SCRIPT" "nonexistent-ref-xyz" 2>&1)
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Rejects invalid BASE_REF with exit code 1"
assert_match "Invalid BASE_REF" "$bad_output" "Logs invalid BASE_REF error message"

rm -rf "$TMP_REPO"

echo ""
echo "test_collect_review_scope.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi

