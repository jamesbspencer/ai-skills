#!/usr/bin/env bash
#
# test_init_repo.sh - Unit & integration tests for skills/init-repo/scripts/init-repo.sh
#

set -euo pipefail

REPO_ROOT="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
INIT_SCRIPT="${REPO_ROOT}/skills/init-repo/scripts/init-repo.sh"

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
        echo "  ❌ FAIL: $msg (Expected '${expected}', got '${actual}')"
        ((++FAILED_TESTS))
    fi
}

assert_true() {
    local msg="$1"
    shift
    ((++TOTAL_TESTS))
    if "$@"; then
        echo "  ✅ PASS: $msg"
    else
        echo "  ❌ FAIL: $msg"
        ((++FAILED_TESTS))
    fi
}

assert_match() {
    local pattern="$1"
    local content="$2"
    local msg="$3"
    ((++TOTAL_TESTS))
    if grep -qE -- "$pattern" <<< "$content"; then
        echo "  ✅ PASS: $msg"
    else
        echo "  ❌ FAIL: $msg (Output did not match '${pattern}')"
        ((++FAILED_TESTS))
    fi
}

TEMP_DIRS=()
cleanup() {
    for d in "${TEMP_DIRS[@]+"${TEMP_DIRS[@]}"}"; do
        rm -rf -- "$d"
    done
}
trap cleanup EXIT

make_temp_dir() {
    local d
    d="$(mktemp -d)"
    TEMP_DIRS+=("$d")
    printf '%s\n' "$d"
}

echo "=== Running test_init_repo.sh ==="

# 1. Executable bit and --help
assert_true "init-repo.sh is executable" test -x "$INIT_SCRIPT"

set +e
help_out="$("$INIT_SCRIPT" --help 2>&1)"
help_rc=$?
set -e
assert_eq 0 "$help_rc" "--help exits 0"
assert_match "Usage: init-repo.sh" "$help_out" "--help prints usage banner"

# 2. Reject unknown flags without mutating target
TMP_FLAG="$(make_temp_dir)"
set +e
(cd -- "$TMP_FLAG" && "$INIT_SCRIPT" --bogus >/dev/null 2>&1)
flag_rc=$?
set -e
assert_eq 1 "$flag_rc" "Unknown option exits 1"
assert_true "Unknown option creates no AGENTS.md" test ! -e "${TMP_FLAG}/AGENTS.md"

# 3. Fresh target directory initialization
TMP_PARENT="$(make_temp_dir)"
TARGET="${TMP_PARENT}/my-new-repo"
set +e
"$INIT_SCRIPT" "$TARGET" >/dev/null 2>&1
init_rc=$?
set -e
assert_eq 0 "$init_rc" "Initializes new target directory cleanly"
assert_true "Creates .git directory" test -d "${TARGET}/.git"
assert_true "Creates .gitignore" test -f "${TARGET}/.gitignore"
assert_true "Creates AGENTS.md" test -f "${TARGET}/AGENTS.md"
assert_true "Creates CLAUDE.md" test -f "${TARGET}/CLAUDE.md"
assert_true "Creates README.md" test -f "${TARGET}/README.md"

# 4. Content quality & no dangling ai-skills-specific references
assert_true "CLAUDE.md matches AGENTS.md" cmp -s "${TARGET}/AGENTS.md" "${TARGET}/CLAUDE.md"
assert_true "AGENTS.md contains guidance header" grep -q "Repository guidance for AI coding agents" "${TARGET}/AGENTS.md"
assert_true "AGENTS.md uses target repo name" grep -q "my-new-repo" "${TARGET}/AGENTS.md"
assert_true "README.md uses target repo name" grep -q "^# my-new-repo$" "${TARGET}/README.md"
assert_true ".gitignore excludes .env" grep -qx "\.env" "${TARGET}/.gitignore"
assert_true "AGENTS.md has no dangling check-pii.sh reference" bash -c '! grep -q "check-pii.sh" "$1"' _ "${TARGET}/AGENTS.md"
assert_true "AGENTS.md has no dangling THIRD_PARTY_NOTICES.md reference" bash -c '! grep -q "THIRD_PARTY_NOTICES.md" "$1"' _ "${TARGET}/AGENTS.md"

# 5. Idempotency: skips existing files without --force
printf 'custom content\n' > "${TARGET}/AGENTS.md"
set +e
skip_out="$("$INIT_SCRIPT" "$TARGET" 2>&1)"
skip_rc=$?
set -e
assert_eq 0 "$skip_rc" "Re-run without --force exits 0"
assert_match "Skipping existing AGENTS.md" "$skip_out" "Logs skip warning for existing AGENTS.md"
assert_eq "custom content" "$(cat "${TARGET}/AGENTS.md")" "Preserves existing AGENTS.md without --force"

# 6. --force overwrites existing regular files
set +e
"$INIT_SCRIPT" --force "$TARGET" >/dev/null 2>&1
force_rc=$?
set -e
assert_eq 0 "$force_rc" "Re-run with --force exits 0"
assert_true "--force replaces customized AGENTS.md" grep -q "Repository guidance for AI coding agents" "${TARGET}/AGENTS.md"

# 7. Nested directory inside an existing git repo still initializes its own .git
TMP_OUTER="$(make_temp_dir)"
git -C "$TMP_OUTER" init -q
NESTED="${TMP_OUTER}/nested-repo"
"$INIT_SCRIPT" "$NESTED" >/dev/null 2>&1
assert_true "Nested dir gets its own .git directory" test -d "${NESTED}/.git"

# 8. Symlink refusal
TMP_SYM="$(make_temp_dir)"
TMP_VICTIM="$(make_temp_dir)/victim.txt"
printf 'keep me\n' > "$TMP_VICTIM"
ln -s -- "$TMP_VICTIM" "${TMP_SYM}/AGENTS.md"
set +e
sym_out="$("$INIT_SCRIPT" --force "$TMP_SYM" 2>&1)"
sym_rc=$?
set -e
assert_eq 1 "$sym_rc" "Refuses symlink destination even with --force"
assert_match "Refusing to overwrite symlink" "$sym_out" "Logs symlink refusal error"
assert_eq "keep me" "$(cat "$TMP_VICTIM")" "Does not modify symlink target"

# 9. Default target (current working directory)
TMP_CWD="$(make_temp_dir)"
set +e
(cd -- "$TMP_CWD" && "$INIT_SCRIPT" >/dev/null 2>&1)
cwd_rc=$?
set -e
assert_eq 0 "$cwd_rc" "Initializes current working directory when no arg given"
assert_true "Creates .git in CWD" test -d "${TMP_CWD}/.git"
assert_true "Creates AGENTS.md in CWD" test -f "${TMP_CWD}/AGENTS.md"

echo ""
echo "Summary: $((TOTAL_TESTS - FAILED_TESTS))/${TOTAL_TESTS} passed"
if [[ "$FAILED_TESTS" -gt 0 ]]; then
    exit 1
fi
