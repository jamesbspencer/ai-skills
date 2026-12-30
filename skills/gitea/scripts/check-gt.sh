#!/usr/bin/env bash
# check-gt.sh - Validate gt (gitea-cli) installation, auth status, and repo context
# Exit codes: 0 = ready, 1 = gt not installed, 2 = not authenticated, 3 = no repo context

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

status=0

# 1. Check gt installation
if command -v gt &>/dev/null; then
    version_out=$(gt --version 2>/dev/null || true)
    version_out="${version_out#"${version_out%%[![:space:]]*}"}"
    version="${version_out%%$'\n'*}"
    [[ -n "$version" ]] || version="unknown"
    echo -e "${GREEN}[OK]${NC} gt is installed: ${version}"
else
    echo -e "${RED}[FAIL]${NC} gt (gitea-cli) is not installed"
    echo "  Install: https://gitea.com/gitea/cli/releases"
    exit 1
fi

# 2. Check authentication status
if auth_out=$(gt auth status 2>&1); then
    echo -e "${GREEN}[OK]${NC} Authenticated with Gitea:"
    echo "$auth_out" | sed 's/^/  /'
else
    echo -e "${RED}[FAIL]${NC} Not authenticated with any Gitea instance"
    echo "$auth_out" | sed 's/^/  /'
    echo "  Run: gt auth login --host <URL> --with-token"
    status=2
fi

# 3. Check repository context and gt doctor
if git rev-parse --is-inside-work-tree &>/dev/null; then
    echo -e "${GREEN}[OK]${NC} Inside a git repository: $(basename "$(git rev-parse --show-toplevel)")"
    if gt doctor >/dev/null 2>&1; then
        echo -e "${GREEN}[OK]${NC} gt doctor passed"
    else
        echo -e "${YELLOW}[WARN]${NC} gt doctor reported issues (run 'gt doctor' for details)"
    fi
else
    echo -e "${YELLOW}[INFO]${NC} Not inside a git repository"
    echo "  Use -R OWNER/REPO and --host URL to specify target"
    if [ "$status" -eq 0 ]; then
        status=3
    fi
fi

echo ""
if [ "$status" -eq 0 ]; then
    echo -e "${GREEN}Ready to use gt CLI${NC}"
else
    echo -e "${YELLOW}Some checks failed - see above${NC}"
fi

exit $status
