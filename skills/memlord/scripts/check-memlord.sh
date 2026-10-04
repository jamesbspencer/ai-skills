#!/usr/bin/env bash
#
# check-memlord.sh - Verify Memlord MCP connectivity, configuration, and health
#

set -euo pipefail

CONFIG_FILE="${HOME}/.gemini/config/mcp_config.json"
WORKSPACE_CONFIG=".agents/mcp_config.json"
EXIT_CODE=0

echo "=== [1/3] Checking Memlord MCP Configuration ==="

SERVER_URL="${MEMLORD_URL:-}"
AUTH_HEADER=""

# Check workspace config first, then global
if [[ -f "$WORKSPACE_CONFIG" ]] && grep -q '"memlord"' "$WORKSPACE_CONFIG"; then
  echo "ℹ️ Found Memlord in workspace config: $WORKSPACE_CONFIG"
  ACTIVE_CONFIG="$WORKSPACE_CONFIG"
elif [[ -f "$CONFIG_FILE" ]] && grep -q '"memlord"' "$CONFIG_FILE"; then
  echo "ℹ️ Found Memlord in global config: $CONFIG_FILE"
  ACTIVE_CONFIG="$CONFIG_FILE"
else
  ACTIVE_CONFIG=""
fi

if [[ -n "$ACTIVE_CONFIG" && -z "$SERVER_URL" ]]; then
  SERVER_URL=$(grep -oE '"serverUrl"[[:space:]]*:[[:space:]]*"[^"]+"' "$ACTIVE_CONFIG" | head -n 1 | cut -d'"' -f4 || true)
  AUTH_HEADER=$(grep -oE '"Authorization"[[:space:]]*:[[:space:]]*"[^"]+"' "$ACTIVE_CONFIG" | head -n 1 | cut -d'"' -f4 || true)
fi

# Fallback to env var if present
if [[ -z "$AUTH_HEADER" && -n "${MEMLORD_API_KEY:-}" ]]; then
  AUTH_HEADER="Bearer ${MEMLORD_API_KEY}"
fi

if [[ -z "$SERVER_URL" ]]; then
  echo "❌ [ERROR] Memlord server URL not found in config or MEMLORD_URL environment variable."
  echo "   Configure in ~/.gemini/config/mcp_config.json or set MEMLORD_URL."
  exit 1
fi

echo "✅ Server URL configured: $SERVER_URL"

if [[ -n "$AUTH_HEADER" ]]; then
  # Mask key for secure display
  TOKEN_PREFIX="${AUTH_HEADER:0:15}"
  echo "✅ Authorization header detected: ${TOKEN_PREFIX}...[REDACTED]"
else
  echo "⚠️ [WARN] No Authorization header found. Requests may fail if authentication is required."
fi

echo "=== [2/3] Probing Memlord Endpoint Connectivity ==="
# Strip /mcp if present for health check or root probe
BASE_URL="${SERVER_URL%/mcp}"
HTTP_STATUS=$(curl -s -k -L -o /dev/null -w "%{http_code}" --connect-timeout 5 -H "${AUTH_HEADER:+Authorization: ${AUTH_HEADER}}" "${BASE_URL}/" || true)

if [[ "$HTTP_STATUS" =~ ^(200|301|302|307|308|401|403)$ ]]; then
  echo "✅ Server reachable (HTTP status: $HTTP_STATUS)"
else
  echo "⚠️ [WARN] Server returned unexpected status or timed out (HTTP status: ${HTTP_STATUS:-000})"
fi

echo "=== [3/3] Checking MCP Endpoint Status ==="
MCP_STATUS=$(curl -s -k -o /dev/null -w "%{http_code}" --connect-timeout 5 -H "Accept: text/event-stream, application/json" -H "${AUTH_HEADER:+Authorization: ${AUTH_HEADER}}" "${SERVER_URL}" || true)

# MCP endpoints return 200 (SSE stream), 400 (missing session ID), or 405/406 on raw HTTP GET
if [[ "$MCP_STATUS" =~ ^(200|400|405|406)$ ]]; then
  echo "✅ MCP endpoint reachable and responding (HTTP status: $MCP_STATUS)"
else
  echo "❌ [ALERT] MCP endpoint unreachable or failed at $SERVER_URL (HTTP status: ${MCP_STATUS:-000})"
  EXIT_CODE=1
fi

if [[ $EXIT_CODE -eq 0 ]]; then
  echo "🎉 Memlord configuration and connectivity check passed successfully."
else
  echo "❌ Memlord check detected issues. Please check your network and configuration."
fi

exit $EXIT_CODE
