#!/usr/bin/env bash
#
# test_check_gt.sh - Unit tests for skills/gitea/scripts/check-gt.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
CHECK_GT="${REPO_ROOT}/skills/gitea/scripts/check-gt.sh"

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

echo "=== Running test_check_gt.sh ==="

# 1. Missing gt -> exit 1
set +e
PATH="${TMP_DIR}/empty" /bin/bash "$CHECK_GT" >/dev/null 2>&1
code=$?
set -e
assert_eq 1 "$code" "Returns exit 1 when gt is missing"

# Create stub bin dir
mkdir -p "${TMP_DIR}/bin"

# 2. Unauthenticated gt -> exit 2
cat > "${TMP_DIR}/bin/gt" <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  --version) echo "gt version 2.3.0" ;;
  auth) echo "not logged in" >&2; exit 1 ;;
  doctor) exit 1 ;;
esac
EOF
chmod +x "${TMP_DIR}/bin/gt"

set +e
PATH="${TMP_DIR}/bin:/usr/bin:/bin" bash "$CHECK_GT" >/dev/null 2>&1
code=$?
set -e
assert_eq 2 "$code" "Returns exit 2 when unauthenticated"

# 3. Authenticated gt inside git repo -> exit 0
cat > "${TMP_DIR}/bin/gt" <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  --version) echo "gt version 2.3.0" ;;
  auth) echo "Logged in" ;;
  doctor) exit 0 ;;
esac
EOF
chmod +x "${TMP_DIR}/bin/gt"

set +e
(cd "$REPO_ROOT" && PATH="${TMP_DIR}/bin:/usr/bin:/bin" bash "$CHECK_GT" >/dev/null 2>&1)
code=$?
set -e
assert_eq 0 "$code" "Returns exit 0 when authenticated inside git repo"

# 4. Authenticated gt outside git repo -> exit 3
NON_GIT="${TMP_DIR}/nongit"
mkdir -p "$NON_GIT"
set +e
(cd "$NON_GIT" && PATH="${TMP_DIR}/bin:/usr/bin:/bin" bash "$CHECK_GT" >/dev/null 2>&1)
code=$?
set -e
assert_eq 3 "$code" "Returns exit 3 when outside git repo"

# 5. Multi-line gt --version prints first line instead of 'unknown'
cat > "${TMP_DIR}/bin/gt" <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  --version) printf 'gt version 2.3.0\nextra line 1\nextra line 2\n' ;;
  auth) echo "Logged in" ;;
  doctor) exit 0 ;;
esac
EOF
chmod +x "${TMP_DIR}/bin/gt"
ver_out=$(cd "$REPO_ROOT" && PATH="${TMP_DIR}/bin:/usr/bin:/bin" bash "$CHECK_GT" 2>&1)
assert_eq true "$(echo "$ver_out" | grep -q 'gt version 2.3.0' && echo true || echo false)" "Captures first line of multi-line gt --version"

echo ""
echo "test_check_gt.sh finished: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed."

if [[ $FAILED_TESTS -gt 0 ]]; then
  exit 1
fi
