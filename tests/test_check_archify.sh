#!/usr/bin/env bash
#
# test_check_archify.sh - Unit tests for skills/archify/scripts/check-archify.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
CHECK_SCRIPT="${REPO_ROOT}/skills/archify/scripts/check-archify.sh"

FAILED_TESTS=0
TOTAL_TESTS=0
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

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
  if printf '%s\n' "$content" | grep -qE "$pattern"; then
    echo "  ✅ PASS: $msg"
  else
    echo "  ❌ FAIL: $msg (Output did not match pattern '$pattern')"
    ((++FAILED_TESTS))
  fi
}

echo "=== Running test_check_archify.sh ==="

# Helper stub directory for node
NO_NODE_BIN="${TMP_DIR}/empty_bin"
mkdir -p "$NO_NODE_BIN"
SYS_PATH="/usr/bin:/bin"

# 1. Missing node -> exit 1
BASH_BIN="$(command -v bash)"
set +e
out=$(PATH="$NO_NODE_BIN" "$BASH_BIN" "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "Missing node exits with code 1"
assert_match "Node.js >= 18 is required" "$out" "Missing node prints diagnostic"

# 2. Old node (v16.20.0) -> exit 1
OLD_NODE_BIN="${TMP_DIR}/old_node"
mkdir -p "$OLD_NODE_BIN"
printf '#!/bin/sh\necho v16.20.0\n' > "${OLD_NODE_BIN}/node"
chmod +x "${OLD_NODE_BIN}/node"
set +e
out=$(PATH="${OLD_NODE_BIN}:${SYS_PATH}" bash "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "Node v16 exits with code 1"
assert_match "found node 'v16.20.0'" "$out" "Node v16 reports detected version"

# 3. Leading-zero node version (v08.15.0) -> exit 1 (no bash octal error)
OCTAL_NODE_BIN="${TMP_DIR}/octal_node"
mkdir -p "$OCTAL_NODE_BIN"
printf '#!/bin/sh\necho v08.15.0\n' > "${OCTAL_NODE_BIN}/node"
chmod +x "${OCTAL_NODE_BIN}/node"
set +e
out=$(PATH="${OCTAL_NODE_BIN}:${SYS_PATH}" bash "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 1 "$rc" "Leading-zero v08.15.0 exits cleanly with code 1"
assert_match "found node 'v08.15.0'" "$out" "Leading-zero version handled without octal error"

# 4. Good node (v20.11.0 with CRLF) + no archify -> exit 2
GOOD_NODE_BIN="${TMP_DIR}/good_node"
mkdir -p "$GOOD_NODE_BIN"
printf '#!/bin/sh\nprintf "v20.11.0\\r\\n"\n' > "${GOOD_NODE_BIN}/node"
chmod +x "${GOOD_NODE_BIN}/node"
EMPTY_HOME="${TMP_DIR}/empty_home"
mkdir -p "$EMPTY_HOME"

set +e
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${SYS_PATH}" ARCHIFY_BIN="" ARCHIFY_HOME="" bash "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 2 "$rc" "Missing archify exits with code 2"
assert_match "External Archify CLI" "$out" "Missing archify prints install instructions"

# 5. Unset HOME with valid ARCHIFY_HOME -> exit 0
MOCK_ARCHIFY="${TMP_DIR}/mock_archify"
mkdir -p "${MOCK_ARCHIFY}/bin"
touch "${MOCK_ARCHIFY}/bin/archify.mjs" "${MOCK_ARCHIFY}/SKILL.md"
set +e
out=$(env -u HOME PATH="${GOOD_NODE_BIN}:${SYS_PATH}" ARCHIFY_HOME="$MOCK_ARCHIFY" bash "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 0 "$rc" "Unset HOME with valid ARCHIFY_HOME succeeds"
assert_match "^NODE_VERSION=v20\\.11\\.0$" "$out" "Strips trailing CR from NODE_VERSION"
assert_match "^ARCHIFY_ROOT=${MOCK_ARCHIFY}$" "$out" "Emits resolved ARCHIFY_ROOT"
assert_match "^ARCHIFY_UPDATE_CHECK_DISABLED=1$" "$out" "Emits update check reminder"
assert_match "^ARCHIFY_UPDATE_NOTICE_DISABLED=1$" "$out" "Emits update notice reminder"

# 6. Invalid explicit ARCHIFY_BIN -> exit 2 (no silent fallthrough)
set +e
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${SYS_PATH}" ARCHIFY_BIN="${TMP_DIR}/does-not-exist.mjs" ARCHIFY_HOME="$MOCK_ARCHIFY" bash "$CHECK_SCRIPT" 2>&1)
rc=$?
set -e
assert_eq 2 "$rc" "Invalid explicit ARCHIFY_BIN fails fast with exit 2"
assert_match "not a readable file" "$out" "Invalid ARCHIFY_BIN prints specific error"

# 7. ARCHIFY_HOME pointing to outer repo (nested archify/bin/archify.mjs)
NESTED_REPO="${TMP_DIR}/nested_repo"
mkdir -p "${NESTED_REPO}/archify/bin"
touch "${NESTED_REPO}/archify/bin/archify.mjs" "${NESTED_REPO}/archify/SKILL.md"
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${SYS_PATH}" ARCHIFY_HOME="$NESTED_REPO" bash "$CHECK_SCRIPT")
assert_match "^ARCHIFY_ROOT=${NESTED_REPO}/archify$" "$out" "Resolves nested ARCHIFY_HOME/archify/bin/archify.mjs"

# 8. Symlink on PATH pointing to real archify.mjs resolves ARCHIFY_ROOT
SYMLINK_BIN="${TMP_DIR}/symlink_bin"
mkdir -p "$SYMLINK_BIN"
ln -s "${MOCK_ARCHIFY}/bin/archify.mjs" "${SYMLINK_BIN}/archify"
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${SYMLINK_BIN}:${SYS_PATH}" ARCHIFY_HOME="" bash "$CHECK_SCRIPT")
assert_match "^ARCHIFY_BIN=${MOCK_ARCHIFY}/bin/archify\\.mjs$" "$out" "Dereferences symlink on PATH"
assert_match "^ARCHIFY_ROOT=${MOCK_ARCHIFY}$" "$out" "Derives ARCHIFY_ROOT from dereferenced symlink"

# 9. Chromium detection
CHROME_BIN="${TMP_DIR}/chrome_bin"
mkdir -p "$CHROME_BIN"
printf '#!/bin/sh\nexit 0\n' > "${CHROME_BIN}/chromium"
chmod +x "${CHROME_BIN}/chromium"
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${CHROME_BIN}:${SYS_PATH}" ARCHIFY_HOME="$MOCK_ARCHIFY" bash "$CHECK_SCRIPT")
assert_match "^CHROMIUM_AVAILABLE=yes$" "$out" "Detects chromium on PATH"

# 10. Precedence: ARCHIFY_BIN overrides ARCHIFY_HOME
ALT_ARCHIFY="${TMP_DIR}/alt_archify"
mkdir -p "${ALT_ARCHIFY}/bin"
touch "${ALT_ARCHIFY}/bin/archify.mjs" "${ALT_ARCHIFY}/SKILL.md"
out=$(HOME="$EMPTY_HOME" PATH="${GOOD_NODE_BIN}:${SYS_PATH}" ARCHIFY_BIN="${ALT_ARCHIFY}/bin/archify.mjs" ARCHIFY_HOME="$MOCK_ARCHIFY" bash "$CHECK_SCRIPT")
assert_match "^ARCHIFY_ROOT=${ALT_ARCHIFY}$" "$out" "ARCHIFY_BIN takes precedence over ARCHIFY_HOME"

echo ""
echo "test_check_archify.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi
