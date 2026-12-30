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
  if echo "$content" | grep -qE -- "$pattern"; then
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
  archify
  code-review
  cpr
  git-worktrees
  gitea
  init-repo
  openwebui-knowledge
  plan
  test-driven-dev
  diagnosing-bugs
  codebase-design
  domain-modeling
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
TEMP_FILES=()
CREATED_PYCACHE=""
cleanup_temp_dirs() {
  for f in "${TEMP_FILES[@]+"${TEMP_FILES[@]}"}"; do
    rm -f -- "$f"
  done
  if [[ -n "$CREATED_PYCACHE" && -d "$CREATED_PYCACHE" ]]; then
    rmdir -- "$CREATED_PYCACHE" 2>/dev/null || true
  fi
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

# 12. Test default installation installs all skills except opt-in archify
TMP_ALL=$(mktemp -d)
TEMP_DIRS+=("$TMP_ALL")
output=$("$INSTALL_SCRIPT" --target "$TMP_ALL")
for skill in "${EXPECTED_SKILLS[@]}"; do
  if [[ "$skill" == "archify" ]]; then
    assert_eq false "$([[ -L "${TMP_ALL}/${skill}" ]] && echo true || echo false)" "Default install skips opt-in archify"
  else
    assert_eq true "$([[ -L "${TMP_ALL}/${skill}" ]] && echo true || echo false)" "Default install links ${skill}"
  fi
done
for ref in shortcut-debt.md architecture-deepening.md HTML-REPORT.md security-audit.md; do
  assert_eq true "$([[ -f "${TMP_ALL}/repo-audit/references/${ref}" ]] && echo true || echo false)" "repo-audit reference accessible: ${ref}"
done
for ref in grilling.md triage.md; do
  assert_eq true "$([[ -f "${TMP_ALL}/plan/references/${ref}" ]] && echo true || echo false)" "plan reference accessible: ${ref}"
done
for ref in refactoring-instructions.md token-efficiency.md; do
  assert_eq true "$([[ -f "${TMP_ALL}/writing-for-agents/references/${ref}" ]] && echo true || echo false)" "writing-for-agents reference accessible: ${ref}"
done

# 12b. Test --copy preserves repo-audit, plan, and writing-for-agents references
TMP_COPY_RA=$(mktemp -d)
TEMP_DIRS+=("$TMP_COPY_RA")
"$INSTALL_SCRIPT" --target "$TMP_COPY_RA" --copy repo-audit plan writing-for-agents >/dev/null
for ref in shortcut-debt.md architecture-deepening.md HTML-REPORT.md security-audit.md; do
  assert_eq true "$([[ -f "${TMP_COPY_RA}/repo-audit/references/${ref}" ]] && echo true || echo false)" "--copy includes repo-audit reference: ${ref}"
done
for ref in grilling.md triage.md; do
  assert_eq true "$([[ -f "${TMP_COPY_RA}/plan/references/${ref}" ]] && echo true || echo false)" "--copy includes plan reference: ${ref}"
done
for ref in refactoring-instructions.md token-efficiency.md; do
  assert_eq true "$([[ -f "${TMP_COPY_RA}/writing-for-agents/references/${ref}" ]] && echo true || echo false)" "--copy includes writing-for-agents reference: ${ref}"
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

# 14. Test broken symlink replacement without --force (symlink, copy, and loop)
TMP_BROKEN=$(mktemp -d)
TEMP_DIRS+=("$TMP_BROKEN")
ln -s "/nonexistent/path/to/code-review" "${TMP_BROKEN}/code-review"
output=$("$INSTALL_SCRIPT" --target "$TMP_BROKEN" --dry-run code-review | sed -E "s/${ESC}\[[0-9;]*m//g")
assert_match "\[DRY-RUN\] Would replace broken symlink" "$output" "--dry-run reports broken symlink replacement"
assert_eq "/nonexistent/path/to/code-review" "$(readlink "${TMP_BROKEN}/code-review")" "--dry-run leaves broken symlink intact"
output=$("$INSTALL_SCRIPT" --target "$TMP_BROKEN" code-review | sed -E "s/${ESC}\[[0-9;]*m//g")
assert_match "Replacing broken symlink" "$output" "Replaces broken symlink without --force"
assert_eq "${REPO_ROOT}/skills/code-review" "$(readlink "${TMP_BROKEN}/code-review")" "Broken symlink now points to repo skill"
assert_eq false "$(echo "$output" | grep -q "Broken Links Pruned:" && echo true || echo false)" "Omits Broken Links Pruned when none pruned"

# 14b. Test --copy replaces a broken symlink without --force
ln -sf "/nonexistent/path/to/cpr" "${TMP_BROKEN}/cpr"
"$INSTALL_SCRIPT" --target "$TMP_BROKEN" --copy cpr >/dev/null
assert_eq false "$([[ -L "${TMP_BROKEN}/cpr" ]] && echo true || echo false)" "--copy replaces broken symlink with directory"
assert_eq true "$([[ -f "${TMP_BROKEN}/cpr/SKILL.md" ]] && echo true || echo false)" "--copy populates SKILL.md after replacing broken symlink"

# 14c. Test self-referencing symlink loop (ELOOP)
ln -s "${TMP_BROKEN}/plan" "${TMP_BROKEN}/plan"
"$INSTALL_SCRIPT" --target "$TMP_BROKEN" plan >/dev/null
assert_eq "${REPO_ROOT}/skills/plan" "$(readlink "${TMP_BROKEN}/plan")" "Replaces self-referencing symlink loop"

# 15. Test dangling symlink pruning scoped to this repository's skills/
TMP_PRUNE=$(mktemp -d)
TEMP_DIRS+=("$TMP_PRUNE")
ln -s "${REPO_ROOT}/skills/removed-skill" "${TMP_PRUNE}/removed-skill"
ln -s "${REPO_ROOT}/skills/../../other-repo/missing-skill" "${TMP_PRUNE}/traversal-skill"
ln -s "${REPO_ROOT}/skills-other/foo" "${TMP_PRUNE}/prefix-collision-skill"
ln -s "/other/repo/skills/unrelated-skill" "${TMP_PRUNE}/unrelated-skill"
output=$("$INSTALL_SCRIPT" --target "$TMP_PRUNE" --dry-run code-review | sed -E "s/${ESC}\[[0-9;]*m//g")
assert_match "Would remove broken symlink: removed-skill" "$output" "--dry-run reports dangling repo symlink removal"
assert_match "Would Prune:[[:space:]]+1" "$output" "--dry-run reports Would Prune count"
assert_eq true "$([[ -L "${TMP_PRUNE}/removed-skill" ]] && echo true || echo false)" "--dry-run leaves dangling repo symlink intact"
output=$("$INSTALL_SCRIPT" --target "$TMP_PRUNE" code-review | sed -E "s/${ESC}\[[0-9;]*m//g")
assert_match "Removed broken symlink" "$output" "Prunes dangling repo symlink"
assert_match "Broken Links Pruned:[[:space:]]+1" "$output" "Summary reports Broken Links Pruned count"
assert_eq false "$([[ -L "${TMP_PRUNE}/removed-skill" ]] && echo true || echo false)" "Dangling repo symlink is removed"
assert_eq true "$([[ -L "${TMP_PRUNE}/traversal-skill" ]] && echo true || echo false)" "Traversal dangling symlink escaping skills/ is preserved"
assert_eq true "$([[ -L "${TMP_PRUNE}/prefix-collision-skill" ]] && echo true || echo false)" "Prefix-collision dangling symlink is preserved"
assert_eq true "$([[ -L "${TMP_PRUNE}/unrelated-skill" ]] && echo true || echo false)" "Unrelated broken symlink is preserved"

# 16. Test non-existent target with --dry-run and target dir containing spaces
TMP_MISSING="${TMP_PRUNE}/does-not-exist"
output=$("$INSTALL_SCRIPT" --target "$TMP_MISSING" --dry-run code-review)
assert_eq false "$([[ -e "$TMP_MISSING" ]] && echo true || echo false)" "--dry-run does not create non-existent target dir"

TMP_SPACE=$(mktemp -d)
TEMP_DIRS+=("$TMP_SPACE")
SPACE_TARGET="${TMP_SPACE}/dir with spaces"
mkdir -p "$SPACE_TARGET"
ln -s "${REPO_ROOT}/skills/removed-skill" "${SPACE_TARGET}/removed-skill"
"$INSTALL_SCRIPT" --target "$SPACE_TARGET" code-review >/dev/null
assert_eq false "$([[ -L "${SPACE_TARGET}/removed-skill" ]] && echo true || echo false)" "Prunes dangling repo symlink in path with spaces"
assert_eq "${REPO_ROOT}/skills/code-review" "$(readlink "${SPACE_TARGET}/code-review")" "Installs symlink in path with spaces"

# 17. Test --force --dry-run on existing symlink uses dry-run wording
output=$("$INSTALL_SCRIPT" --target "$TMP_TARGET" --force --dry-run code-review | sed -E "s/${ESC}\[[0-9;]*m//g")
assert_match "\[DRY-RUN\] Would replace existing symlink" "$output" "--force --dry-run reports planned symlink replacement"

# 18. Test --copy strips __pycache__ and .pyc files
TMP_COPY_PY=$(mktemp -d)
TEMP_DIRS+=("$TMP_COPY_PY")
PYCACHE_DIR="${REPO_ROOT}/skills/openwebui-knowledge/scripts/__pycache__"
if [[ ! -d "$PYCACHE_DIR" ]]; then
  mkdir -p "$PYCACHE_DIR"
  CREATED_PYCACHE="$PYCACHE_DIR"
fi
STALE_PYC="${PYCACHE_DIR}/stale.pyc"
LOOSE_PYC="${REPO_ROOT}/skills/openwebui-knowledge/scripts/loose.pyc"
TEMP_FILES+=("$STALE_PYC" "$LOOSE_PYC")
touch "$STALE_PYC" "$LOOSE_PYC"
"$INSTALL_SCRIPT" --target "$TMP_COPY_PY" --copy openwebui-knowledge >/dev/null
rm -f -- "$STALE_PYC" "$LOOSE_PYC"
if [[ -n "$CREATED_PYCACHE" ]]; then
  rmdir -- "$CREATED_PYCACHE" 2>/dev/null || true
  CREATED_PYCACHE=""
fi
assert_eq false "$([[ -e "${TMP_COPY_PY}/openwebui-knowledge/scripts/__pycache__" ]] && echo true || echo false)" "--copy strips __pycache__ directories"
assert_eq false "$([[ -e "${TMP_COPY_PY}/openwebui-knowledge/scripts/loose.pyc" ]] && echo true || echo false)" "--copy strips standalone .pyc files"

# 19. Test --workspace with non-existent path containing slash creates target dir
TMP_NEW_WS="${TMP_PRUNE}/new-ws-project"
"$INSTALL_SCRIPT" --workspace "$TMP_NEW_WS" code-review >/dev/null
assert_eq true "$([[ -L "${TMP_NEW_WS}/.agents/skills/code-review" ]] && echo true || echo false)" "--workspace creates non-existent path containing slash"

# --with-archify help flag, dry-run clone, and missing-runtime hint
help_out=$("$INSTALL_SCRIPT" --help)
assert_match "--with-archify" "$help_out" "--help documents --with-archify"
assert_match "ARCHIFY_INSTALL_DIR" "$help_out" "--help documents ARCHIFY_INSTALL_DIR"

TMP_ARCH_TARGET=$(mktemp -d)
TEMP_DIRS+=("$TMP_ARCH_TARGET")
TMP_ARCH_HOME=$(mktemp -d)
TEMP_DIRS+=("$TMP_ARCH_HOME")
FAKE_NODE_DIR=$(mktemp -d)
TEMP_DIRS+=("$FAKE_NODE_DIR")
printf '#!/bin/sh\necho v20.11.0\n' > "${FAKE_NODE_DIR}/node"
chmod +x "${FAKE_NODE_DIR}/node"

out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
assert_match "Would clone https://github.com/tt-a1i/archify" "$out" "--with-archify --dry-run reports planned clone"
assert_eq false "$([[ -e "${TMP_ARCH_HOME}/archify" ]] && echo true || echo false)" "--with-archify --dry-run does not create clone dir"

out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run 2>&1)
assert_match "Would symlink: .*/archify" "$out" "--with-archify includes archify when no skills are specified"

