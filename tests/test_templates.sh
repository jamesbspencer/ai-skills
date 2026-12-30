#!/usr/bin/env bash
#
# test_templates.sh - Unit tests for setup-wizard/template.sh and diagnosing-bugs/scripts/hitl-loop.template.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
WIZARD_TPL="${REPO_ROOT}/skills/setup-wizard/template.sh"
HITL_TPL="${REPO_ROOT}/skills/diagnosing-bugs/scripts/hitl-loop.template.sh"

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

echo "=== Running test_templates.sh ==="

# Extract library functions from setup-wizard/template.sh (everything before run_wizard)
WIZARD_LIB="${TMP_DIR}/wizard_lib.sh"
sed '/^run_wizard()/,$d' "$WIZARD_TPL" > "$WIZARD_LIB"

# 1. write_env / _existing round-trip with single quote and upsert
ENV_TEST="${TMP_DIR}/.env"
set +e
val=$(
  # shellcheck disable=SC1090
  source "$WIZARD_LIB"
  ENV_FILE="$ENV_TEST"
  write_env FIRST_KEY "alpha" >/dev/null
  write_env SECOND_KEY "it's ok" >/dev/null
  write_env FIRST_KEY "beta" >/dev/null
  _existing SECOND_KEY
)
code=$?
set -e
assert_eq 0 "$code" "write_env and _existing succeed"
assert_eq "it's ok" "$val" "_existing decodes single-quoted apostrophe"
assert_eq "beta" "$(source "$WIZARD_LIB"; ENV_FILE="$ENV_TEST"; _existing FIRST_KEY)" "write_env upserts existing key"

# 2. _existing returns 2 for undecodable double-quoted value containing $
printf 'ESCAPED="value$VAR"\n' > "$ENV_TEST"
set +e
(source "$WIZARD_LIB"; ENV_FILE="$ENV_TEST"; _existing ESCAPED >/dev/null)
code=$?
set -e
assert_eq 2 "$code" "_existing returns 2 for undecodable double-quoted value"

# 3. write_env refuses multiline values
set +e
(source "$WIZARD_LIB"; ENV_FILE="$ENV_TEST"; write_env MULTI $'line1\nline2' >/dev/null 2>&1)
code=$?
set -e
assert_eq 1 "$code" "write_env rejects multiline values"

# 3b. write_env leaves ENV_FILE unchanged and removes temp file when grep fails (exit > 1)
if [[ "$(id -u)" -ne 0 ]]; then
  ERR_DIR="${TMP_DIR}/err_env"
  mkdir -p "$ERR_DIR"
  UNREADABLE_ENV="${ERR_DIR}/.env"
  printf 'KEEP_ME=yes\n' > "$UNREADABLE_ENV"
  chmod 000 "$UNREADABLE_ENV"
  set +e
  (source "$WIZARD_LIB"; ENV_FILE="$UNREADABLE_ENV"; write_env NEW_KEY "val" >/dev/null 2>&1)
  code=$?
  set -e
  chmod 600 "$UNREADABLE_ENV"
  assert_eq 1 "$code" "write_env fails when ENV_FILE is unreadable"
  assert_eq "KEEP_ME=yes" "$(cat "$UNREADABLE_ENV")" "write_env preserves ENV_FILE on grep error"
  leftover_tmp=$(find "$ERR_DIR" -maxdepth 1 -name '.env.*' | wc -l | tr -d ' ')
  assert_eq 0 "$leftover_tmp" "write_env removes temp file on grep error"
fi

# 4. hitl-loop.template.sh basic run + capture output
set +e
hitl_out=$(printf '\ny\nboom\n' | bash "$HITL_TPL" 2>/dev/null)
code=$?
set -e
assert_eq 0 "$code" "hitl-loop.template.sh runs to completion"
assert_eq true "$(echo "$hitl_out" | grep -q '^ERRORED=y$' && echo true || echo false)" "hitl-loop captures ERRORED=y"
assert_eq true "$(echo "$hitl_out" | grep -q '^ERROR_MSG=boom$' && echo true || echo false)" "hitl-loop captures ERROR_MSG=boom"

# 5. hitl-loop capture rejects invalid variable name
HITL_LIB="${TMP_DIR}/hitl_lib.sh"
sed '/^# --- edit below/,$d' "$HITL_TPL" > "$HITL_LIB"
set +e
(source "$HITL_LIB"; capture "bad-name" "q?" </dev/null >/dev/null 2>&1)
code=$?
set -e
assert_eq 1 "$code" "hitl-loop capture rejects invalid variable name"

echo ""
echo "test_templates.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi
