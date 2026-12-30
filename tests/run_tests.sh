#!/usr/bin/env bash
#
# run_tests.sh - Execute all test suites for ai-skills
#

set -euo pipefail

TESTS_DIR="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

echo "======================================"
echo "    Running ai-skills Test Suite      "
echo "======================================"

bash "${TESTS_DIR}/test_install.sh"
echo ""
bash "${TESTS_DIR}/test_collect_review_scope.sh"
echo ""
bash "${TESTS_DIR}/test_check_pii.sh"
echo ""
bash "${TESTS_DIR}/test_check_gt.sh"
echo ""
bash "${TESTS_DIR}/test_check_archify.sh"
echo ""
bash "${TESTS_DIR}/test_init_repo.sh"
echo ""
bash "${TESTS_DIR}/test_templates.sh"
echo ""
python3 -m unittest "${TESTS_DIR}/test_openwebui_kb.py"

echo ""
echo "======================================"
echo "   All tests passed successfully!     "
echo "======================================"
