#!/usr/bin/env bash
#
# test_check_pii.sh - Unit & integration tests for skills/cpr/scripts/check-pii.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
SCANNER="${REPO_ROOT}/skills/cpr/scripts/check-pii.sh"

FAILED_TESTS=0
TOTAL_TESTS=0
TMP_DIRS=()

cleanup() {
  for d in "${TMP_DIRS[@]:-}"; do
    [[ -n "$d" && -d "$d" ]] && rm -rf "$d"
  done
}
trap cleanup EXIT

make_repo() {
  local d
  d="$(mktemp -d)"
  TMP_DIRS+=("$d")
  git -C "$d" init -q
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test User"
  printf '%s' "$d"
}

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
    echo "  ❌ FAIL: $msg (Output did not match '$pattern')"
    ((++FAILED_TESTS))
  fi
}

assert_not_match() {
  local pattern="$1"
  local content="$2"
  local msg="$3"
  ((++TOTAL_TESTS))
  if printf '%s\n' "$content" | grep -qE "$pattern"; then
    echo "  ❌ FAIL: $msg (Output unexpectedly matched '$pattern')"
    ((++FAILED_TESTS))
  else
    echo "  ✅ PASS: $msg"
  fi
}

echo "=== Running test_check_pii.sh ==="

# 1. Fails outside git repo
NON_GIT="$(mktemp -d)"
TMP_DIRS+=("$NON_GIT")
set +e
(cd "$NON_GIT" && bash "$SCANNER" >/dev/null 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Fails with exit 1 outside git repo"

# 2. Clean repo passes
R1="$(make_repo)"
echo "# clean" > "${R1}/README.md"
git -C "$R1" add README.md
git -C "$R1" commit -qm "init"
set +e
out=$(cd "$R1" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 0 "$code" "Clean repo passes scan"

# 3. Detects staged secret in unborn repo (no HEAD) and redacts value
R2="$(make_repo)"
FAKE_TOKEN="sk-proj-""1234567890abcdefghijklmnop"
echo "OPENAI_KEY=${FAKE_TOKEN}" > "${R2}/config.txt"
git -C "$R2" add config.txt
set +e
out=$(cd "$R2" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Detects staged token in unborn repo"
assert_match "REDACTED" "$out" "Redacts detected token in output"
assert_not_match "abcdefghijklmnop" "$out" "Does not echo raw secret token"

# 4. .env.example allowed, .env.example.key flagged
R3="$(make_repo)"
echo "KEY=your_secret_here" > "${R3}/.env.example"
echo "KEY=secret" > "${R3}/.env.example.key"
set +e
out=$(cd "$R3" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Flags .env.example.key instead of bypassing"
assert_match "\.env\.example\.key" "$out" "Reports .env.example.key"

# 5. Detects secret inside untracked file
R4="$(make_repo)"
echo "clean" > "${R4}/README.md"
git -C "$R4" add README.md
git -C "$R4" commit -qm "init"
FAKE_GHP="ghp_""12345678901234567890123456"
echo "token = \"${FAKE_GHP}\"" > "${R4}/notes.md"
set +e
out=$(cd "$R4" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Detects token inside untracked file"
assert_match "REDACTED" "$out" "Redacts token from untracked file"

# 6. Allows RFC-1918 and flags public IPv4
R5="$(make_repo)"
echo "clean" > "${R5}/ips.txt"
git -C "$R5" add ips.txt
git -C "$R5" commit -qm "init"
echo "internal=192.168.1.10" >> "${R5}/ips.txt"
set +e
out=$(cd "$R5" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 0 "$code" "Allows RFC-1918 IPv4 address"

echo "public=8.8.8.8" >> "${R5}/ips.txt"
set +e
out=$(cd "$R5" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Flags public IPv4 address"

# 7. Flags public IPv4 in untracked file
R6="$(make_repo)"
echo "clean" > "${R6}/README.md"
git -C "$R6" add README.md
git -C "$R6" commit -qm "init"
PUB_IP_1="1.1.""1.1"
echo "server=${PUB_IP_1}" > "${R6}/untracked.txt"
set +e
out=$(cd "$R6" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Flags public IPv4 inside untracked file"
assert_match "untracked\.txt.*${PUB_IP_1}" "$out" "Reports untracked file public IPv4"

# 8. Scans added lines that start with '+' (e.g. '++token')
R7="$(make_repo)"
echo "clean" > "${R7}/diff.txt"
git -C "$R7" add diff.txt
git -C "$R7" commit -qm "init"
PUB_IP_2="8.8.""4.4"
echo "++${PUB_IP_2}" >> "${R7}/diff.txt"
set +e
out=$(cd "$R7" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Scans added line starting with '+'"
assert_match "8\.8\.4\.4" "$out" "Reports public IPv4 on added line starting with '+'"

# 9. Scans added lines that start with '++ ' (unified diff '+++ ')
R8="$(make_repo)"
echo "clean" > "${R8}/diff2.txt"
git -C "$R8" add diff2.txt
git -C "$R8" commit -qm "init"
PUB_IP_3="9.9.""9.9"
echo "++ ${PUB_IP_3}" >> "${R8}/diff2.txt"
set +e
out=$(cd "$R8" && bash "$SCANNER" 2>&1)
code=$?
set -e
assert_eq 1 "$code" "Scans added line starting with '++ '"
assert_match "9\.9\.9\.9" "$out" "Reports public IPv4 on added line starting with '++ '"

echo ""
echo "test_check_pii.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi
