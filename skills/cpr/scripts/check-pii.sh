#!/usr/bin/env bash
#
# check-pii.sh - Automated scanner for PII, secrets, and credential leaks in git changes
#

set -euo pipefail

EXIT_CODE=0

echo "=== [1/4] Checking for sensitive files in git status ==="
# Check for forbidden files that should never be tracked
SENSITIVE_FILE_PATTERNS=(
  "\.env$"
  "\.env\..+"
  "acme\.json$"
  "id_rsa"
  "id_ed25519"
  "id_ecdsa"
  "\.pem$"
  "\.key$"
  "\.pfx$"
  "hermes/config\.yaml$"
  "\.agents/mcp_config\.json$"
)

while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  status="${line:0:2}"
  file="${line:3}"
  # Ignore files that are deleted / untracked from git index (e.g. D  or  D)
  if [[ "$status" =~ ^D[[:space:]]|[[:space:]]D ]]; then
    continue
  fi

  # Allow .env.example
  if [[ "$file" == *".env.example"* ]]; then
    continue
  fi

  for pattern in "${SENSITIVE_FILE_PATTERNS[@]}"; do
    if echo "$file" | grep -qE "$pattern"; then
      echo "❌ [ALERT] Potentially sensitive file detected in git status: $file"
      EXIT_CODE=1
    fi
  done
done < <(git status --porcelain)

echo "=== [2/4] Scanning git diff for secrets and credentials ==="
# Look for tokens, secret keys, passwords, and private keys in diff additions
DIFF_CONTENT=$(git diff -U0 HEAD 2>/dev/null || git diff -U0)

if [[ -n "$DIFF_CONTENT" ]]; then
  # Check for private keys
  if echo "$DIFF_CONTENT" | grep -E "^\+[[:space:]]*-----BEGIN [A-Z ]*PRIVATE KEY-----" >/dev/null; then
    echo "❌ [ALERT] Private key block detected in diff!"
    EXIT_CODE=1
  fi

  # Check for hardcoded API keys / tokens (generic patterns)
  SUSPICIOUS_TOKENS=$(echo "$DIFF_CONTENT" | grep -E "^\+.*(sk-[a-zA-Z0-9]{20,}|ghp_[a-zA-Z0-9]{20,}|glpat-[a-zA-Z0-9]{20,}|eyJ[a-zA-Z0-9_-]{10,}\.eyJ[a-zA-Z0-9_-]{10,})" || true)
  if [[ -n "$SUSPICIOUS_TOKENS" ]]; then
    echo "❌ [ALERT] Apparent secret token / JWT detected in diff:"
    echo "$SUSPICIOUS_TOKENS"
    EXIT_CODE=1
  fi

  # Check for hardcoded plaintext passwords in yaml/env/json
  SUSPICIOUS_PASSWORDS=$(echo "$DIFF_CONTENT" | grep -iE "^\+[[:space:]]*(password|secret|token|api_key|auth_token)[[:space:]]*[:=][[:space:]]*['\"][^'\"]{8,}['\"]" | grep -vE '(\$\{|<.*>|example|changeme|placeholder)' || true)
  if [[ -n "$SUSPICIOUS_PASSWORDS" ]]; then
    echo "❌ [ALERT] Hardcoded password/secret literal detected in diff:"
    echo "$SUSPICIOUS_PASSWORDS"
    EXIT_CODE=1
  fi
fi

echo "=== [3/4] Scanning git diff for potential Public IPv4 addresses ==="
if [[ -n "$DIFF_CONTENT" ]]; then
  # Match IPv4 addresses added in diff
  IP_CANDIDATES=$(echo "$DIFF_CONTENT" | grep -oE "^\+.*[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}" | grep -oE "[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}" || true)
  for ip in $IP_CANDIDATES; do
    # Skip standard local/private/doc CIDRs: 127.0.0.1, 0.0.0.0, 10.x, 192.168.x, 172.16-31.x, CGNAT (100.64-127.x), RFC 5737 doc blocks
    if echo "$ip" | grep -qE "^(127\.|0\.0\.0\.0|10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|100\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\.|192\.0\.2\.|198\.51\.100\.|203\.0\.113\.)"; then
      continue
    fi
    echo "⚠️ [WARN] Potential public IP address found in added lines: $ip"
    EXIT_CODE=1
  done
fi

echo "=== [4/4] Scanning untracked files ==="
UNTRACKED=$(git ls-files --others --exclude-standard)
if [[ -n "$UNTRACKED" ]]; then
  echo "ℹ️ Untracked files to inspect before committing:"
  echo "$UNTRACKED"
fi

if [[ $EXIT_CODE -eq 0 ]]; then
  echo "✅ PII & Secrets scan passed cleanly."
else
  echo "❌ PII & Secrets scan found potential issues. Please review and fix."
fi

exit $EXIT_CODE
