#!/usr/bin/env bash
#
# check-pii.sh - Automated scanner for PII, secrets, and credential leaks in git changes
#

set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: Not inside a git repository." >&2
  exit 1
fi

EXIT_CODE=0

TOKEN_REGEX='(sk-[a-zA-Z0-9_-]{20,}|gh[pousr]_[a-zA-Z0-9]{20,}|github_pat_[a-zA-Z0-9_]{20,}|glpat-[a-zA-Z0-9_-]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[a-zA-Z0-9-]{10,}|eyJ[a-zA-Z0-9_-]{10,}\.eyJ[a-zA-Z0-9_-]{10,})'
PASSWORD_REGEX='^[[:space:]]*(password|secret|token|api_key|auth_token)[[:space:]]*[:=][[:space:]]*['"'"'"][^'"'"'"]{8,}['"'"'"]'
PASSWORD_PLACEHOLDER_REGEX='[:=][[:space:]]*['"'"'"](\$\{[^}]+\}|<[^>]+>|your_[a-zA-Z0-9_-]+|example|changeme|placeholder)['"'"'"][[:space:]]*$'

redact_tokens() {
  sed -E 's/(sk-[a-zA-Z0-9_-]{4}|gh[pousr]_[a-zA-Z0-9]{4}|github_pat_[a-zA-Z0-9_]{4}|glpat-[a-zA-Z0-9_-]{4}|AKIA[0-9A-Z]{4}|xox[baprs]-[a-zA-Z0-9-]{4}|eyJ[a-zA-Z0-9_-]{4})[a-zA-Z0-9_.-]+/\1***REDACTED***/g'
}

redact_passwords() {
  sed -E "s/([:=][[:space:]]*['\"])[^'\"]+(['\"])/\1***REDACTED***\2/g"
}