# --with-archify with another explicit skill still includes archify
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run code-review 2>&1)
assert_match "Would symlink: .*/archify" "$out" "--with-archify appends archify even when other skills are specified"

# Explicit archify install (without --with-archify) links skill and prints targeted hint
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" archify 2>&1)
assert_eq true "$([[ -L "${TMP_ARCH_TARGET}/archify" ]] && echo true || echo false)" "Explicit archify install links archify"
assert_match "External runtime not ready" "$out" "Prints hint when archify runtime is missing"
assert_match "--with-archify archify" "$out" "Hint recommends targeted --with-archify archify"

# Node < 18 fails --with-archify
OLD_NODE_DIR=$(mktemp -d)
TEMP_DIRS+=("$OLD_NODE_DIR")
printf '#!/bin/sh\necho v16.20.2\n' > "${OLD_NODE_DIR}/node"
chmod +x "${OLD_NODE_DIR}/node"
set +e
out=$(HOME="$TMP_ARCH_HOME" PATH="${OLD_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/archify-oldnode" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "--with-archify exits 1 on node < 18"
assert_match "Node\.js >= 18 is required" "$out" "--with-archify reports node version requirement"

# Existing invalid dir & broken symlink & hyphen-prefixed ARCHIFY_INSTALL_DIR
mkdir -p "${TMP_ARCH_HOME}/invalid-archify"
set +e
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/invalid-archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "--with-archify exits 1 on existing invalid ARCHIFY_INSTALL_DIR"
assert_match "already exists but does not contain a valid Archify CLI" "$out" "Logs invalid ARCHIFY_INSTALL_DIR error"

ln -s "/nonexistent/archify" "${TMP_ARCH_HOME}/broken-archify"
set +e
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="${TMP_ARCH_HOME}/broken-archify" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "--with-archify exits 1 on broken symlink ARCHIFY_INSTALL_DIR"
assert_match "broken symlink" "$out" "Logs broken symlink ARCHIFY_INSTALL_DIR error"

set +e
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="--template=/tmp/evil" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "--with-archify rejects hyphen-prefixed ARCHIFY_INSTALL_DIR"
assert_match "Invalid ARCHIFY_INSTALL_DIR" "$out" "Logs invalid ARCHIFY_INSTALL_DIR option-injection guard"

# Custom ARCHIFY_INSTALL_DIR is checked idempotently without ARCHIFY_HOME
MOCK_ARCH_OK="${TMP_ARCH_HOME}/mock_archify"
mkdir -p "${MOCK_ARCH_OK}/bin"
touch "${MOCK_ARCH_OK}/bin/archify.mjs" "${MOCK_ARCH_OK}/SKILL.md"
out=$(HOME="$TMP_ARCH_HOME" PATH="${FAKE_NODE_DIR}:/usr/bin:/bin" ARCHIFY_INSTALL_DIR="$MOCK_ARCH_OK" \
  "$INSTALL_SCRIPT" --target "$TMP_ARCH_TARGET" --with-archify --dry-run archify 2>&1)
assert_match "Already installed and ready" "$out" "--with-archify detects ready runtime via ARCHIFY_INSTALL_DIR"

# Unset HOME works with --help
set +e
out=$(env -u HOME "$INSTALL_SCRIPT" --help 2>&1)
rc=$?
set -e
assert_eq 0 "$rc" "--help succeeds with unset HOME"

echo ""
echo "test_install.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi

