#!/usr/bin/env bash
#
# test_install.sh - Unit & integration test suite for install.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
INSTALL_SCRIPT="${REPO_ROOT}/install.sh"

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

echo "=== Running test_install.sh ==="

# 1. Test --help
output=$("$INSTALL_SCRIPT" --help)
assert_match "AI Skills Installer" "$output" "--help displays usage banner"

# 2. Test --list (portable ESC stripping for both GNU and BSD sed)
ESC=$(printf '\033')
output=$("$INSTALL_SCRIPT" --list | sed -E "s/${ESC}\[[0-9;]*m//g")
EXPECTED_SKILLS=(
  code-review
  cpr
  gitea
  openwebui-knowledge
  plan
  test-driven-dev
  diagnosing-bugs
  codebase-design
  domain-modeling
  grilling
  research
  prototype
  setup-wizard
  handoff
  writing-for-agents
  minimal-mode
  repo-audit
)
for skill in "${EXPECTED_SKILLS[@]}"; do
  assert_match "(^|[[:space:]])${skill}([[:space:]]|$)" "$output" "--list lists ${skill}"
done
ACTUAL_SKILL_COUNT=$(find "${REPO_ROOT}/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
assert_eq "$ACTUAL_SKILL_COUNT" "${#EXPECTED_SKILLS[@]}" "EXPECTED_SKILLS count matches skills/ directory count"

TEMP_DIRS=()
cleanup_temp_dirs() {
  for d in "${TEMP_DIRS[@]+"${TEMP_DIRS[@]}"}"; do
    rm -rf -- "$d"
  done
}
trap cleanup_temp_dirs EXIT

TMP_NEG=$(mktemp -d)
TEMP_DIRS+=("$TMP_NEG")

# 3. Test Path Traversal Protection
set +e
output=$("$INSTALL_SCRIPT" --target "$TMP_NEG" "../traversal" 2>&1)
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Rejects path traversal in skill name with exit code 1"
assert_match "Invalid skill name" "$output" "Logs invalid skill name error message"

# 4. Test Symlink Installation into Temp Target
TMP_TARGET=$(mktemp -d)
TEMP_DIRS+=("$TMP_TARGET")

output=$("$INSTALL_SCRIPT" --target "$TMP_TARGET" code-review)
assert_eq true "$([[ -L "${TMP_TARGET}/code-review" ]] && echo true || echo false)" "Creates symlink at destination"
assert_match "Successfully symlinked" "$output" "Reports successful symlink"

# 5. Test Idempotency (Up-to-date detection)
output=$("$INSTALL_SCRIPT" --target "$TMP_TARGET" code-review)
assert_match "Already linked to repository" "$output" "Detects existing symlink and skips"

# 6. Test --workspace with specific skill
TMP_WS=$(mktemp -d)
TEMP_DIRS+=("$TMP_WS")
(
  cd "$TMP_WS"
  "$INSTALL_SCRIPT" --workspace code-review >/dev/null
)
assert_eq true "$([[ -L "${TMP_WS}/.agents/skills/code-review" ]] && echo true || echo false)" "Installs code-review in workspace"
assert_eq false "$([[ -e "${TMP_WS}/.agents/skills/cpr" ]] && echo true || echo false)" "Does not install unrequested skills in workspace"

# 7. Test --copy with --force replaces symlink with copy
output=$("$INSTALL_SCRIPT" --target "$TMP_TARGET" --copy --force code-review)
assert_eq false "$([[ -L "${TMP_TARGET}/code-review" ]] && echo true || echo false)" "Destination is no longer a symlink"
assert_eq true "$([[ -d "${TMP_TARGET}/code-review" ]] && echo true || echo false)" "Destination is a regular directory"
assert_match "Replacing existing symlink with copy" "$output" "Reports replacement of symlink with copy"

# 8. Test --force backup on existing directory
output=$("$INSTALL_SCRIPT" --target "$TMP_TARGET" --symlink --force code-review)
assert_match "Existing directory detected. Backing up" "$output" "Creates backup of existing directory"
assert_eq true "$([[ -L "${TMP_TARGET}/code-review" ]] && echo true || echo false)" "Replaced directory with symlink"

# 9. Test --dry-run does not modify filesystem
TMP_DRY=$(mktemp -d)
TEMP_DIRS+=("$TMP_DRY")
output=$("$INSTALL_SCRIPT" --target "$TMP_DRY" --dry-run code-review)
assert_eq false "$([[ -e "${TMP_DRY}/code-review" ]] && echo true || echo false)" "--dry-run does not modify filesystem"

# 10. Test --target=DIR syntax
TMP_EQ=$(mktemp -d)
TEMP_DIRS+=("$TMP_EQ")
output=$("$INSTALL_SCRIPT" "--target=${TMP_EQ}" code-review)
assert_eq true "$([[ -L "${TMP_EQ}/code-review" ]] && echo true || echo false)" "--target=DIR creates symlink"

# 11. Test non-existent skill fails with exit code 1
set +e
output=$("$INSTALL_SCRIPT" --target "$TMP_NEG" "non-existent-skill-123" 2>&1)
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Fails with exit code 1 on non-existent skill"
assert_match "not found in" "$output" "Logs error on non-existent skill"

# 12. Test default installation installs all skills
TMP_ALL=$(mktemp -d)
TEMP_DIRS+=("$TMP_ALL")
output=$("$INSTALL_SCRIPT" --target "$TMP_ALL")
for skill in "${EXPECTED_SKILLS[@]}"; do
  assert_eq true "$([[ -L "${TMP_ALL}/${skill}" ]] && echo true || echo false)" "Default install links ${skill}"
done
for ref in shortcut-debt.md architecture-deepening.md HTML-REPORT.md; do
  assert_eq true "$([[ -f "${TMP_ALL}/repo-audit/references/${ref}" ]] && echo true || echo false)" "repo-audit reference accessible: ${ref}"
done

# 12b. Test --copy preserves repo-audit references
TMP_COPY_RA=$(mktemp -d)
TEMP_DIRS+=("$TMP_COPY_RA")
"$INSTALL_SCRIPT" --target "$TMP_COPY_RA" --copy repo-audit >/dev/null
for ref in shortcut-debt.md architecture-deepening.md HTML-REPORT.md; do
  assert_eq true "$([[ -f "${TMP_COPY_RA}/repo-audit/references/${ref}" ]] && echo true || echo false)" "--copy includes repo-audit reference: ${ref}"
done

# 13. Test empty --target= and --workspace= rejection
set +e
"$INSTALL_SCRIPT" --target= code-review >/dev/null 2>&1
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Rejects empty --target="

set +e
"$INSTALL_SCRIPT" --workspace= code-review >/dev/null 2>&1
exit_code=$?
set -e
assert_eq 1 "$exit_code" "Rejects empty --workspace="

echo ""
echo "test_install.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi

