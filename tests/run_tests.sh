#!/usr/bin/env bash
#
# run_tests.sh - Test suite runner for ai-skills repository
#

set -euo pipefail

SCRIPT_DIR="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

echo "======================================"
echo "    Running ai-skills Test Suite      "
echo "======================================"

bash "${SCRIPT_DIR}/test_install.sh"
echo ""
bash "${SCRIPT_DIR}/test_collect_review_scope.sh"
echo ""
python3 "${SCRIPT_DIR}/test_openwebui_kb.py"

echo ""
echo "======================================"
echo "   All tests passed successfully!     "
echo "======================================"