is_valid_public_ipv4() {
  local ip="$1"
  local o1 o2 o3 o4
  IFS='.' read -r o1 o2 o3 o4 <<< "$ip"
  # Validate each octet is 0..255
  for o in "$o1" "$o2" "$o3" "$o4"; do
    [[ "$o" =~ ^[0-9]+$ ]] && (( 10#$o >= 0 && 10#$o <= 255 )) || return 1
  done
  # Skip local, private, CGNAT, and RFC 5737 documentation ranges
  if [[ "$ip" =~ ^(127\.|0\.0\.0\.0$|10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|100\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\.|192\.0\.2\.|198\.51\.100\.|203\.0\.113\.) ]]; then
    return 1
  fi
  return 0
}

echo "=== [1/4] Checking for sensitive files in git status ==="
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

while IFS= read -r -d '' entry; do
  [[ -z "$entry" ]] && continue
  status="${entry:0:2}"
  file="${entry:3}"

  # For renames/copies in porcelain -z, the next NUL-delimited entry is the original path; consume it
  if [[ "$status" == R* || "$status" == C* ]]; then
    IFS= read -r -d '' _old_path || true
  fi

  # Ignore deleted files
  if [[ "$status" =~ ^D[[:space:]]|[[:space:]]D ]]; then
    continue
  fi

  # Allow exact basename .env.example only
  if [[ "$(basename "$file")" == ".env.example" ]]; then
    continue
  fi

  for pattern in "${SENSITIVE_FILE_PATTERNS[@]}"; do
    if [[ "$file" =~ $pattern ]]; then
      echo "❌ [ALERT] Potentially sensitive file detected in git status: $file"
      EXIT_CODE=1
      break
    fi
  done
done < <(git status --porcelain -z)

echo "=== [2/4] Scanning git diff for secrets and credentials ==="
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  DIFF_CONTENT=$(git diff -U0 HEAD)
else
  DIFF_CONTENT=$({ git diff --cached -U0; git diff -U0; })
fi

ADDED_LINES=""
if [[ -n "$DIFF_CONTENT" ]]; then
  ADDED_LINES=$(printf '%s\n' "$DIFF_CONTENT" | awk '
    /^diff --git / { in_hunk = 0; next }
    /^@@ /         { in_hunk = 1; next }
    in_hunk && /^\+/ { print substr($0, 2) }
  ' || true)
fi

if [[ -n "$ADDED_LINES" ]]; then
  if printf '%s\n' "$ADDED_LINES" | grep -qE '^[[:space:]]*-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
    echo "❌ [ALERT] Private key block detected in diff!"
    EXIT_CODE=1
  fi

  SUSPICIOUS_TOKENS=$(printf '%s\n' "$ADDED_LINES" | grep -E "$TOKEN_REGEX" || true)
  if [[ -n "$SUSPICIOUS_TOKENS" ]]; then
    echo "❌ [ALERT] Apparent secret token / JWT detected in diff:"
    printf '%s\n' "$SUSPICIOUS_TOKENS" | redact_tokens
    EXIT_CODE=1
  fi

  SUSPICIOUS_PASSWORDS=$(printf '%s\n' "$ADDED_LINES" | grep -iE "$PASSWORD_REGEX" | grep -viE "$PASSWORD_PLACEHOLDER_REGEX" || true)
  if [[ -n "$SUSPICIOUS_PASSWORDS" ]]; then
    echo "❌ [ALERT] Hardcoded password/secret literal detected in diff:"
    printf '%s\n' "$SUSPICIOUS_PASSWORDS" | redact_passwords
    EXIT_CODE=1
  fi
fi

echo "=== [3/4] Scanning git diff for potential Public IPv4 addresses ==="
if [[ -n "$ADDED_LINES" ]]; then
  IP_CANDIDATES=$(printf '%s\n' "$ADDED_LINES" | grep -oE '\b[0-9]{1,3}(\.[0-9]{1,3}){3}\b' || true)
  for ip in $IP_CANDIDATES; do
    if is_valid_public_ipv4 "$ip"; then
      echo "⚠️ [WARN] Potential public IP address found in added lines: $ip"
      EXIT_CODE=1
    fi
  done
fi

echo "=== [4/4] Scanning untracked files ==="
UNTRACKED=$(git ls-files --others --exclude-standard)
if [[ -n "$UNTRACKED" ]]; then
  echo "ℹ️ Untracked files to inspect before committing:"
  printf '%s\n' "$UNTRACKED"
  while IFS= read -r -d '' ufile; do
    [[ -f "$ufile" ]] || continue
    if grep -IqE '^[[:space:]]*-----BEGIN [A-Z ]*PRIVATE KEY-----' -- "$ufile" 2>/dev/null; then
      echo "❌ [ALERT] Private key block detected in untracked file: $ufile"
      EXIT_CODE=1
    fi
    UTOKENS=$(grep -InE "$TOKEN_REGEX" -- "$ufile" 2>/dev/null || true)
    if [[ -n "$UTOKENS" ]]; then
      echo "❌ [ALERT] Apparent secret token / JWT detected in untracked file: $ufile"
      printf '%s\n' "$UTOKENS" | redact_tokens
      EXIT_CODE=1
    fi
    UPASS=$(grep -IinE "$PASSWORD_REGEX" -- "$ufile" 2>/dev/null | grep -viE "$PASSWORD_PLACEHOLDER_REGEX" || true)
    if [[ -n "$UPASS" ]]; then
      echo "❌ [ALERT] Hardcoded password/secret literal detected in untracked file: $ufile"
      printf '%s\n' "$UPASS" | redact_passwords
      EXIT_CODE=1
    fi
    UIPS=$(grep -IoE '\b[0-9]{1,3}(\.[0-9]{1,3}){3}\b' -- "$ufile" 2>/dev/null || true)
    for ip in $UIPS; do
      if is_valid_public_ipv4 "$ip"; then
        echo "⚠️ [WARN] Potential public IP address found in untracked file '$ufile': $ip"
        EXIT_CODE=1
      fi
    done
  done < <(git ls-files --others --exclude-standard -z)
fi

if [[ $EXIT_CODE -eq 0 ]]; then
  echo "✅ PII & Secrets scan passed cleanly."
else
  echo "❌ PII & Secrets scan found potential issues. Please review and fix."
fi

exit $EXIT_CODE
